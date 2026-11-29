import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../../models/extraction.dart';
import '../common/widgets.dart';
import '../summary/summary_page.dart';
import '../voice/voice_page.dart';
import 'all_pages.dart';

void openVoice(BuildContext context, {bool sample = false, int? resumeId}) {
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => VoicePage(sample: sample, resumeId: resumeId),
    fullscreenDialog: true,
  ));
}

void openConversation(BuildContext context, Conversation c) {
  if (c.state == 'draft') return openVoice(context, resumeId: c.id);
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => SummaryPage(conversationId: c.id)));
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.watch(upcomingActionsProvider);
    final conversations = ref.watch(recentConversationsProvider);
    final empty = (actions.valueOrNull?.isEmpty ?? false) &&
        (conversations.valueOrNull?.isEmpty ?? false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 120),
      children: [
        Row(children: [
          const IconBadge(
              icon: Icons.hearing, background: AppColors.tealSoft, color: AppColors.teal, size: 60),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('SunoDobara', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 24)),
              const Text('Hear It. Understand It. Get It Right.',
                  style: TextStyle(fontSize: 15, color: AppColors.muted)),
            ]),
          ),
          IconButton(
            tooltip: 'Refresh',
            iconSize: 28,
            onPressed: () {
              ref.invalidate(upcomingActionsProvider);
              ref.invalidate(recentConversationsProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ]),
        const SizedBox(height: 36),
        Text('Your conversations, remembered.', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 12),
        Text('Tell us what you heard. We’ll help you keep track of what matters.',
            style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 28),
        SizedBox(
          height: 64,
          child: FilledButton.icon(
            onPressed: () => openVoice(context),
            icon: const Icon(Icons.mic, size: 26),
            label: const Text('Remember a conversation'),
          ),
        ),
        if (empty) ...[
          const SizedBox(height: 28),
          const _EmptyState(),
        ] else ...[
          SectionHeader('Upcoming actions',
              actionLabel: 'See all pages',
              onAction: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const AllActionsPage()))),
          ...switch (actions) {
            AsyncData(:final value) when value.isEmpty => [
                const _Hint('No open actions. New ones appear here after you save a conversation.')
              ],
            AsyncData(:final value) => [for (final a in value) UpcomingActionTile(item: a)],
            AsyncError() => [const _Hint('Could not load actions. Tap refresh.')],
            _ => [const Center(child: CircularProgressIndicator())],
          },
          SectionHeader('Recent conversations',
              actionLabel: 'See all pages',
              onAction: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const AllConversationsPage()))),
          ...switch (conversations) {
            AsyncData(:final value) => [for (final c in value) ConversationTile(conversation: c)],
            AsyncError() => [const _Hint('Could not load conversations. Tap refresh.')],
            _ => [const Center(child: CircularProgressIndicator())],
          },
        ],
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      AppCard(child: Text(text, style: Theme.of(context).textTheme.bodyMedium));
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('How it works', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          for (final (i, step) in [
            'Tap the microphone and retell the conversation in Hindi, Hinglish or English.',
            'We ask about anything unclear — we never guess.',
            'Check the summary, then Confirm & Save. It stays on this device.',
          ].indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(
                    radius: 15,
                    backgroundColor: AppColors.tealSoft,
                    child: Text('${i + 1}',
                        style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w800))),
                const SizedBox(width: 12),
                Expanded(child: Text(step, style: const TextStyle(fontSize: 17, height: 1.4))),
              ]),
            ),
          const SizedBox(height: 8),
          const Text('For example:', style: TextStyle(fontSize: 16, color: AppColors.muted)),
          const YouSaid(
              'Doctor bola subah tablet khane ke baad leni hai, dusri raat ko. Blood test next Monday.'),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => openVoice(context, sample: true),
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Try a sample conversation'),
          ),
        ]),
      );
}

class UpcomingActionTile extends StatelessWidget {
  const UpcomingActionTile({super.key, required this.item});
  final ActionWithConversation item;

  @override
  Widget build(BuildContext context) {
    final a = item.action;
    final overdue = isOverdue(a.actionDate);
    final status = parseStatus(a.status);
    final when = friendlyWhen(a.actionDate, a.actionTime);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => SummaryPage(conversationId: a.conversationId))),
        child: Row(children: [
          IconBadge(
            icon: categoryIcon(a.category) == Icons.task_alt ? Icons.event : categoryIcon(a.category),
            background: overdue ? AppColors.dangerSoft : AppColors.orangeSoft,
            color: overdue ? AppColors.danger : AppColors.orange,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.displayText, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(when.isEmpty ? 'No date yet' : when,
                  style: TextStyle(
                      fontSize: 16,
                      color: overdue ? AppColors.danger : AppColors.muted,
                      fontWeight: overdue ? FontWeight.w700 : FontWeight.w400)),
            ]),
          ),
          const SizedBox(width: 8),
          if (overdue)
            const StatusPill('Overdue', color: AppColors.danger, background: AppColors.dangerSoft)
          else if (status != ItemStatus.clear)
            const StatusPill('To confirm', color: AppColors.amber, background: AppColors.amberSoft)
          else if (a.checkedSource != null)
            const StatusPill('Checked', color: AppColors.teal, background: AppColors.tealSoft)
          else
            const StatusPill('Remembered'),
        ]),
      ),
    );
  }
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
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        onTap: () => openConversation(context, c),
        child: Row(children: [
          IconBadge(
            icon: c.state == 'note' ? Icons.sticky_note_2_outlined : Icons.forum_outlined,
            background: AppColors.purpleSoft,
            color: AppColors.purple,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 4),
              Text(stampDateTime(c.createdAt), style: const TextStyle(fontSize: 16, color: AppColors.muted)),
              if (draft) ...[
                const SizedBox(height: 6),
                const StatusPill('Incomplete', color: AppColors.amber, background: AppColors.amberSoft),
              ],
            ]),
          ),
          const Icon(Icons.chevron_right, size: 30),
        ]),
      ),
    );
  }
}
