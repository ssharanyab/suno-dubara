import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../../models/extraction.dart';
import '../common/voice_orb.dart';
import '../common/voice_session.dart';
import '../common/widgets.dart';
import '../summary/summary_page.dart';
import '../voice/voice_page.dart';
import 'all_pages.dart';
import 'ask_page.dart';
import 'day_brief.dart';

void openVoice(BuildContext context, {bool sample = false, int? resumeId}) {
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => VoicePage(sample: sample, resumeId: resumeId),
    fullscreenDialog: true,
  ));
}

void openConversation(BuildContext context, Conversation c) {
  if (c.state == 'draft') return openVoice(context, resumeId: c.id);
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SummaryPage(conversationId: c.id)));
}

/// Reply language: the language of the most recent conversation.
String homeLanguage(WidgetRef ref) {
  final recent = ref.read(recentConversationsProvider).valueOrNull;
  return (recent == null || recent.isEmpty) ? 'en' : recent.first.language;
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.watch(allActionsProvider);
    final conversations = ref.watch(recentConversationsProvider);
    final text = Theme.of(context).textTheme;
    final brief = DayBrief(actions.valueOrNull ?? const []);
    final hasData = (conversations.valueOrNull?.isNotEmpty ?? false);
    final empty = conversations.hasValue && !hasData;
    final now = DateTime.now();

    Widget sheet(List<ActionWithConversation> rows) => AppCard(
          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
          child: Column(children: [
            for (final (i, a) in rows.indexed) ...[
              if (i > 0) const Divider(height: 1),
              ActionRow(item: a),
            ],
          ]),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, 140),
      children: [
        Text(DateFormat('EEEE, d MMMM').format(now), style: text.bodySmall),
        const SizedBox(height: Space.xs),
        Text('Namaste', style: text.displaySmall),
        const SizedBox(height: Space.l),
        AppCard(
          onTap: () => openVoice(context),
          padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, Space.xl),
          child: Column(children: [
            const VoiceOrb(phase: VoicePhase.idle, size: 112, showLabel: false),
            Text('Tap and tell me what you heard', textAlign: TextAlign.center, style: text.headlineSmall),
            const SizedBox(height: Space.xs),
            Text('Hindi, Hinglish or English', style: text.bodySmall),
          ]),
        ),
        const SizedBox(height: Space.m),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: empty ? null : () => _readMyDay(context, ref, brief),
              icon: const Icon(Icons.volume_up_rounded, color: AppColors.teal),
              label: const Text('Read my day'),
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: empty
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => AskPage(language: homeLanguage(ref)))),
              icon: const Icon(Icons.auto_awesome_rounded, color: AppColors.speaking),
              label: const Text('Ask'),
            ),
          ),
        ]),
        if (empty) ...[
          const SizedBox(height: Space.xl),
          const _EmptyState(),
        ] else ...[
          const SectionHeader('Today'),
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: Text(_statusLine(brief, empty), style: text.bodySmall),
          ),
          if (brief.now.isEmpty)
            const AppCard(child: _Quiet('Nothing due today'))
          else
            sheet(brief.now),
          if (brief.tomorrow.isNotEmpty) ...[
            SectionHeader('Tomorrow', count: brief.tomorrow.length),
            sheet(brief.tomorrow),
          ],
          if (brief.toConfirm.isNotEmpty) ...[
            SectionHeader('To confirm', count: brief.toConfirm.length, color: AppColors.amber),
            sheet(brief.toConfirm),
          ],
          if (brief.later.isNotEmpty) ...[
            SectionHeader('Later',
                count: brief.later.length,
                actionLabel: brief.later.length > 3 ? 'See all' : null,
                onAction: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const AllActionsPage()))),
            sheet(brief.later.take(3).toList()),
          ],
          SectionHeader('Recent conversations',
              actionLabel: 'See all',
              onAction: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const AllConversationsPage()))),
          ...switch (conversations) {
            AsyncData(:final value) => [for (final c in value) ConversationTile(conversation: c)],
            AsyncError() => [const _Quiet('Could not load conversations')],
            _ => [const Center(child: CircularProgressIndicator())],
          },
        ],
      ],
    );
  }

  static String _statusLine(DayBrief b, bool empty) {
    if (empty) return 'Tap the microphone below and tell me what you heard';
    final parts = <String>[
      if (b.now.isNotEmpty) '${b.now.length} to do today' else 'Nothing due today',
      if (b.toConfirm.isNotEmpty) '${b.toConfirm.length} to confirm',
    ];
    return parts.join(' · ');
  }

  Future<void> _readMyDay(BuildContext context, WidgetRef ref, DayBrief brief) {
    final language = homeLanguage(ref);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.card,
      builder: (_) => _ReadMyDaySheet(text: brief.spoken(language), language: language),
    );
  }
}

class _ReadMyDaySheet extends ConsumerStatefulWidget {
  const _ReadMyDaySheet({required this.text, required this.language});
  final String text;
  final String language;

  @override
  ConsumerState<_ReadMyDaySheet> createState() => _ReadMyDaySheetState();
}

class _ReadMyDaySheetState extends ConsumerState<_ReadMyDaySheet> {
  late final VoiceSession _voice = VoiceSession(api: ref.read(apiProvider), speech: ref.read(speechProvider));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  Future<void> _play() => _voice.say(widget.text, widget.language);

  @override
  void dispose() {
    _voice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.xl),
        child: ListenableBuilder(
          listenable: _voice,
          builder: (context, _) => Column(mainAxisSize: MainAxisSize.min, children: [
            VoiceOrb(
              phase: _voice.phase,
              size: 96,
              onTap: _voice.phase == VoicePhase.speaking ? _voice.tap : _play,
            ),
            const SizedBox(height: Space.l),
            Text(widget.text, style: const TextStyle(fontSize: 18, height: 1.5)),
            const SizedBox(height: Space.l),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.muted)),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('How it works', style: text.titleLarge),
        const SizedBox(height: Space.m),
        for (final (i, step) in [
          'Tap the microphone and retell the conversation in Hindi, Hinglish or English',
          'I ask about anything unclear. I never guess',
          'I read it back to check, then save it on this phone',
        ].indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.m),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 28,
                child: Text('${i + 1}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.teal)),
              ),
              Expanded(child: Text(step, style: const TextStyle(fontSize: 18, height: 1.4))),
            ]),
          ),
        const YouSaid('Doctor bola subah tablet khane ke baad leni hai, dusri raat ko. Blood test next Monday.'),
        const SizedBox(height: Space.l),
        OutlinedButton.icon(
          onPressed: () => openVoice(context, sample: true),
          icon: const Icon(Icons.play_arrow_outlined),
          label: const Text('Try this example'),
        ),
      ]),
    );
  }
}

/// One open action: a large Done circle, the action, and when.
class ActionRow extends ConsumerWidget {
  const ActionRow({super.key, required this.item});
  final ActionWithConversation item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = item.action;
    final status = parseStatus(a.status);
    final overdue = isOverdue(a.actionDate);
    final open = status != ItemStatus.clear;
    final when = friendlyWhen(a.actionDate, a.actionTime);
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.bubble),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => SummaryPage(conversationId: a.conversationId))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.m),
        child: Row(children: [
          if (open)
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.amberSoft, shape: BoxShape.circle),
              child: const Text('?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.amber)),
            )
          else
            Semantics(
              button: true,
              label: 'Mark done',
              child: InkResponse(
                radius: 26,
                onTap: () => ref
                    .read(databaseProvider)
                    .updateAction(a.id, const SavedActionsCompanion(done: Value(true))),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: overdue ? AppColors.danger : AppColors.tealBright, width: 2.5),
                  ),
                ),
              ),
            ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.displayText, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                open
                    ? 'To confirm · “${a.sourcePhrase ?? a.displayText}”'
                    : overdue
                        ? 'Overdue · $when'
                        : (when.isEmpty ? 'No date yet' : when),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 15,
                    color: open ? AppColors.amber : (overdue ? AppColors.danger : AppColors.secondary)),
              ),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ]),
      ),
    );
  }
}

/// Kept for the "See all" page.
class UpcomingActionTile extends StatelessWidget {
  const UpcomingActionTile({super.key, required this.item});
  final ActionWithConversation item;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Space.s),
        child: AppCard(padding: const EdgeInsets.symmetric(horizontal: Space.l), child: ActionRow(item: item)),
      );
}

class ConversationTile extends StatelessWidget {
  const ConversationTile({super.key, required this.conversation});
  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final c = conversation;
    final draft = c.state == 'draft';
    final title = c.summary.isNotEmpty ? c.summary : c.transcript;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: AppCard(
        onTap: () => openConversation(context, c),
        child: Row(children: [
          IconBadge(icon: c.state == 'note' ? Icons.sticky_note_2_outlined : Icons.forum_outlined),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, height: 1.35)),
              const SizedBox(height: 2),
              Wrap(spacing: Space.s, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(friendlyDateTime(c.createdAt), style: const TextStyle(fontSize: 15, color: AppColors.muted)),
                if (draft) const StatusPill('Incomplete', color: AppColors.amber, background: AppColors.amberSoft),
              ]),
            ]),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ]),
      ),
    );
  }
}
