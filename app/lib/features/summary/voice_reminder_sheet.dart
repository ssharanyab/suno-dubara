import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/voice_lines.dart';
import '../../services/api_client.dart';
import '../common/voice_orb.dart';
import '../common/voice_session.dart';

/// "Mujhe kal shaam 6 baje yaad dilana": say a time, hear it read back, confirm.
/// Returns the confirmed future time, or null.
Future<DateTime?> showVoiceReminderSheet(BuildContext context, {required String language}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.card,
    builder: (_) => _VoiceReminderSheet(language: language),
  );
}

class _VoiceReminderSheet extends ConsumerStatefulWidget {
  const _VoiceReminderSheet({required this.language});
  final String language;

  @override
  ConsumerState<_VoiceReminderSheet> createState() => _VoiceReminderSheetState();
}

class _VoiceReminderSheetState extends ConsumerState<_VoiceReminderSheet> {
  late final VoiceSession _voice = VoiceSession(api: ref.read(apiProvider), speech: ref.read(speechProvider));
  late final VoiceLines _lines = VoiceLines(widget.language);
  String? _heard;
  DateTime? _at;
  bool _askPeriod = false;
  String? _note;

  bool get _hi => widget.language == 'hi';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _voice.dispose();
    super.dispose();
  }

  Future<void> _say(String text) async {
    if (currentPrefs(ref).voiceReplies) await _voice.say(text, widget.language);
  }

  Future<void> _start() async {
    setState(() {
      _at = null;
      _askPeriod = false;
      _note = null;
    });
    await _say(_hi ? 'कब याद दिलाऊँ?' : 'When should I remind you?');
    if (!mounted) return;
    final heard = await _voice.listen();
    if (!mounted) return;
    if (heard == null) return setState(() => _note = 'Nothing heard. Tap the circle and say a time');
    await _read(heard);
  }

  Future<void> _read(String text) async {
    setState(() {
      _heard = text;
      _note = null;
    });
    try {
      final result = await _voice.think(() => ref.read(apiProvider).reminderTime(text, widget.language));
      if (!mounted) return;
      if (result.at != null) {
        setState(() => _at = result.at);
        await _say(_lines.reminderConfirm(result.at!));
        if (!mounted || _at == null) return;
        // Voice-first: listen for yes or no, buttons stay as backup.
        final reply = await _voice.listen();
        if (!mounted || reply == null) return;
        switch (classifyYesNo(reply)) {
          case YesNo.yes:
            return _confirm();
          case YesNo.no:
            return _start();
          case YesNo.unclear:
            setState(() => _note = 'Tap Set reminder, or Say again');
        }
      } else if (result.needs == 'period') {
        setState(() => _askPeriod = true);
        await _say(_hi ? 'सुबह या शाम?' : 'Morning or evening?');
      } else {
        setState(() => _note = _lines.reminderNotUnderstood());
        await _say(_lines.reminderNotUnderstood());
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _note = e.message);
    }
  }

  void _confirm() {
    final at = _at;
    if (at == null || !at.isAfter(DateTime.now())) return;
    Navigator.pop(context, at);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.xl + MediaQuery.viewInsetsOf(context).bottom),
        child: ListenableBuilder(
          listenable: _voice,
          builder: (context, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Remind me', style: text.headlineSmall),
            const SizedBox(height: Space.xs),
            Text('Say a time, like “kal shaam 6 baje” or “tomorrow at 9 am”', style: text.bodySmall),
            const SizedBox(height: Space.l),
            Center(
              child: VoiceOrb(
                phase: _voice.phase,
                level: _voice.level,
                size: 96,
                onTap: _voice.phase == VoicePhase.idle ? _start : _voice.tap,
              ),
            ),
            if (_heard != null) ...[
              const SizedBox(height: Space.l),
              Text('You said “$_heard”', style: const TextStyle(fontSize: 16, color: AppColors.secondary)),
            ],
            if (_at != null) ...[
              const SizedBox(height: Space.s),
              Text(DateFormat('EEEE d MMMM, h:mm a').format(_at!), style: text.titleLarge),
            ],
            if (_askPeriod) ...[
              const SizedBox(height: Space.m),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                      onPressed: () => _read('${_heard ?? ''} subah'), child: const Text('Morning')),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: OutlinedButton(
                      onPressed: () => _read('${_heard ?? ''} shaam'), child: const Text('Evening')),
                ),
              ]),
            ],
            if (_note != null) ...[
              const SizedBox(height: Space.s),
              Text(_note!, style: text.bodySmall),
            ],
            const SizedBox(height: Space.l),
            FilledButton.icon(
              onPressed: _at == null ? null : _confirm,
              icon: const Icon(Icons.alarm_add),
              label: const Text('Set reminder'),
            ),
            const SizedBox(height: Space.s),
            TextButton(onPressed: _start, child: const Text('Say again')),
          ]),
        ),
      ),
    );
  }
}
