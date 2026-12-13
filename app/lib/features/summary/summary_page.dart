import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../../models/extraction.dart';
import '../../services/reminders.dart';
import '../common/widgets.dart';
import '../voice/voice_page.dart';
import 'voice_reminder_sheet.dart';

final _conversationProvider = StreamProvider.family<Conversation?, int>(
    (ref, id) => ref.watch(databaseProvider).watchConversation(id));
final _actionsProvider = StreamProvider.family<List<SavedAction>, int>(
    (ref, id) => ref.watch(databaseProvider).watchActionsFor(id));
final _remindersProvider = StreamProvider.family<List<Reminder>, int>(
    (ref, actionId) => ref.watch(databaseProvider).watchRemindersFor(actionId));

ItemStatus _status(SavedAction a) => parseStatus(a.status);
bool _isMedicine(SavedAction a) => a.category.toLowerCase().contains('medic');

String buildShareText(Conversation c, List<SavedAction> actions) {
  final b = StringBuffer()
    ..writeln('SunoDobara summary — remembered, not verified')
    ..writeln(friendlyDateTime(c.createdAt))
    ..writeln()
    ..writeln(c.summary.isEmpty ? 'Note' : c.summary);
  final groups = <ActionGroup, List<SavedAction>>{};
  for (final a in actions) {
    groups
        .putIfAbsent(
            groupFor(category: a.category, status: _status(a), amount: a.amount, date: a.actionDate),
            () => [])
        .add(a);
  }
  for (final g in ActionGroup.values) {
    final list = groups[g];
    if (list == null) continue;
    b
      ..writeln()
      ..writeln('${g.label}:');
    for (final a in list) {
      final when = friendlyWhen(a.actionDate, a.actionTime);
      final checked = a.checkedSource != null ? ' (checked with ${a.checkedSource})' : '';
      b.writeln('- ${a.displayText}${when.isEmpty ? '' : ' — $when'}'
          '${a.amount != null ? ' — ${a.amount}' : ''}${a.done ? ' [done]' : ''}$checked');
    }
  }
  if (actions.any(_isMedicine)) {
    b
      ..writeln()
      ..writeln('Medicines need confirmation from a healthcare professional.');
  }
  if (c.emergency) b.writeln('If this is an emergency in India, call 112.');
  return b.toString().trim();
}

class SummaryPage extends ConsumerWidget {
  const SummaryPage({super.key, required this.conversationId, this.justSaved = false});

  final int conversationId;
  final bool justSaved;

  /// Opens WhatsApp with the summary filled in; the person picks who gets it and presses send.
  Future<void> _whatsApp(BuildContext context, Conversation c, List<SavedAction> actions) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send to family on WhatsApp?'),
        content: const Text('WhatsApp opens with this summary written in. You choose who gets it and press send. '
            'It may include health, money or personal details.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Open WhatsApp')),
        ],
      ),
    );
    if (ok != true) return;
    final url = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(buildShareText(c, actions))}');
    var opened = false;
    try {
      opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp. Use “Copy summary to share” instead.')));
    }
  }

  Future<void> _copy(BuildContext context, Conversation c, List<SavedAction> actions) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Copy this summary?'),
        content: const Text(
            'The summary will be copied so you can paste it into a message. It may include health, money or '
            'personal details. Only share it with people you trust.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Copy')),
        ],
      ),
    );
    if (ok != true) return;
    final text = buildShareText(c, actions);
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Summary copied. Paste it where you like.')));
      }
    } catch (_) {
      // Some browsers block clipboard access; show the text so it can be selected and copied.
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Copy this text'),
          content: SingleChildScrollView(child: SelectableText(text, style: const TextStyle(fontSize: 16))),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
        ),
      );
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this conversation?'),
        content: const Text('Its actions and reminders are removed from this device. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(databaseProvider).deleteConversation(conversationId);
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversation = ref.watch(_conversationProvider(conversationId));
    final actions = ref.watch(_actionsProvider(conversationId)).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Summary', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            tooltip: 'Delete conversation',
            onPressed: () => _delete(context, ref),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: conversation.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('Could not open this conversation.')),
        data: (c) {
          if (c == null) return const Center(child: Text('This conversation was deleted.'));
          final groups = <ActionGroup, List<SavedAction>>{};
          for (final a in actions) {
            groups
                .putIfAbsent(
                    groupFor(category: a.category, status: _status(a), amount: a.amount, date: a.actionDate),
                    () => [])
                .add(a);
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 40), children: [
                if (justSaved)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: AppColors.tealSoft, borderRadius: BorderRadius.circular(14)),
                    child: const Row(children: [
                      Icon(Icons.check_circle, color: AppColors.teal),
                      SizedBox(width: 10),
                      Expanded(
                          child: Text('Saved on this device.',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
                    ]),
                  ),
                if (c.emergency) const EmergencyBanner(),
                if (c.sampleMode) const SampleBanner(),
                if (c.state == 'draft') ...[
                  const StatusPill('Incomplete', color: AppColors.amber, background: AppColors.amberSoft),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
                        builder: (_) => VoicePage(resumeId: c.id), fullscreenDialog: true)),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Finish this conversation'),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(stampDateTime(c.createdAt), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                Text(c.summary.isEmpty ? 'Note' : c.summary,
                    style: Theme.of(context).textTheme.headlineSmall),
                if (c.state == 'note')
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: StatusPill('Note'),
                  ),
                for (final g in ActionGroup.values)
                  if (groups[g] != null) ...[
                    SectionHeader(g.label, count: groups[g]!.length),
                    for (final a in groups[g]!) SavedActionCard(action: a, language: c.language),
                  ],
                const SizedBox(height: 20),
                TranscriptCard(transcript: c.transcript, originalTranscript: c.originalTranscript),
                const SizedBox(height: 24),
                if (c.state != 'draft') ...[
                  FilledButton.icon(
                    onPressed: () => _whatsApp(context, c, actions),
                    icon: const Icon(Icons.family_restroom),
                    label: const Text('Send to family on WhatsApp'),
                  ),
                  const SizedBox(height: 8),
                ],
                if (c.state != 'draft')
                  OutlinedButton.icon(
                    onPressed: () => _copy(context, c, actions),
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy summary to share'),
                  ),
                const SizedBox(height: 16),
                Text(
                  'Reminders appear inside SunoDobara while it is open. Notifications are not supported '
                  'when the browser is closed.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// A saved action with Done, Snooze, Edit, Delete, verification and reminders.
class SavedActionCard extends ConsumerWidget {
  const SavedActionCard({super.key, required this.action, required this.language});

  final SavedAction action;
  final String language;

  Future<void> _markChecked(BuildContext context, AppDatabase db) async {
    final controller = TextEditingController();
    final source = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Checked with source'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Who confirmed these details with you?'),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in ['Doctor', 'Pharmacist', 'Bank', 'Office', 'Prescription'])
              ActionChip(label: Text(s), onPressed: () => Navigator.pop(context, s)),
          ]),
          const SizedBox(height: 12),
          TextField(controller: controller, decoration: const InputDecoration(labelText: 'Someone else')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (source == null || source.isEmpty) return;
    await db.updateAction(
        action.id,
        SavedActionsCompanion(
            checkedSource: Value(source), checkedAt: Value(DateTime.now())));
  }

  Future<void> _addReminder(BuildContext context, AppDatabase db) async {
    final now = DateTime.now();
    final date = await showDatePicker(
        context: context,
        initialDate: parseIsoDate(action.actionDate) ?? now,
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: DateTime(now.year + 3));
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (time == null) return;
    final at = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!at.isAfter(DateTime.now())) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Please choose a time in the future.')));
      }
      return;
    }
    await db.addReminder(action.id, at);
  }

  Future<void> _confirmTime(BuildContext context, AppDatabase db) async {
    final current = parseTime(action.actionTime);
    final t = await showTimePicker(
        context: context,
        initialTime: current ?? const TimeOfDay(hour: 9, minute: 0),
        helpText: 'Confirm the medicine time');
    if (t == null) return;
    await db.updateAction(action.id,
        SavedActionsCompanion(actionTime: Value(timeKey(t)), timeConfirmed: const Value(true)));
  }

  Future<void> _edit(BuildContext context, AppDatabase db) async {
    final changes = await showEditSheet(context,
        displayText: action.displayText,
        date: action.actionDate,
        time: action.actionTime,
        amount: action.amount,
        clear: _status(action) == ItemStatus.clear);
    if (changes == null || changes.isEmpty) return;
    await db.updateAction(
      action.id,
      SavedActionsCompanion(
        displayText: changes.containsKey('display_text') ? Value(changes['display_text']!) : const Value.absent(),
        spokenText: changes.containsKey('spoken_text') ? Value(changes['spoken_text']!) : const Value.absent(),
        actionDate: changes.containsKey('date') ? Value(changes['date']) : const Value.absent(),
        actionTime: changes.containsKey('time') ? Value(changes['time']) : const Value.absent(),
        amount: changes.containsKey('amount') ? Value(changes['amount']) : const Value.absent(),
        status: changes.containsKey('status') ? Value(changes['status']!) : const Value.absent(),
        // A changed medicine time must be confirmed again.
        timeConfirmed: changes.containsKey('time') ? const Value(false) : const Value.absent(),
      ),
    );
  }

  Future<void> _delete(BuildContext context, AppDatabase db) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this action?'),
        content: const Text('It and its reminders are removed. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await db.deleteAction(action.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(databaseProvider);
    final status = _status(action);
    final clear = status == ItemStatus.clear;
    final medicine = _isMedicine(action);
    final checked = action.checkedSource != null;
    final reminders = ref.watch(_remindersProvider(action.id)).valueOrNull ?? const [];
    final block = reminderBlockReason(
        clear: clear, medicine: medicine, checked: checked, timeConfirmed: action.timeConfirmed);
    final overdue = !action.done && isOverdue(action.actionDate);
    final (fg, bg) = statusColors(status);
    final when = friendlyWhen(action.actionDate, action.actionTime);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconBadge(icon: categoryIcon(action.category), background: bg, color: fg),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(action.displayText,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        decoration: action.done ? TextDecoration.lineThrough : null)),
                if (when.isNotEmpty || action.amount != null) ...[
                  const SizedBox(height: Space.xs),
                  Text(
                    [if (when.isNotEmpty) when, if (action.amount != null) '${amountLabel(action.category)}: ${action.amount}']
                        .join(' · '),
                    style: const TextStyle(fontSize: 16, color: AppColors.secondary),
                  ),
                ],
                if (action.done || overdue || !clear) ...[
                  const SizedBox(height: Space.s),
                  if (action.done)
                    const StatusPill('Done', color: AppColors.teal, background: AppColors.tealSoft)
                  else if (overdue)
                    const StatusPill('Overdue', color: AppColors.danger, background: AppColors.dangerSoft)
                  else
                    StatusPill(statusLabel(status), color: fg, background: bg),
                ],
              ]),
            ),
          ]),
          if (action.sourcePhrase != null) YouSaid(action.sourcePhrase!),
          if (medicine) const MedicineNotice(),
          TrustLine(
              checkedBy: checked ? '${action.checkedSource} · ${friendlyDateTime(action.checkedAt!)}' : null),
          if (!action.done) ...[
            const Divider(height: Space.xxl),
            Row(children: [
              const Icon(Icons.notifications_active_outlined, size: 22, color: AppColors.muted),
              const SizedBox(width: 8),
              Text('Reminders', style: Theme.of(context).textTheme.titleMedium),
            ]),
            const SizedBox(height: 8),
            if (!clear)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: action.remindToAsk,
                title: const Text('Remind me to ask', style: TextStyle(fontSize: 17)),
                subtitle: Text('Tomorrow morning: ask about “${action.sourcePhrase ?? action.displayText}”'),
                onChanged: (v) async {
                  await db.updateAction(action.id, SavedActionsCompanion(remindToAsk: Value(v)));
                  await db.clearReminders(action.id, kind: 'ask');
                  if (v) await db.addReminder(action.id, nextMorning(), kind: 'ask');
                },
              ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final r in reminders)
                InputChip(
                  avatar: Icon(r.kind == 'ask' ? Icons.help_outline : Icons.alarm, size: 20),
                  label: Text(friendlyDateTime(r.remindAt)),
                  onDeleted: () => db.deleteReminder(r.id),
                  deleteButtonTooltipMessage: 'Remove reminder',
                ),
            ]),
            if (block != null && clear)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(block, style: Theme.of(context).textTheme.bodySmall),
              ),
            if (medicine && clear)
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (!checked)
                  OutlinedButton.icon(
                      onPressed: () => _markChecked(context, db),
                      icon: const Icon(Icons.verified_outlined),
                      label: const Text('Checked with source')),
                if (checked && !action.timeConfirmed)
                  OutlinedButton.icon(
                      onPressed: () => _confirmTime(context, db),
                      icon: const Icon(Icons.schedule),
                      label: const Text('Confirm time')),
              ]),
            if (block == null)
              Wrap(spacing: Space.s, runSpacing: Space.s, children: [
                OutlinedButton.icon(
                    onPressed: () async {
                      final at = await showVoiceReminderSheet(context, language: language);
                      if (at != null) await db.addReminder(action.id, at);
                    },
                    icon: const Icon(Icons.mic_none),
                    label: const Text('Say a time')),
                TextButton.icon(
                    onPressed: () => _addReminder(context, db),
                    icon: const Icon(Icons.add_alarm),
                    label: const Text('Pick a time')),
              ]),
          ],
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
              onPressed: () => db.updateAction(action.id, SavedActionsCompanion(done: Value(!action.done))),
              icon: Icon(action.done ? Icons.undo : Icons.check),
              label: Text(action.done ? 'Not done' : 'Done'),
            ),
            if (!action.done)
              PopupMenuButton<Duration?>(
                tooltip: 'Snooze',
                onSelected: (d) => db.addReminder(
                    action.id,
                    d == null ? nextMorning() : DateTime.now().add(d),
                    kind: clear ? 'action' : 'ask'),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: Duration(hours: 1), child: Text('Remind me in 1 hour')),
                  PopupMenuItem(value: null, child: Text('Remind me tomorrow morning')),
                ],
                child: const IgnorePointer(
                  child: OutlinedButton(onPressed: _noop, child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.snooze),
                    SizedBox(width: 6),
                    Text('Snooze'),
                  ])),
                ),
              ),
            OutlinedButton.icon(
                onPressed: () => ref.read(speechProvider).speak(action.spokenText, language),
                icon: const Icon(Icons.volume_up_outlined),
                label: const Text('Listen')),
            OutlinedButton.icon(
                onPressed: () => _edit(context, db), icon: const Icon(Icons.edit_outlined), label: const Text('Edit')),
            if (!medicine && !checked)
              OutlinedButton.icon(
                  onPressed: () => _markChecked(context, db),
                  icon: const Icon(Icons.verified_outlined),
                  label: const Text('Checked with source')),
            OutlinedButton.icon(
              onPressed: () => _delete(context, db),
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete'),
            ),
          ]),
        ]),
      ),
    );
  }
}

void _noop() {}
