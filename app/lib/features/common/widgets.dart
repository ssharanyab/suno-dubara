import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/extraction.dart';

IconData categoryIcon(String category) {
  final c = category.toLowerCase();
  if (c.contains('medic')) return Icons.medication_outlined;
  if (c.contains('money') || c.contains('pay') || c.contains('bill')) {
    return Icons.payments_outlined;
  }
  if (c.contains('bring') || c.contains('document')) return Icons.description_outlined;
  if (c.contains('test') || c.contains('appoint') || c.contains('deadline')) {
    return Icons.event_outlined;
  }
  if (c.contains('note') || c.contains('info')) return Icons.sticky_note_2_outlined;
  return Icons.task_alt;
}

(Color, Color) statusColors(ItemStatus s) => switch (s) {
      ItemStatus.clear => (AppColors.secondary, AppColors.raised),
      ItemStatus.unclear => (AppColors.amber, AppColors.amberSoft),
      ItemStatus.missing => (AppColors.amber, AppColors.amberSoft),
      ItemStatus.conflicting => (AppColors.danger, AppColors.dangerSoft),
    };

String friendlyWhenOf(ActionItem item) => friendlyWhen(item.date, item.time);

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction, this.count, this.color});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final int? count;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Space.xxl, bottom: Space.m),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color)),
            if (count != null) ...[
              const SizedBox(width: Space.s),
              Text('$count',
                  style: const TextStyle(fontSize: 18, color: AppColors.muted, fontFeatures: [FontFeature.tabularFigures()])),
            ],
            const Spacer(),
            if (actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, required this.color, required this.background});
  final IconData icon;
  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: Space.l),
        padding: const EdgeInsets.all(Space.l),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(Radii.control)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: Space.m),
          Expanded(child: Text(text, style: TextStyle(fontSize: 17, height: 1.4, fontWeight: FontWeight.w500, color: color))),
        ]),
      );
}

class EmergencyBanner extends StatelessWidget {
  const EmergencyBanner({super.key});

  @override
  Widget build(BuildContext context) => const _Notice(
      icon: Icons.emergency_outlined,
      text: 'This may be an emergency. In India, call 112 now.',
      color: AppColors.danger,
      background: AppColors.dangerSoft);
}

class SampleBanner extends StatelessWidget {
  const SampleBanner({super.key});

  @override
  Widget build(BuildContext context) => const _Notice(
      icon: Icons.science_outlined,
      text: 'Sample mode. This is an example, not an analysis of your words.',
      color: AppColors.amber,
      background: AppColors.amberSoft);
}

/// "How I checked this": the server's own checks behind one item, folded away until asked for.
class HowIChecked extends StatelessWidget {
  const HowIChecked(this.checks, {super.key});
  final List<String> checks;

  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: Space.s),
          leading: const Icon(Icons.fact_check_outlined, size: 20, color: AppColors.secondary),
          title: const Text('How I checked this', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          children: [
            for (final c in checks)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.xs),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('✓ ', style: TextStyle(fontSize: 15, color: AppColors.secondary)),
                  Expanded(child: Text(c, style: const TextStyle(fontSize: 15, color: AppColors.secondary))),
                ]),
              ),
          ],
        ),
      );
}

/// Details that were not asked aloud because a reminder does not need them. Kept, never guessed.
class AskLaterCard extends StatelessWidget {
  const AskLaterCard({super.key, required this.ext});
  final Extraction ext;

  @override
  Widget build(BuildContext context) {
    final medical = ext.askLater.any((q) {
      final c = ext.item(q.itemId)?.category.toLowerCase() ?? '';
      return c.contains('medic') || c.contains('health') || c.contains('test');
    });
    return Padding(
      padding: const EdgeInsets.only(top: Space.l),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.medical_information_outlined, size: 20, color: AppColors.amber),
            const SizedBox(width: Space.s),
            Text(medical ? 'Ask the doctor' : 'Check later',
                style: Theme.of(context).textTheme.titleMedium),
          ]),
          const SizedBox(height: Space.xs),
          const Text('Not said in the conversation. Not needed for the reminder, so I didn’t guess.',
              style: TextStyle(fontSize: 14, color: AppColors.secondary)),
          for (final q in ext.askLater) ...[
            const SizedBox(height: Space.s),
            Text('• ${q.prompt}', style: const TextStyle(fontSize: 16)),
            Text('  You said: “${q.sourcePhrase}”',
                style: const TextStyle(fontSize: 14, color: AppColors.secondary, fontStyle: FontStyle.italic)),
          ],
        ]),
      ),
    );
  }
}

/// Shown when the server read the words with simple rules because no AI model answered.
class LimitedBanner extends StatelessWidget {
  const LimitedBanner({super.key});

  @override
  Widget build(BuildContext context) => const _Notice(
      icon: Icons.rule_outlined,
      text: 'Basic mode. The AI service was busy, so this was read with simple rules. Please check every item.',
      color: AppColors.amber,
      background: AppColors.amberSoft);
}

class MedicineNotice extends StatelessWidget {
  const MedicineNotice({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: Space.s),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.health_and_safety_outlined, size: 18, color: AppColors.danger),
          ),
          SizedBox(width: Space.s),
          Expanded(
            child: Text('Check medicines with a doctor or pharmacist',
                style: TextStyle(fontSize: 15, color: AppColors.danger, fontWeight: FontWeight.w500)),
          ),
        ]),
      );
}

/// The signature: the exact words that were said, in the speaker's own script,
/// set off by a thin teal rule. Shown wherever a fact came from speech.
class YouSaid extends StatelessWidget {
  const YouSaid(this.phrase, {super.key});
  final String phrase;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: Space.m),
        padding: const EdgeInsets.fromLTRB(Space.m, Space.xs, Space.s, Space.xs),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: AppColors.teal, width: 3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('You said', style: TextStyle(fontSize: 14, color: AppColors.muted)),
          const SizedBox(height: 2),
          Text('“$phrase”', style: const TextStyle(fontSize: 18, height: 1.4, color: AppColors.ink)),
        ]),
      );
}

/// One quiet line under a card: where the fact stands.
class TrustLine extends StatelessWidget {
  const TrustLine({super.key, this.checkedBy});
  final String? checkedBy;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Space.m),
        child: Row(children: [
          Icon(checkedBy == null ? Icons.history_edu_outlined : Icons.verified_outlined,
              size: 18, color: checkedBy == null ? AppColors.muted : AppColors.teal),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(checkedBy == null ? 'Remembered, not verified' : 'Checked with $checkedBy',
                style: TextStyle(fontSize: 15, color: checkedBy == null ? AppColors.muted : AppColors.teal)),
          ),
        ]),
      );
}

/// Card for one action in the preview (voice flow).
class PreviewActionCard extends StatelessWidget {
  const PreviewActionCard({
    super.key,
    required this.item,
    required this.onListen,
    required this.onEdit,
    required this.onVoiceCorrect,
    this.correcting = false,
  });

  final ActionItem item;
  final VoidCallback onListen;
  final VoidCallback onEdit;
  final VoidCallback onVoiceCorrect;
  final bool correcting;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = statusColors(item.status);
    final when = friendlyWhen(item.date, item.time);
    final open = !item.isClear;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.m),
      child: AppCard(
        borderColor: open ? AppColors.amber.withValues(alpha: 0.35) : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconBadge(icon: categoryIcon(item.category), background: bg, color: fg),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.displayText, style: Theme.of(context).textTheme.titleMedium),
                if (when.isNotEmpty || item.amount != null) ...[
                  const SizedBox(height: Space.xs),
                  Text(
                    [if (when.isNotEmpty) when, if (item.amount != null) '${amountLabel(item.category)}: ${item.amount}']
                        .join(' · '),
                    style: const TextStyle(fontSize: 16, color: AppColors.secondary),
                  ),
                ],
                if (open) ...[
                  const SizedBox(height: Space.s),
                  StatusPill(statusLabel(item.status), color: fg, background: bg),
                ],
              ]),
            ),
          ]),
          if (item.sourcePhrase != null) YouSaid(item.sourcePhrase!),
          if (item.isMedicine) const MedicineNotice(),
          if (item.risk != null && !item.isMedicine)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(item.risk!, style: Theme.of(context).textTheme.bodySmall),
            ),
          const TrustLine(),
          if (item.checks.isNotEmpty) HowIChecked(item.checks),
          const SizedBox(height: Space.m),
          Wrap(spacing: Space.s, runSpacing: Space.s, children: [
            OutlinedButton.icon(onPressed: onListen, icon: const Icon(Icons.volume_up_outlined, size: 20), label: const Text('Listen')),
            OutlinedButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 20), label: const Text('Edit')),
            OutlinedButton.icon(
                onPressed: correcting ? null : onVoiceCorrect,
                icon: Icon(correcting ? Icons.graphic_eq : Icons.mic_none, size: 20),
                label: Text(correcting ? 'Listening' : 'Say correction')),
          ]),
        ]),
      ),
    );
  }
}

/// Collapsible transcript card: "Original words are kept. Edit if needed."
class TranscriptCard extends StatefulWidget {
  const TranscriptCard({
    super.key,
    required this.transcript,
    this.originalTranscript,
    this.onSubmitEdit,
    this.initiallyExpanded = false,
  });

  final String transcript;
  final String? originalTranscript;
  final ValueChanged<String>? onSubmitEdit;
  final bool initiallyExpanded;

  @override
  State<TranscriptCard> createState() => _TranscriptCardState();
}

class _TranscriptCardState extends State<TranscriptCard> {
  late bool _open = widget.initiallyExpanded;
  late final _controller = TextEditingController(text: widget.transcript);

  @override
  void didUpdateWidget(covariant TranscriptCard old) {
    super.didUpdateWidget(old);
    if (old.transcript != widget.transcript) _controller.text = widget.transcript;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final edited = widget.originalTranscript != null &&
        widget.originalTranscript!.isNotEmpty &&
        widget.originalTranscript != widget.transcript;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
            child: Row(children: [
              const Icon(Icons.notes, size: 28, color: AppColors.muted),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Transcript', style: Theme.of(context).textTheme.titleMedium),
                  Text(
                      widget.onSubmitEdit == null
                          ? 'Original words are kept'
                          : 'Original words are kept. Edit if needed',
                      style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
              Icon(_open ? Icons.expand_less : Icons.expand_more, size: 30),
            ]),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (widget.transcript.isEmpty)
                Text('Your words appear here after processing',
                    style: Theme.of(context).textTheme.bodySmall)
              else if (widget.onSubmitEdit == null)
                SelectableText(widget.transcript, style: const TextStyle(fontSize: 18, height: 1.5))
              else ...[
                TextField(
                  controller: _controller,
                  minLines: 3,
                  maxLines: 8,
                  style: const TextStyle(fontSize: 18, height: 1.5),
                  decoration: const InputDecoration(labelText: 'Your words'),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => widget.onSubmitEdit!(_controller.text),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Update from edited words'),
                  ),
                ),
              ],
              if (edited) ...[
                const SizedBox(height: 14),
                Text('Original words', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                SelectableText(widget.originalTranscript!,
                    style: const TextStyle(fontSize: 16, color: AppColors.muted)),
              ],
            ]),
          ),
      ]),
    );
  }
}

/// Animated dot waveform from recent microphone levels (matches the screenshot style).
class DotWaveform extends StatelessWidget {
  const DotWaveform({super.key, required this.levels, this.active = true});

  final List<double> levels;
  final bool active;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 90,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final l in levels.take(28))
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                width: 7,
                height: active ? 8 + 72 * l : 8,
                decoration: BoxDecoration(
                  color: active ? AppColors.teal : AppColors.teal.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
          ],
        ),
      );
}

/// Edit sheet for one action: wording, date, time, amount, and whether it is clear.
Future<Map<String, String?>?> showEditSheet(
  BuildContext context, {
  required String displayText,
  required String? date,
  required String? time,
  required String? amount,
  required bool clear,
}) {
  return showModalBottomSheet<Map<String, String?>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _EditSheet(
        displayText: displayText, date: date, time: time, amount: amount, clear: clear),
  );
}

class _EditSheet extends StatefulWidget {
  const _EditSheet({
    required this.displayText,
    required this.date,
    required this.time,
    required this.amount,
    required this.clear,
  });

  final String displayText;
  final String? date;
  final String? time;
  final String? amount;
  final bool clear;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final _text = TextEditingController(text: widget.displayText);
  late final _amount = TextEditingController(text: widget.amount ?? '');
  late String? _date = widget.date;
  late String? _time = widget.time;
  late bool _clear = widget.clear;

  @override
  void dispose() {
    _text.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: parseIsoDate(_date) ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => _date = isoDate(picked));
  }

  Future<void> _pickTime() async {
    final parts = _time?.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: parts != null && parts.length == 2
          ? TimeOfDay(hour: int.tryParse(parts[0]) ?? 9, minute: int.tryParse(parts[1]) ?? 0)
          : const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) {
      setState(() => _time =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
    }
  }

  void _save() {
    final changes = <String, String?>{};
    final text = _text.text.trim();
    if (text.isNotEmpty && text != widget.displayText) {
      changes['display_text'] = text;
      changes['spoken_text'] = text;
    }
    if (_date != widget.date) changes['date'] = _date;
    if (_time != widget.time) changes['time'] = _time;
    final amount = _amount.text.trim().isEmpty ? null : _amount.text.trim();
    if (amount != widget.amount) changes['amount'] = amount;
    if (_clear != widget.clear) changes['status'] = _clear ? 'clear' : 'unclear';
    Navigator.pop(context, changes);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Edit action', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            maxLines: 3,
            minLines: 1,
            style: const TextStyle(fontSize: 18),
            decoration: const InputDecoration(labelText: 'What to do'),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(_date == null ? 'Add date' : friendlyWhen(_date, null)),
              ),
            ),
            if (_date != null)
              IconButton(
                  tooltip: 'Remove date',
                  onPressed: () => setState(() => _date = null),
                  icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.schedule),
                label: Text(_time ?? 'Add time'),
              ),
            ),
            if (_time != null)
              IconButton(
                  tooltip: 'Remove time',
                  onPressed: () => setState(() => _time = null),
                  icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            style: const TextStyle(fontSize: 18),
            decoration: const InputDecoration(labelText: 'Amount (optional)'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _clear,
            onChanged: (v) => setState(() => _clear = v),
            title: const Text('These details are correct', style: TextStyle(fontSize: 17)),
            subtitle: const Text('Turn off if something still needs checking.'),
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _save, child: const Text('Save changes')),
        ]),
      ),
    );
  }
}
