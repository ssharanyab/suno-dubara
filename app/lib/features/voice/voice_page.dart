import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../models/extraction.dart';
import '../../services/voice_recorder.dart';
import '../common/widgets.dart';
import '../summary/summary_page.dart';
import 'voice_flow.dart';

class VoicePage extends ConsumerStatefulWidget {
  const VoicePage({super.key, this.sample = false, this.resumeId, this.recorder});

  final bool sample;
  final int? resumeId;

  /// Injected in tests.
  final VoiceRecorder? recorder;

  @override
  ConsumerState<VoicePage> createState() => _VoicePageState();
}

class _VoicePageState extends ConsumerState<VoicePage> {
  late final VoiceRecorder _recorder = widget.recorder ?? VoiceRecorder();
  late final VoiceFlow _flow;
  StreamSubscription<String>? _flashSub;
  final _typed = TextEditingController();
  final _answer = TextEditingController();

  @override
  void initState() {
    super.initState();
    _flow = VoiceFlow(
      api: ref.read(apiProvider),
      db: ref.read(databaseProvider),
      speech: ref.read(speechProvider),
      recorder: _recorder,
      prefs: () => currentPrefs(ref),
    );
    _flashSub = _flow.flashes.listen((m) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(m),
          action: _flow.undoStack.isNotEmpty && m.contains('undo')
              ? SnackBarAction(label: 'Undo', onPressed: _flow.undo)
              : null,
        ));
    });
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _flow.start(sample: widget.sample, resumeId: widget.resumeId));
  }

  @override
  void dispose() {
    _flashSub?.cancel();
    _flow.dispose();
    if (widget.recorder == null) _recorder.dispose();
    _typed.dispose();
    _answer.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    final saved = _flow.stage == VoiceStage.preview ||
        _flow.stage == VoiceStage.question ||
        _flow.stage == VoiceStage.nothingActionable ||
        _flow.stage == VoiceStage.error;
    if (!_flow.hasSpeech) {
      await _flow.discardDraft();
      if (mounted) Navigator.pop(context);
      return;
    }
    if (_flow.recorder.active) await _flow.recorder.pause();
    if (!mounted) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop here?'),
        content: Text(saved
            ? 'You can keep this as an incomplete draft and finish it later, or discard what you said.'
            : 'What you said so far will be discarded.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, 'continue'), child: const Text('Keep going')),
          if (saved)
            TextButton(onPressed: () => Navigator.pop(context, 'keep'), child: const Text('Keep draft')),
          TextButton(
            onPressed: () => Navigator.pop(context, 'discard'),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'discard':
        await _flow.discardDraft();
        if (mounted) Navigator.pop(context);
      case 'keep':
        await _flow.stopEverything();
        if (mounted) Navigator.pop(context);
      default:
        if (_flow.recorder.active && _flow.mode == RecordMode.conversation) {
          await _flow.recorder.resume();
        }
    }
  }

  /// Record Again discards reviewed work, so ask first.
  Future<void> _recordAgain() async {
    if (_flow.extraction != null || _flow.transcript.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Record again?'),
          content: const Text('What you said and reviewed here will be discarded.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep it')),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text('Record again'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await _flow.recordAgain();
  }

  Future<void> _save({bool asNote = false}) async {
    final id = await _flow.confirmAndSave(asNote: asNote);
    if (!mounted || id == null) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => SummaryPage(conversationId: id, justSaved: true),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.background,
          leading: IconButton(
            tooltip: 'Cancel',
            iconSize: 30,
            icon: const Icon(Icons.close),
            onPressed: _close,
          ),
          centerTitle: true,
          title: const Text('Remember a conversation',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
        ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([_flow, _recorder]),
            builder: (context, _) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _body(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    return switch (_flow.stage) {
      VoiceStage.starting => _centered(context,
          icon: Icons.mic_none, title: 'Getting the microphone ready…', spinner: true),
      VoiceStage.recording => _recording(context),
      VoiceStage.processing =>
        _centered(context, icon: Icons.hearing, title: _flow.message, spinner: true),
      VoiceStage.tryAgain => _tryAgain(context),
      VoiceStage.permissionDenied => _typeInstead(context, denied: true),
      VoiceStage.error => _error(context),
      VoiceStage.nothingActionable => _nothing(context),
      VoiceStage.question => _question(context),
      VoiceStage.preview => _preview(context),
    };
  }

  Widget _centered(BuildContext context,
      {required IconData icon, required String title, bool spinner = false, List<Widget> children = const []}) {
    return ListView(padding: const EdgeInsets.all(24), children: [
      const SizedBox(height: 48),
      Icon(icon, size: 64, color: AppColors.teal),
      const SizedBox(height: 20),
      Text(title,
          textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      if (spinner) ...[
        const SizedBox(height: 28),
        const Center(child: CircularProgressIndicator(strokeWidth: 5)),
      ],
      const SizedBox(height: 28),
      ...children,
    ]);
  }

  // ---------------- recording ----------------

  Widget _recording(BuildContext context) {
    final t = _recorder.tracker;
    final secs = (t?.elapsed.inSeconds ?? 0);
    final countdown = t?.countdown;
    final status = _recorder.paused
        ? 'Recording paused'
        : countdown != null
            ? 'Finishing in $countdown… keep talking to continue'
            : (t?.heardSpeech ?? false)
                ? 'Listening…'
                : 'Listening… start speaking';
    return ListView(padding: const EdgeInsets.fromLTRB(24, 24, 24, 32), children: [
      Text('Tell us what you remember',
          textAlign: TextAlign.center, style: Theme.of(context).textTheme.displaySmall),
      const SizedBox(height: 12),
      Text(status,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 18,
              color: countdown != null ? AppColors.teal : AppColors.muted,
              fontWeight: countdown != null ? FontWeight.w700 : FontWeight.w500)),
      const SizedBox(height: 36),
      DotWaveform(levels: _recorder.levels, active: !_recorder.paused),
      const SizedBox(height: 28),
      Text('${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w800, color: AppColors.ink)),
      Text('Up to 2:00', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 28),
      Wrap(alignment: WrapAlignment.center, spacing: 16, runSpacing: 12, children: [
        OutlinedButton.icon(
          onPressed: _recorder.paused ? _recorder.resume : _recorder.pause,
          icon: Icon(_recorder.paused ? Icons.play_arrow : Icons.pause),
          label: Text(_recorder.paused ? 'Resume' : 'Pause'),
        ),
        FilledButton.icon(
          onPressed: _recorder.finishNow,
          icon: const Icon(Icons.check),
          label: const Text('Done'),
        ),
      ]),
      const SizedBox(height: 8),
      Center(
        child: TextButton.icon(
            onPressed: _close, icon: const Icon(Icons.close), label: const Text('Cancel')),
      ),
      const SizedBox(height: 16),
      TranscriptCard(transcript: _flow.transcript),
    ]);
  }

  Widget _tryAgain(BuildContext context) => _centered(context,
          icon: Icons.hearing_disabled_outlined,
          title: _flow.message,
          children: [
            FilledButton.icon(
                onPressed: _recordAgain,
                icon: const Icon(Icons.mic),
                label: const Text('Try again')),
            const SizedBox(height: 12),
            OutlinedButton.icon(
                onPressed: _flow.showTyping,
                icon: const Icon(Icons.keyboard_outlined),
                label: const Text('Type instead')),
          ]);

  Widget _error(BuildContext context) => _centered(context,
          icon: Icons.cloud_off_outlined,
          title: 'Something went wrong',
          children: [
            Text(_flow.message,
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 24),
            if (_flow.retry != null)
              FilledButton.icon(
                  onPressed: _flow.retry, icon: const Icon(Icons.refresh), label: const Text('Try again')),
            const SizedBox(height: 12),
            OutlinedButton.icon(
                onPressed: _recordAgain, icon: const Icon(Icons.mic), label: const Text('Record again')),
            if (_flow.transcript.isNotEmpty) ...[
              const SizedBox(height: 20),
              TranscriptCard(transcript: _flow.transcript, initiallyExpanded: true),
            ],
          ]);

  Widget _typeInstead(BuildContext context, {required bool denied}) {
    return ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.keyboard_outlined, size: 56, color: AppColors.teal),
      const SizedBox(height: 12),
      Text(denied && !_flow.recorder.active ? 'Type what you heard' : 'Type instead',
          textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(
        'If the microphone isn’t allowed, you can type here, or use Wispr Flow dictation to speak into this box. '
        'To use the microphone, allow it in the browser’s address bar and tap “Try microphone again”.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 20),
      TextField(
        controller: _typed,
        minLines: 4,
        maxLines: 10,
        autofocus: true,
        style: const TextStyle(fontSize: 18, height: 1.5),
        decoration: const InputDecoration(
            hintText: 'e.g. Doctor said take the tablet after breakfast. Blood test next Monday.'),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
          onPressed: () => _flow.useTypedWords(_typed.text),
          icon: const Icon(Icons.check),
          label: const Text('Use these words')),
      const SizedBox(height: 12),
      OutlinedButton.icon(
          onPressed: _recordAgain, icon: const Icon(Icons.mic), label: const Text('Try microphone again')),
    ]);
  }

  Widget _nothing(BuildContext context) => _centered(context,
          icon: Icons.sticky_note_2_outlined,
          title: 'Nothing to act on was clear',
          children: [
            Text('You can keep it as a note, or record it again with more detail.',
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 24),
            FilledButton.icon(
                onPressed: () => _save(asNote: true),
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save as Note')),
            const SizedBox(height: 12),
            OutlinedButton.icon(
                onPressed: _recordAgain, icon: const Icon(Icons.mic), label: const Text('Record Again')),
            const SizedBox(height: 20),
            TranscriptCard(
                transcript: _flow.transcript,
                originalTranscript: _flow.originalTranscript,
                onSubmitEdit: _flow.updateTranscript,
                initiallyExpanded: true),
          ]);

  // ---------------- questions ----------------

  Widget _question(BuildContext context) {
    final q = _flow.currentQuestion;
    final item = _flow.currentItem;
    if (q == null || item == null) return const SizedBox.shrink();
    final listening = _flow.micOpen && _recorder.active;
    return ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 32), children: [
      if (_flow.extraction?.emergency ?? false) const EmergencyBanner(),
      if (_flow.sampleMode) const SampleBanner(),
      Text('Question ${_flow.questionNumber} of ${_flow.questionTotal}',
          style: const TextStyle(fontSize: 16, color: AppColors.muted, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Text(q.prompt, style: Theme.of(context).textTheme.headlineSmall),
      YouSaid(q.sourcePhrase),
      if (item.isMedicine) const MedicineNotice(),
      const SizedBox(height: 16),
      if (q.choices.isNotEmpty)
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final c in q.choices)
            ActionChip(
              label: Text(c),
              avatar: const Icon(Icons.radio_button_unchecked, size: 20),
              onPressed: _flow.busy ? null : () => _flow.submitAnswer(c, typed: true),
            ),
        ]),
      const SizedBox(height: 16),
      AppCard(
        child: Row(children: [
          Icon(listening ? Icons.graphic_eq : Icons.mic_off_outlined,
              color: listening ? AppColors.teal : AppColors.muted, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _flow.busy
                  ? (_flow.questionNote ?? 'Working…')
                  : listening
                      ? 'Listening for your answer…'
                      : (_flow.questionNote ?? 'Tap to answer by voice'),
              style: const TextStyle(fontSize: 17),
            ),
          ),
          if (_flow.busy)
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3))
          else if (listening)
            TextButton(onPressed: _recorder.finishNow, child: const Text('Done'))
          else
            IconButton.filled(
              tooltip: 'Answer by voice',
              iconSize: 30,
              onPressed: _flow.listenForAnswer,
              icon: const Icon(Icons.mic),
            ),
        ]),
      ),
      if (_flow.pendingAnswer != null && !_flow.busy)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton.icon(
              onPressed: _flow.retryPendingAnswer,
              icon: const Icon(Icons.refresh),
              label: const Text('Try that answer again')),
        ),
      const SizedBox(height: 12),
      TextField(
        controller: _answer,
        autofocus: _flow.typingOffered,
        style: const TextStyle(fontSize: 18),
        textInputAction: TextInputAction.send,
        onSubmitted: (v) {
          _flow.submitAnswer(v, typed: true);
          _answer.clear();
        },
        decoration: InputDecoration(
          labelText: _flow.typingOffered ? 'Please type your answer' : 'Or type your answer',
          suffixIcon: IconButton(
            tooltip: 'Send answer',
            icon: const Icon(Icons.send),
            onPressed: () {
              _flow.submitAnswer(_answer.text, typed: true);
              _answer.clear();
            },
          ),
        ),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(
          child: OutlinedButton(
              onPressed: _flow.busy ? null : _flow.dontKnow, child: const Text('I don’t know')),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
              onPressed: _flow.busy ? null : _flow.skipToSummary, child: const Text('Skip to Summary')),
        ),
      ]),
      const SizedBox(height: 20),
      TranscriptCard(
        transcript: _flow.transcript,
        originalTranscript: _flow.originalTranscript,
        onSubmitEdit: _flow.updateTranscript,
      ),
    ]);
  }

  // ---------------- preview ----------------

  Widget _preview(BuildContext context) {
    final ext = _flow.extraction;
    if (ext == null) return const SizedBox.shrink();
    final groups = <ActionGroup, List<ActionItem>>{};
    for (final item in ext.items) {
      groups
          .putIfAbsent(
              groupFor(category: item.category, status: item.status, amount: item.amount, date: item.date),
              () => [])
          .add(item);
    }
    return ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 32), children: [
      if (ext.emergency) const EmergencyBanner(),
      if (ext.sampleMode) const SampleBanner(),
      Text('Here’s what we understood', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(ext.context, style: Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height: 8),
      Text(
        '${ext.items.length} ${ext.items.length == 1 ? 'action' : 'actions'} · '
        '${ext.unresolvedCount} to confirm',
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.teal),
      ),
      for (final g in ActionGroup.values)
        if (groups[g] != null) ...[
          SectionHeader(g.label, count: groups[g]!.length),
          for (final item in groups[g]!)
            PreviewActionCard(
              item: item,
              correcting: _flow.correctingItemId == item.id,
              onListen: () => _flow.listen(item),
              onVoiceCorrect: () => _flow.correctByVoice(item),
              onEdit: () async {
                final changes = await showEditSheet(context,
                    displayText: item.displayText,
                    date: item.date,
                    time: item.time,
                    amount: item.amount,
                    clear: item.isClear);
                if (changes != null) await _flow.correctFields(item, changes);
              },
            ),
        ],
      if (_flow.undoStack.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
              onPressed: _flow.undo, icon: const Icon(Icons.undo), label: const Text('Undo last correction')),
        ),
      const SizedBox(height: 16),
      TranscriptCard(transcript: _flow.transcript, originalTranscript: _flow.originalTranscript),
      const SizedBox(height: 24),
      FilledButton.icon(
          onPressed: _save, icon: const Icon(Icons.check_circle_outline), label: const Text('Confirm & Save')),
      const SizedBox(height: 12),
      OutlinedButton.icon(
          onPressed: _recordAgain, icon: const Icon(Icons.mic), label: const Text('Record again')),
    ]);
  }
}
