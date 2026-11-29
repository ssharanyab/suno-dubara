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
      ItemStatus.clear => (AppColors.teal, AppColors.tealSoft),
      ItemStatus.unclear => (AppColors.amber, AppColors.amberSoft),
      ItemStatus.missing => (AppColors.amber, AppColors.amberSoft),
      ItemStatus.conflicting => (AppColors.danger, AppColors.dangerSoft),
    };

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction, this.count});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final int? count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(count == null ? title : '$title ($count)',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 24)),
            ),
            if (actionLabel != null)
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      );
}

class EmergencyBanner extends StatelessWidget {
  const EmergencyBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.danger),
        ),
        child: const Row(children: [
          Icon(Icons.emergency_outlined, color: AppColors.danger, size: 30),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'This may be an emergency. In India, call 112 now.',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.danger),
            ),
          ),
        ]),
      );
}

class SampleBanner extends StatelessWidget {
  const SampleBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.amberSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(children: [
          Icon(Icons.science_outlined, color: AppColors.amber),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Sample mode — an example, not an analysis of your words. Add a Gemini key to use real results.',
              style: TextStyle(fontSize: 16, color: AppColors.amber, fontWeight: FontWeight.w600),
            ),
          ),
        ]),
      );
}

class MedicineNotice extends StatelessWidget {
  const MedicineNotice({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Row(children: [
          Icon(Icons.health_and_safety_outlined, size: 20, color: AppColors.danger),
          SizedBox(width: 6),
          Expanded(
            child: Text('Medicines need confirmation from a doctor or pharmacist.',
                style: TextStyle(fontSize: 15, color: AppColors.danger, fontWeight: FontWeight.w600)),
          ),
        ]),
      );
}

/// "You said: …" quote of the exact source phrase.
class YouSaid extends StatelessWidget {
  const YouSaid(this.phrase, {super.key});
  final String phrase;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text.rich(TextSpan(children: [
          const TextSpan(
              text: 'You said: ',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted)),
          TextSpan(text: '“$phrase”', style: const TextStyle(fontStyle: FontStyle.italic)),
        ]), style: const TextStyle(fontSize: 16, color: AppColors.ink)),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconBadge(icon: categoryIcon(item.category), background: bg, color: fg, size: 46),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.displayText, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  StatusPill(statusLabel(item.status), color: fg, background: bg),
                  const StatusPill('Remembered, not verified'),
                ]),
              ]),
            ),
          ]),
          if (when.isNotEmpty || item.amount != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                [if (when.isNotEmpty) when, if (item.amount != null) 'Amount: ${item.amount}']
                    .join('   ·   '),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          if (item.sourcePhrase != null) YouSaid(item.sourcePhrase!),
          if (item.isMedicine) const MedicineNotice(),
          if (item.risk != null && !item.isMedicine)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(item.risk!, style: Theme.of(context).textTheme.bodySmall),
            ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
                onPressed: onListen,
                icon: const Icon(Icons.volume_up_outlined),
                label: const Text('Listen')),
            OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit')),
            OutlinedButton.icon(
                onPressed: correcting ? null : onVoiceCorrect,
                icon: Icon(correcting ? Icons.graphic_eq : Icons.mic_none),
                label: Text(correcting ? 'Listening…' : 'Say correction')),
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
                          ? 'Original words are kept.'
                          : 'Original words are kept. Edit if needed.',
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
                Text('Your words will appear here after processing.',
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
