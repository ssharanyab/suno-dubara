import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../models/extraction.dart';
import '../../services/voice_recorder.dart';
import '../common/voice_orb.dart';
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
    _flow.addListener(_onFlow);
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _flow.start(sample: widget.sample, resumeId: widget.resumeId));
  }

  bool _saving = false;

  /// Teach-back ends by saving, so the whole flow can be done by voice.
  void _onFlow() {
    if (_flow.teachFinished && !_saving) {
      _saving = true;
      _save();
    }
  }

  @override
  void dispose() {
    _flashSub?.cancel();
    _flow.removeListener(_onFlow);
    _flow.dispose();
    if (widget.recorder == null) _recorder.dispose();
    _typed.dispose();
    _answer.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    final saved = _flow.stage == VoiceStage.preview ||
        _flow.stage == VoiceStage.teachBack ||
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
      child: ListenableBuilder(
        listenable: Listenable.merge([_flow, _recorder]),
        builder: (context, _) {
          final dark = _flow.stage == VoiceStage.recording;
          final body = SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: AnimatedSwitcher(
                  duration: Motion.enter,
                  switchInCurve: Motion.curve,
                  child: KeyedSubtree(key: ValueKey(_flow.stage), child: _body(context)),
                ),
              ),
            ),
          );
          return Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              foregroundColor: dark ? Colors.white : AppColors.ink,
              leading: Padding(
                padding: const EdgeInsets.only(left: Space.s),
                child: IconButton(
                  tooltip: 'Close',
                  style: IconButton.styleFrom(
                      backgroundColor: dark ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.6)),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _close,
                ),
              ),
              title: _progressDots(dark),
            ),
            body: dark ? MeshBackground(dark: true, child: body) : body,
          );
        },
      ),
    );
  }

  /// Small step dots: record, questions, check, save.
  Widget _progressDots(bool dark) {
    final step = switch (_flow.stage) {
      VoiceStage.recording || VoiceStage.starting => 0,
      VoiceStage.processing || VoiceStage.question => 1,
      VoiceStage.preview || VoiceStage.teachBack => 2,
      _ => -1,
    };
    if (step < 0) return const SizedBox.shrink();
    final on = dark ? Colors.white : AppColors.tealBright;
    final off = dark ? Colors.white24 : const Color(0x2E10201F);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < 3; i++)
        AnimatedContainer(
          duration: Motion.quick,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == step ? 26 : 10,
          height: 10,
          decoration: BoxDecoration(color: i <= step ? on : off, borderRadius: BorderRadius.circular(6)),
        ),
    ]);
  }

  double get _level {
    final l = _recorder.levels;
    if (l.isEmpty) return 0;
    final tail = l.sublist(l.length - 3);
    return tail.reduce((a, b) => a + b) / tail.length;
  }

  /// The one voice control: tap to stop speech, to finish listening, or to start.
  Widget _orb({required VoidCallback? onIdleTap, double size = 132}) {
    final phase = _flow.phase;
    return Center(
      child: VoiceOrb(
        phase: phase,
        level: _level,
        size: size,
        onTap: switch (phase) {
          VoicePhase.speaking => _flow.interrupt,
          VoicePhase.listening => _recorder.finishNow,
          VoicePhase.thinking => null,
          VoicePhase.idle => onIdleTap,
        },
      ),
    );
  }

  Widget _body(BuildContext context) {
    return switch (_flow.stage) {
      VoiceStage.starting => _centered(context, title: 'Getting the microphone ready'),
      VoiceStage.recording => _recording(context),
      VoiceStage.processing => _centered(context, title: _flow.message.replaceAll('…', '')),
      VoiceStage.tryAgain => _tryAgain(context),
      VoiceStage.permissionDenied => _typeInstead(context),
      VoiceStage.error => _error(context),
      VoiceStage.nothingActionable => _nothing(context),
      VoiceStage.question => _question(context),
      VoiceStage.preview => _preview(context),
      VoiceStage.teachBack => _teachBack(context),
    };
  }

  Widget _list(List<Widget> children) => ListView(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.xxl + Space.xxl, Space.l, Space.xxxl), children: children);

  Widget _centered(BuildContext context, {required String title, List<Widget> children = const []}) {
    return _list([
      const SizedBox(height: Space.xxl),
      _orb(onIdleTap: null),
      const SizedBox(height: Space.l),
      Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: Space.xl),
      ...children,
    ]);
  }

  Widget _message(BuildContext context,
      {required IconData icon, required String title, String? body, List<Widget> actions = const []}) {
    return _list([
      const SizedBox(height: Space.xxl),
      Center(child: IconBadge(icon: icon, size: 64)),
      const SizedBox(height: Space.l),
      Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      if (body != null) ...[
        const SizedBox(height: Space.s),
        Text(body, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
      ],
      const SizedBox(height: Space.xl),
      for (final a in actions) Padding(padding: const EdgeInsets.only(bottom: Space.m), child: a),
    ]);
  }

  // ---------------- recording ----------------

  Widget _recording(BuildContext context) {
    final t = _recorder.tracker;
    final secs = (t?.elapsed.inSeconds ?? 0);
    final countdown = t?.countdown;
    final status = _recorder.paused
        ? 'Paused · tap Resume to go on'
        : countdown != null
            ? 'Finishing in $countdown · keep talking to continue'
            : (t?.heardSpeech ?? false)
                ? 'Keep going, I’m listening'
                : 'Start speaking when you’re ready';
    const white = Colors.white;
    return _list([
      const SizedBox(height: Space.xl),
      Text('Tell me what\nyou heard',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(color: white)),
      const SizedBox(height: Space.s),
      const Text('Hindi, Hinglish or English',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.white70)),
      const SizedBox(height: Space.xl),
      Center(
        child: VoiceOrb(
          phase: _recorder.paused ? VoicePhase.idle : VoicePhase.listening,
          level: _level,
          size: 170,
          onDark: true,
          onTap: _recorder.paused ? _recorder.resume : _recorder.finishNow,
        ),
      ),
      const SizedBox(height: Space.l),
      Text(status, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: white)),
      const SizedBox(height: Space.xs),
      Text('${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')} of 2:00',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: Colors.white70, fontFeatures: [FontFeature.tabularFigures()])),
      const SizedBox(height: Space.xl),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: white,
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                side: const BorderSide(color: Colors.white30)),
            onPressed: _recorder.paused ? _recorder.resume : _recorder.pause,
            icon: Icon(_recorder.paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
            label: Text(_recorder.paused ? 'Resume' : 'Pause'),
          ),
        ),
        const SizedBox(width: Space.m),
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: white, foregroundColor: AppColors.speakingDeep),
            onPressed: _recorder.finishNow,
            icon: const Icon(Icons.check_rounded),
            label: const Text('Done'),
          ),
        ),
      ]),
      const SizedBox(height: Space.s),
      Center(
        child: TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white70),
            onPressed: _close,
            child: const Text('Cancel')),
      ),
    ]);
  }

  Widget _tryAgain(BuildContext context) => _message(context,
          icon: Icons.hearing_disabled_outlined,
          title: _flow.message,
          actions: [
            FilledButton.icon(onPressed: _recordAgain, icon: const Icon(Icons.mic), label: const Text('Try again')),
            OutlinedButton.icon(
                onPressed: _flow.showTyping, icon: const Icon(Icons.keyboard_outlined), label: const Text('Type instead')),
          ]);

  Widget _error(BuildContext context) => _message(context,
          icon: Icons.cloud_off_outlined,
          title: 'Something went wrong',
          body: _flow.message,
          actions: [
            if (_flow.retry != null)
              FilledButton.icon(onPressed: _flow.retry, icon: const Icon(Icons.refresh), label: const Text('Try again')),
            OutlinedButton.icon(onPressed: _recordAgain, icon: const Icon(Icons.mic), label: const Text('Record again')),
            if (_flow.transcript.isNotEmpty) TranscriptCard(transcript: _flow.transcript, initiallyExpanded: true),
          ]);

  Widget _typeInstead(BuildContext context) {
    return _list([
      const SizedBox(height: Space.l),
      if (_flow.micBlocked) ...[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Space.m),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.mic_off_outlined, color: Theme.of(context).colorScheme.error),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('The microphone is blocked', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: Space.s),
                  Text(
                    '1. Tap the icon to the left of the web address.\n'
                    '2. Set Microphone to Allow, then reload the page.\n'
                    '3. Tap “Try the microphone again”.\n'
                    'If it still does not work, open the app in Chrome, or close other apps using the microphone.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: Space.l),
      ],
      Text('Type what you heard', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: Space.s),
      Text(
        _flow.micBlocked
            ? 'For now, type here, or dictate into this box with Wispr Flow.'
            : 'Type here, or dictate into this box with Wispr Flow. To use the microphone, allow it in the '
                'browser’s address bar, then tap “Try the microphone again”.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: Space.l),
      TextField(
        controller: _typed,
        minLines: 4,
        maxLines: 10,
        autofocus: true,
        style: const TextStyle(fontSize: 18, height: 1.5),
        decoration: const InputDecoration(hintText: 'Doctor said take the tablet after breakfast'),
      ),
      const SizedBox(height: Space.l),
      FilledButton.icon(
          onPressed: () => _flow.useTypedWords(_typed.text), icon: const Icon(Icons.check), label: const Text('Use these words')),
      const SizedBox(height: Space.m),
      OutlinedButton.icon(
          onPressed: _recordAgain, icon: const Icon(Icons.mic_none), label: const Text('Try the microphone again')),
    ]);
  }

  Widget _nothing(BuildContext context) => _message(context,
          icon: Icons.sticky_note_2_outlined,
          title: 'Nothing to act on was clear',
          body: 'Keep it as a note, or say it again with more detail.',
          actions: [
            FilledButton.icon(
                onPressed: () => _save(asNote: true), icon: const Icon(Icons.save_outlined), label: const Text('Save as note')),
            OutlinedButton.icon(onPressed: _recordAgain, icon: const Icon(Icons.mic), label: const Text('Record again')),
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
    final spokenDiffers = q.spoken != q.prompt;
    return _list([
      if (_flow.extraction?.emergency ?? false) const EmergencyBanner(),
      if (_flow.sampleMode) const SampleBanner(),
      if (_flow.extraction?.limitedMode ?? false) const LimitedBanner(),
      Text('Question ${_flow.questionNumber} of ${_flow.questionTotal}',
          style: const TextStyle(fontSize: 15, color: AppColors.secondary, fontFeatures: [FontFeature.tabularFigures()])),
      const SizedBox(height: Space.m),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        OrbAvatar(size: 44, phase: _flow.phase == VoicePhase.speaking ? VoicePhase.speaking : VoicePhase.idle),
        const SizedBox(width: Space.s),
        Expanded(
          child: Bubble(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(spokenDiffers ? q.spoken : q.prompt,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, height: 1.3)),
              if (spokenDiffers) ...[
                const SizedBox(height: Space.xs),
                Text(q.prompt, style: const TextStyle(fontSize: 16, color: AppColors.secondary)),
              ],
            ]),
          ),
        ),
      ]),
      const SizedBox(height: Space.l),
      const Padding(
        padding: EdgeInsets.only(left: 52, bottom: Space.xs),
        child: Text('You said', style: TextStyle(fontSize: 14, color: AppColors.secondary)),
      ),
      Padding(
        padding: const EdgeInsets.only(left: 52),
        child: Align(alignment: Alignment.centerRight, child: Bubble(fromUser: true, child: Text('“${q.sourcePhrase}”'))),
      ),
      if (item.isMedicine) const MedicineNotice(),
      if (q.choices.isNotEmpty) ...[
        const SizedBox(height: Space.l),
        const Text('Say it, or tap', style: TextStyle(fontSize: 15, color: AppColors.secondary)),
        const SizedBox(height: Space.s),
        Wrap(spacing: Space.s, runSpacing: Space.s, children: [
          for (final c in q.choices)
            ActionChip(
              label: Text(c),
              onPressed: _flow.busy ? null : () => _flow.submitAnswer(c, typed: true),
            ),
        ]),
      ],
      const SizedBox(height: Space.l),
      AppCard(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.xs, Space.l, Space.l),
        child: _orb(onIdleTap: _flow.busy ? null : _flow.listenForAnswer, size: 96),
      ),
      if (_flow.questionNote != null && !_flow.busy) ...[
        const SizedBox(height: Space.s),
        Text(_flow.questionNote!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
      ],
      if (_flow.pendingAnswer != null && !_flow.busy)
        Padding(
          padding: const EdgeInsets.only(top: Space.s),
          child: OutlinedButton.icon(
              onPressed: _flow.retryPendingAnswer, icon: const Icon(Icons.refresh), label: const Text('Try that answer again')),
        ),
      const SizedBox(height: Space.l),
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
          hintText: _flow.typingOffered ? 'Please type your answer' : 'Or type your answer',
          suffixIcon: IconButton(
            tooltip: 'Send answer',
            icon: const Icon(Icons.arrow_upward_rounded),
            style: IconButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
            onPressed: () {
              _flow.submitAnswer(_answer.text, typed: true);
              _answer.clear();
            },
          ),
        ),
      ),
      const SizedBox(height: Space.m),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: _flow.busy ? null : _flow.dontKnow, child: const Text('I don’t know'))),
        const SizedBox(width: Space.m),
        Expanded(child: OutlinedButton(onPressed: _flow.busy ? null : _flow.skipToSummary, child: const Text('Skip to summary'))),
      ]),
      const SizedBox(height: Space.l),
      TranscriptCard(
        transcript: _flow.transcript,
        originalTranscript: _flow.originalTranscript,
        onSubmitEdit: _flow.updateTranscript,
      ),
    ]);
  }

  // ---------------- teach-back ----------------

  Widget _teachBack(BuildContext context) {
    final ext = _flow.extraction;
    final item = _flow.teachItem;
    if (ext == null) return const SizedBox.shrink();
    final hi = _flow.lines.hi;
    return _list([
      Text(item == null ? 'All checked' : 'Checking together · ${_flow.teachIndex + 1} of ${ext.items.length}',
          style: const TextStyle(fontSize: 15, color: AppColors.secondary, fontFeatures: [FontFeature.tabularFigures()])),
      const SizedBox(height: Space.xs),
      Text('Did I get this right?', style: Theme.of(context).textTheme.displaySmall?.copyWith(fontSize: 30)),
      const SizedBox(height: Space.l),
      if (item != null)
        AppCard(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconBadge(icon: categoryIcon(item.category), size: 52, background: AppColors.speakingSoft, color: AppColors.speaking),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.displayText, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  if (friendlyWhenOf(item).isNotEmpty)
                    Text(friendlyWhenOf(item), style: const TextStyle(fontSize: 17, color: AppColors.secondary)),
                ]),
              ),
            ]),
            if (item.sourcePhrase != null) YouSaid(item.sourcePhrase!),
            const TrustLine(),
          ]),
        ),
      if (item != null) ...[
        const SizedBox(height: Space.l),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          OrbAvatar(size: 40, phase: _flow.phase == VoicePhase.speaking ? VoicePhase.speaking : VoicePhase.idle),
          const SizedBox(width: Space.s),
          Flexible(
            child: Bubble(child: Text(hi ? 'क्या यह सही है? हाँ या नहीं बोलिए।' : 'Is this right? Say yes or no.')),
          ),
        ]),
      ],
      const SizedBox(height: Space.l),
      _orb(onIdleTap: item == null ? null : _flow.teachListenAgain, size: 84),
      if (_flow.teachNote != null) ...[
        const SizedBox(height: Space.s),
        Text(_flow.teachNote!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
      ],
      const SizedBox(height: Space.l),
      if (item != null)
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(64), textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                onPressed: _flow.teachBusy ? null : () => _flow.teachAnswer(false),
                icon: const Icon(Icons.close_rounded),
                label: const Text('No')),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64), textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                onPressed: _flow.teachBusy ? null : () => _flow.teachAnswer(true),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Yes')),
          ),
        ]),
      const SizedBox(height: Space.s),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (item != null)
          TextButton(
            onPressed: () async {
              final changes = await showEditSheet(context,
                  displayText: item.displayText, date: item.date, time: item.time, amount: item.amount, clear: item.isClear);
              if (changes != null) await _flow.correctFields(item, changes);
            },
            child: const Text('Edit'),
          ),
        TextButton(onPressed: _flow.stopTeachBack, child: const Text('Stop checking')),
      ]),
    ]);
  }

  // ---------------- preview ----------------

  Widget _preview(BuildContext context) {
    final ext = _flow.extraction;
    if (ext == null) return const SizedBox.shrink();
    final groups = <ActionGroup, List<ActionItem>>{};
    for (final item in ext.items) {
      groups
          .putIfAbsent(groupFor(category: item.category, status: item.status, amount: item.amount, date: item.date), () => [])
          .add(item);
    }
    return _list([
      if (ext.emergency) const EmergencyBanner(),
      if (ext.sampleMode) const SampleBanner(),
      if (ext.limitedMode) const LimitedBanner(),
      Text('Here’s what I understood', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: Space.s),
      Text(ext.context, style: Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height: Space.m),
      Wrap(spacing: Space.s, runSpacing: Space.s, children: [
        StatusPill('${ext.items.length} ${ext.items.length == 1 ? 'task' : 'tasks'}'),
        if (ext.unresolvedCount > 0)
          StatusPill('${ext.unresolvedCount} to confirm', color: AppColors.amber, background: AppColors.amberSoft),
      ]),
      const SizedBox(height: Space.l),
      if (_flow.phase != VoicePhase.idle) _orb(onIdleTap: null, size: 72),
      OutlinedButton.icon(
          onPressed: _flow.startTeachBack,
          icon: const Icon(Icons.record_voice_over_outlined),
          label: const Text('Check it with me')),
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
                    displayText: item.displayText, date: item.date, time: item.time, amount: item.amount, clear: item.isClear);
                if (changes != null) await _flow.correctFields(item, changes);
              },
            ),
        ],
      if (ext.askLater.isNotEmpty) AskLaterCard(ext: ext),
      if (_flow.undoStack.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(onPressed: _flow.undo, icon: const Icon(Icons.undo), label: const Text('Undo last change')),
        ),
      const SizedBox(height: Space.m),
      TranscriptCard(transcript: _flow.transcript, originalTranscript: _flow.originalTranscript),
      const SizedBox(height: Space.xl),
      FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: const Text('Confirm and save')),
      const SizedBox(height: Space.s),
      Center(child: TextButton(onPressed: _recordAgain, child: const Text('Record again'))),
    ]);
  }
}
