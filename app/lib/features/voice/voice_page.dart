import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:record/record.dart';

import '../../core/providers.dart';
import '../../models/action_item.dart';
import '../../services/api_client.dart';
import '../summary/summary_page.dart';

const _sampleTranscript =
    'Doctor bola subah tablet khane ke baad leni hai, dusri raat ko. Blood test next Monday.';

enum _FlowStage { recording, working, question, preview, permission, retry }

class VoicePage extends ConsumerStatefulWidget {
  const VoicePage({super.key, this.sampleDemo = false});

  final bool sampleDemo;

  @override
  ConsumerState<VoicePage> createState() => _VoicePageState();
}

class _VoicePageState extends ConsumerState<VoicePage>
    with WidgetsBindingObserver {
  final _recorder = AudioRecorder();
  final _tts = FlutterTts();
  final _player = AudioPlayer();
  final _api = ApiClient();
  final _answerController = TextEditingController();
  final _transcriptController = TextEditingController();
  final List<int> _pcm = [];

  StreamSubscription<Uint8List>? _audioSubscription;
  StreamSubscription<Amplitude>? _amplitudeSubscription;
  Timer? _timer;
  _FlowStage _stage = _FlowStage.recording;
  String _transcript = '';
  String _language = 'en';
  String? _error;
  Uint8List? _audioForRetry;
  Map<String, dynamic> _extraction = {};
  Map<String, dynamic>? _undo;
  List<Map<String, dynamic>> _questions = [];
  int _questionIndex = 0;
  int _elapsedSeconds = 0;
  int _lastVoiceSecond = 0;
  double _amplitude = -60;
  String? _correctionItemId;
  bool _sampleMode = false;
  bool _heardSpeech = false;
  bool _paused = false;
  bool _isAnswerRecording = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.sampleDemo) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadSample());
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startRecording());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_stage != _FlowStage.recording || _paused) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _pauseRecording();
    } else if (state == AppLifecycleState.resumed) {
      _resumeRecording();
    }
  }

  Future<void> _startRecording({
    bool answer = false,
    String? correctionItemId,
  }) async {
    _timer?.cancel();
    _pcm.clear();
    _elapsedSeconds = 0;
    _lastVoiceSecond = 0;
    _amplitude = -60;
    _heardSpeech = false;
    _isAnswerRecording = answer;
    _correctionItemId = correctionItemId;
    _answerController.clear();
    setState(() {
      _error = null;
      _paused = false;
      _stage = _FlowStage.recording;
    });
    try {
      if (!await _recorder.hasPermission()) {
        _isAnswerRecording = false;
        setState(() {
          _stage = answer ? _FlowStage.question : _FlowStage.permission;
          _error =
              'Microphone access was not allowed. You can type or use Wispr Flow dictation.';
        });
        return;
      }
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      _audioSubscription = stream.listen(
        (bytes) => _pcm.addAll(bytes),
        onError: (Object error) {
          if (mounted) {
            setState(() =>
                _error = 'Microphone recording failed. Please try again.');
          }
        },
      );
      _amplitudeSubscription = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 250))
          .listen((amplitude) {
        _amplitude = amplitude.current;
        if (amplitude.current > -42) {
          _heardSpeech = true;
          _lastVoiceSecond = _elapsedSeconds;
        }
      });
      _timer =
          Timer.periodic(const Duration(seconds: 1), (_) => _recordingTick());
    } catch (_) {
      if (!mounted) return;
      if (answer) _isAnswerRecording = false;
      setState(() {
        _stage = answer ? _FlowStage.question : _FlowStage.permission;
        _error =
            'Could not start the microphone. Check browser permission or type your words instead.';
      });
    }
  }

  void _recordingTick() {
    if (!mounted || _paused || _stage != _FlowStage.recording) return;
    _elapsedSeconds++;
    final quietSeconds = _elapsedSeconds - _lastVoiceSecond;
    if (!_heardSpeech && _elapsedSeconds >= 8) {
      unawaited(_stopRecording(discard: true, noSpeech: true));
      return;
    }
    if (_heardSpeech && quietSeconds >= (_isAnswerRecording ? 3 : 5)) {
      unawaited(_stopRecording());
      return;
    }
    if (_elapsedSeconds >= 120) {
      unawaited(_stopRecording());
      return;
    }
    setState(() {});
  }

  Future<void> _pauseRecording() async {
    if (_stage != _FlowStage.recording || _paused) return;
    await _recorder.pause();
    _timer?.cancel();
    setState(() => _paused = true);
  }

  Future<void> _resumeRecording() async {
    if (_stage != _FlowStage.recording || !_paused) return;
    await _recorder.resume();
    setState(() => _paused = false);
    _timer =
        Timer.periodic(const Duration(seconds: 1), (_) => _recordingTick());
  }

  Future<void> _stopRecording(
      {bool discard = false, bool noSpeech = false}) async {
    if (_stage != _FlowStage.recording) return;
    _timer?.cancel();
    try {
      await _recorder.stop();
    } catch (_) {
      if (mounted) {
        final wasAnswer = _isAnswerRecording;
        _isAnswerRecording = false;
        setState(() {
          _stage = wasAnswer ? _FlowStage.question : _FlowStage.retry;
          _error = wasAnswer
              ? 'Could not finish the recording. You can type your answer.'
              : 'Could not finish the recording. Try again.';
        });
      }
      return;
    }
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;
    await _audioSubscription?.cancel();
    _audioSubscription = null;
    if (!mounted) return;
    if (discard || _pcm.isEmpty || !_heardSpeech) {
      final wasAnswer = _isAnswerRecording;
      _pcm.clear();
      _isAnswerRecording = false;
      setState(() {
        _stage = wasAnswer ? _FlowStage.question : _FlowStage.retry;
        _error = noSpeech
            ? (wasAnswer
                ? 'No speech heard. You can type your answer.'
                : 'No speech heard. Try again when you’re ready.')
            : 'No speech was captured. Try again.';
      });
      return;
    }
    _audioForRetry = _wavFile(Uint8List.fromList(_pcm));
    await _processAudio(_audioForRetry!);
  }

  Uint8List _wavFile(Uint8List pcm) {
    final header = ByteData(44);
    void writeTag(int offset, String value) {
      for (var index = 0; index < value.length; index++) {
        header.setUint8(offset + index, value.codeUnitAt(index));
      }
    }

    writeTag(0, 'RIFF');
    header.setUint32(4, pcm.length + 36, Endian.little);
    writeTag(8, 'WAVE');
    writeTag(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, 1, Endian.little);
    header.setUint32(24, 16000, Endian.little);
    header.setUint32(28, 32000, Endian.little);
    header.setUint16(32, 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    writeTag(36, 'data');
    header.setUint32(40, pcm.length, Endian.little);
    return Uint8List.fromList([...header.buffer.asUint8List(), ...pcm]);
  }

  Future<void> _processAudio(Uint8List audio) async {
    setState(() {
      _stage = _FlowStage.working;
      _error = null;
    });
    try {
      final result = await _api.transcribe(audio);
      if (result['sample_mode'] == true) {
        if (_correctionItemId != null) {
          setState(() {
            _stage = _FlowStage.preview;
            _error =
                'Demo mode cannot transcribe corrections. Edit the card directly.';
          });
          return;
        }
        if (_isAnswerRecording) {
          setState(() {
            _stage = _FlowStage.question;
            _error =
                'Demo mode cannot transcribe this answer. Type it or skip this question.';
          });
          return;
        }
        _sampleMode = true;
      }
      final spoken = (result['transcript'] as String? ?? '').trim();
      if (spoken.isEmpty) {
        setState(() {
          _stage = _FlowStage.retry;
          _error = 'The transcript was empty. Try a short recording again.';
        });
        return;
      }
      final detectedLanguage = result['language'] as String? ?? 'en';
      if (_isAnswerRecording || _correctionItemId != null) {
        if (_correctionItemId != null) {
          await _applyCorrection(_correctionItemId!, 'display_text', spoken);
          _correctionItemId = null;
          _isAnswerRecording = false;
          setState(() => _stage = _FlowStage.preview);
        } else {
          await _answerCurrentQuestion(spoken);
        }
        return;
      }
      _transcript = spoken;
      _transcriptController.text = spoken;
      _language = detectedLanguage;
      await _analyzeTranscript();
    } on ApiException catch (error) {
      setState(() {
        _stage = _FlowStage.retry;
        _error = '${error.message} Your recording is saved here for a retry.';
      });
    } catch (_) {
      setState(() {
        _stage = _FlowStage.retry;
        _error =
            'Something went wrong. Your recording is saved here for a retry.';
      });
    }
  }

  Future<void> _analyzeTranscript() async {
    setState(() {
      _stage = _FlowStage.working;
      _error = null;
    });
    try {
      _extraction = await _api.extract(_transcript);
      _sampleMode = _sampleMode || _extraction['sample_mode'] == true;
      _questions = ((_extraction['questions'] as List<dynamic>?) ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .take(5)
          .toList();
      _questionIndex = 0;
      if (_questions.isEmpty) {
        setState(() => _stage = _FlowStage.preview);
      } else {
        setState(() => _stage = _FlowStage.question);
        unawaited(_askQuestionAndListen());
      }
    } on ApiException catch (error) {
      setState(() {
        _stage = _FlowStage.retry;
        _error = '${error.message} Your transcript is kept for another try.';
      });
    } catch (_) {
      setState(() {
        _stage = _FlowStage.retry;
        _error =
            'Could not understand the transcript. Your words are kept for another try.';
      });
    }
  }

  Future<void> _loadSample() async {
    _sampleMode = true;
    _transcript = _sampleTranscript;
    _transcriptController.text = _transcript;
    _language = 'hi';
    await _analyzeTranscript();
  }

  Future<void> _askQuestionAndListen() async {
    if (_questionIndex >= _questions.length || !mounted) {
      setState(() => _stage = _FlowStage.preview);
      return;
    }
    final question = _questions[_questionIndex];
    await _speak(question['prompt'] as String? ?? '');
    if (!mounted || _stage != _FlowStage.question) return;
    if (!_sampleMode) await _startRecording(answer: true);
  }

  Future<void> _answerCurrentQuestion(String answer) async {
    if (_questionIndex >= _questions.length) return;
    if (_stage == _FlowStage.recording) {
      await _stopRecording(discard: true);
    }
    _isAnswerRecording = false;
    final question = _questions[_questionIndex];
    final itemId = question['item_id'] as String;
    try {
      _transcript = '$_transcript\nAnswer about $itemId: $answer';
      final result = await _api.answer(_transcript, itemId, answer);
      if (result['sample_mode'] != true) _extraction = result;
      await _advanceQuestion();
    } on ApiException catch (error) {
      setState(() {
        _stage = _FlowStage.question;
        _error = '${error.message} Your answer is kept so you can retry it.';
      });
    } catch (_) {
      setState(() {
        _stage = _FlowStage.question;
        _error = 'Could not save that answer. Please try again.';
      });
    }
  }

  Future<void> _advanceQuestion() async {
    _isAnswerRecording = false;
    _answerController.clear();
    _error = null;
    _questionIndex++;
    if (_questionIndex >= _questions.length) {
      setState(() => _stage = _FlowStage.preview);
      return;
    }
    setState(() => _stage = _FlowStage.question);
    await _askQuestionAndListen();
  }

  void _skipToSummary() {
    _questionIndex = _questions.length;
    setState(() => _stage = _FlowStage.preview);
  }

  Future<void> _speak(String text) async {
    if (text.trim().isEmpty) return;
    if (!ref.read(voiceRepliesProvider)) return;
    try {
      await _tts.awaitSpeakCompletion(true);
      final available = await _tts.getLanguages;
      final languageCode = _language == 'hi' ? 'hi-IN' : 'en-US';
      final hasVoice = available is List &&
          available.any((value) =>
              value.toString().toLowerCase() == languageCode.toLowerCase());
      if (hasVoice) {
        await _tts.setLanguage(languageCode);
        await _tts.speak(text);
        return;
      }
    } catch (_) {
      // Fall through to the configured server voice, if available.
    }
    try {
      final response = await _api.speech(text, _language);
      final encoded = response['audio_base64'] as String?;
      if (encoded == null) return;
      await _player
          .play(BytesSource(base64Decode(encoded), mimeType: 'audio/wav'));
      await _player.onPlayerComplete.first.timeout(
        const Duration(seconds: 30),
        onTimeout: () {},
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('No suitable voice is available right now.')),
        );
      }
    }
  }

  Future<void> _applyCorrection(
      String itemId, String field, String? value) async {
    try {
      final response = await _api.correct(_extraction, itemId, field, value);
      _undo = Map<String, dynamic>.from(response['undo'] as Map);
      _extraction = Map<String, dynamic>.from(response['extraction'] as Map);
      setState(() {});
    } on ApiException catch (error) {
      setState(() => _error = error.message);
    }
  }

  Future<void> _editItem(Map<String, dynamic> item) async {
    final controller =
        TextEditingController(text: item['display_text'] as String? ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit remembered action'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Your correction'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save correction'),
          ),
        ],
      ),
    );
    if (value == null || value.isEmpty) return;
    await _applyCorrection(item['id'] as String, 'display_text', value);
  }

  Future<void> _recordCorrection(List<Map<String, dynamic>> items) async {
    if (items.isEmpty) return;
    final itemId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Text('Which detail should we change?',
                style: Theme.of(context).textTheme.titleLarge),
            for (final item in items)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(item['display_text'] as String? ?? ''),
                onTap: () => Navigator.pop(context, item['id'] as String),
              ),
          ],
        ),
      ),
    );
    if (itemId != null && mounted) {
      await _startRecording(correctionItemId: itemId);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final items = ((_extraction['items'] as List<dynamic>?) ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      final actionItems = items.map(ActionItem.fromJson).toList();
      final title = (_extraction['context'] as String?)?.trim();
      final summary =
          title == null || title.isEmpty ? 'Conversation note' : title;
      final database = ProviderScope.containerOf(context, listen: false)
          .read(databaseProvider);
      await database.saveConversation(
        transcript: _transcript,
        summary: summary,
        language: _language,
        sampleMode: _sampleMode,
        items: actionItems,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => SummaryPage(
            title: summary,
            transcript: _transcript,
            language: _language,
            sampleMode: _sampleMode,
            items: actionItems.map((item) => item.toJson()).toList(),
          ),
        ),
      );
    } catch (_) {
      setState(() {
        _error =
            'Could not save this conversation. Your details are still on this page.';
        _stage = _FlowStage.preview;
      });
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _cancel() async {
    if (_heardSpeech || _transcript.isNotEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Discard this conversation?'),
          content: const Text('Your unsaved speech and notes will be lost.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep working')),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    _timer?.cancel();
    try {
      if (_stage == _FlowStage.recording) await _recorder.stop();
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not stop the microphone. Try closing this page again.');
      }
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    unawaited(_audioSubscription?.cancel());
    unawaited(_amplitudeSubscription?.cancel());
    unawaited(_recorder.dispose());
    unawaited(_tts.stop());
    unawaited(_player.dispose());
    _answerController.dispose();
    _transcriptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Cancel',
          onPressed: _cancel,
          icon: const Icon(Icons.close),
        ),
        title: const Text('Remember a conversation',
            style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        backgroundColor: const Color(0xFFF7F7F1),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: _buildStage(),
          ),
        ),
      ),
    );
  }

  Widget _buildStage() {
    switch (_stage) {
      case _FlowStage.recording:
        return _recordingView();
      case _FlowStage.working:
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 22),
                Text('Listening carefully…',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Text('Your words are kept here while we prepare a summary.'),
              ],
            ),
          ),
        );
      case _FlowStage.permission:
        return _typingView(
          title: 'You can type instead',
          description:
              _error ?? 'Allow microphone access, or type what you remember.',
          buttonLabel: 'Continue with these words',
        );
      case _FlowStage.retry:
        return _retryView();
      case _FlowStage.question:
        return _questionView();
      case _FlowStage.preview:
        return _previewView();
    }
  }

  Widget _recordingView() {
    final quietSeconds = _elapsedSeconds - _lastVoiceSecond;
    final countdown = _heardSpeech && quietSeconds >= 2 && !_isAnswerRecording
        ? (5 - quietSeconds).clamp(0, 3)
        : null;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          _isAnswerRecording
              ? 'Speak your answer'
              : 'Tell us what you remember',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Text(
          _paused
              ? 'Recording paused'
              : 'Speak naturally. We’ll stop after a little silence.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        _Waveform(amplitude: _amplitude, paused: _paused),
        const SizedBox(height: 18),
        Text(
          '${_elapsedSeconds ~/ 60}:${(_elapsedSeconds % 60).toString().padLeft(2, '0')}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (countdown != null)
          Text(
            'Finishing in $countdown…',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF006D68)),
          ),
        if (_isAnswerRecording)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: TextButton(
              onPressed: () async {
                await _stopRecording(discard: true);
                setState(() => _stage = _FlowStage.question);
              },
              child: const Text('Type my answer instead'),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red)),
          ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _paused ? _resumeRecording : _pauseRecording,
              icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
              label: Text(_paused ? 'Resume' : 'Pause'),
            ),
            const SizedBox(width: 14),
            FilledButton.icon(
              onPressed: _stopRecording,
              icon: const Icon(Icons.check),
              label: const Text('Done'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _TranscriptEditor(
          controller: _transcriptController,
          onUpdate: _updateTranscript,
          showUpdate: _transcript.isNotEmpty,
        ),
      ],
    );
  }

  Widget _retryView() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.hearing_disabled_outlined,
              size: 56, color: Color(0xFF006D68)),
          const SizedBox(height: 18),
          Text('Let’s try that again',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 10),
          Text(_error ??
              'We couldn’t hear speech clearly. No worries—try again or type your words.'),
          const SizedBox(height: 22),
          if (_audioForRetry != null)
            FilledButton.icon(
              onPressed: () => _processAudio(_audioForRetry!),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry this recording'),
            ),
          if (_transcript.isNotEmpty)
            OutlinedButton(
              onPressed: _analyzeTranscript,
              child: const Text('Retry with the saved transcript'),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _startRecording(),
            icon: const Icon(Icons.mic),
            label: const Text('Record again'),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => setState(() => _stage = _FlowStage.permission),
            child: const Text('Type or use Wispr Flow dictation'),
          ),
        ],
      ),
    );
  }

  Widget _typingView({
    required String title,
    required String description,
    required String buttonLabel,
  }) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(description),
        const SizedBox(height: 18),
        TextField(
          controller: _transcriptController,
          autofocus: true,
          minLines: 5,
          maxLines: 8,
          decoration: const InputDecoration(
            labelText: 'What do you remember?',
            hintText: 'Type or dictate with Wispr Flow…',
            border: OutlineInputBorder(),
            filled: true,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => _updateTranscript(_transcriptController.text),
          child: Text(buttonLabel),
        ),
      ],
    );
  }

  Future<void> _updateTranscript(String value) async {
    if (_stage == _FlowStage.question && _questionIndex < _questions.length) {
      await _answerCurrentQuestion(
          value.trim().isEmpty ? "I don't know" : value.trim());
      return;
    }
    _transcript = value.trim();
    _transcriptController.text = _transcript;
    if (_transcript.isEmpty) {
      setState(() {
        _stage = _FlowStage.retry;
        _error = 'Add a few words before continuing.';
      });
      return;
    }
    await _analyzeTranscript();
  }

  Widget _questionView() {
    final question =
        _questionIndex < _questions.length ? _questions[_questionIndex] : null;
    if (question == null) return _previewView();
    final choices =
        (question['choices'] as List<dynamic>? ?? []).cast<String>();
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        if (_sampleMode)
          const Align(
            alignment: Alignment.centerLeft,
            child: Chip(
              avatar: Icon(Icons.science_outlined, size: 18),
              label: Text('Sample mode — example only'),
              backgroundColor: Color(0xFFFFE9CF),
            ),
          ),
        Text('A quick question',
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('You said',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('“${question['source_phrase'] ?? ''}”',
                    style: const TextStyle(fontSize: 17)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(question['prompt'] as String? ?? '',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 14),
        for (final choice in choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: OutlinedButton(
              onPressed: () => _answerCurrentQuestion(choice),
              child: Text(choice),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child:
                Text(_error!, style: const TextStyle(color: Color(0xFF9B2C2C))),
          ),
        if (!_isAnswerRecording)
          FilledButton.icon(
            onPressed: () => _askQuestionAndListen(),
            icon: const Icon(Icons.mic),
            label: const Text('Speak your answer'),
          )
        else
          OutlinedButton.icon(
            onPressed: _stopRecording,
            icon: const Icon(Icons.check),
            label: const Text('Done speaking'),
          ),
        const SizedBox(height: 10),
        TextField(
          controller: _answerController,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => _answerCurrentQuestion(value),
          decoration: InputDecoration(
            labelText: 'Type an answer',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: 'Send answer',
              onPressed: () => _answerCurrentQuestion(_answerController.text),
              icon: const Icon(Icons.send),
            ),
          ),
        ),
        TextButton(
          onPressed: () => _answerCurrentQuestion("I don't know"),
          child: const Text("I don't know"),
        ),
        TextButton(
          onPressed: _skipToSummary,
          child: const Text('Skip to Summary'),
        ),
        _TranscriptEditor(
          controller: _transcriptController,
          onUpdate: _updateTranscript,
          showUpdate: _transcript.isNotEmpty,
        ),
      ],
    );
  }

  Widget _previewView() {
    final items = ((_extraction['items'] as List<dynamic>?) ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    const categories = ['To Confirm', 'To Do', 'To Bring', 'Payments', 'Notes'];
    String groupFor(Map<String, dynamic> item) {
      final category = item['category'] as String? ?? 'note';
      if (item['status'] != 'clear') return 'To Confirm';
      if (category == 'money') return 'Payments';
      if (category == 'deadline' || category == 'task') return 'To Do';
      if (category == 'bring') return 'To Bring';
      return 'Notes';
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (_sampleMode)
          const Chip(
            avatar: Icon(Icons.science_outlined, size: 18),
            label: Text('Sample mode — not your recording'),
            backgroundColor: Color(0xFFFFE9CF),
          ),
        Text('Here’s what we heard',
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(_extraction['context'] as String? ?? 'Conversation summary'),
        if (_extraction['emergency'] == true)
          const Card(
            color: Color(0xFFFFE3E3),
            child: ListTile(
              leading: Icon(Icons.warning_amber, color: Color(0xFF9B2C2C)),
              title: Text('If this is an emergency in India, call 112.'),
            ),
          ),
        const SizedBox(height: 10),
        for (final category in categories)
          if (items.any((item) => groupFor(item) == category)) ...[
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 8),
              child:
                  Text(category, style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final item
                in items.where((item) => groupFor(item) == category))
              _itemCard(item),
          ],
        if (items.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                  'Nothing actionable was clear. You can save this as a note or record again.'),
            ),
          ),
        const SizedBox(height: 14),
        _TranscriptEditor(
          controller: _transcriptController,
          onUpdate: _updateTranscript,
          showUpdate: _transcript.isNotEmpty,
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child:
                Text(_error!, style: const TextStyle(color: Color(0xFF9B2C2C))),
          ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _isSaving ? null : _save,
          icon: _isSaving
              ? const SizedBox.square(
                  dimension: 18, child: CircularProgressIndicator())
              : const Icon(Icons.check_circle_outline),
          label: const Text('Confirm & Save'),
        ),
        OutlinedButton.icon(
          onPressed: () => _recordCorrection(items),
          icon: const Icon(Icons.mic),
          label: const Text('Record a correction'),
        ),
        if (_undo != null)
          TextButton.icon(
            onPressed: () => setState(() {
              _extraction = _undo!;
              _undo = null;
            }),
            icon: const Icon(Icons.undo),
            label: const Text('Undo last correction'),
          ),
        const SizedBox(height: 6),
        const Text(
          'Remembered, not verified. Medicines need confirmation from a healthcare professional.',
          style: TextStyle(fontSize: 13, color: Color(0xFF40545D)),
        ),
      ],
    );
  }

  Widget _itemCard(Map<String, dynamic> item) {
    final status = item['status'] as String? ?? 'unclear';
    final risk = item['risk'] as String?;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item['display_text'] as String? ?? '',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                Chip(
                  label: Text(status == 'clear'
                      ? 'Remembered'
                      : status[0].toUpperCase() + status.substring(1)),
                  backgroundColor: status == 'clear'
                      ? const Color(0xFFDCEDE8)
                      : const Color(0xFFFFE9CF),
                ),
              ],
            ),
            if (item['date'] != null) Text('Date: ${item['date']}'),
            if (item['time'] != null) Text('Time: ${item['time']}'),
            if (item['amount'] != null) Text('Amount: ${item['amount']}'),
            if (item['source_phrase'] != null) ...[
              const SizedBox(height: 8),
              Text('You said: “${item['source_phrase']}”'),
            ],
            if (risk != null) ...[
              const SizedBox(height: 8),
              Text(risk, style: const TextStyle(color: Color(0xFF7C4300))),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () => _speak(item['spoken_text'] as String? ??
                      item['display_text'] as String),
                  icon: const Icon(Icons.volume_up_outlined),
                  label: const Text('Listen'),
                ),
                TextButton.icon(
                  onPressed: () => _editItem(item),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TranscriptEditor extends StatelessWidget {
  const _TranscriptEditor({
    required this.controller,
    required this.onUpdate,
    required this.showUpdate,
  });

  final TextEditingController controller;
  final ValueChanged<String> onUpdate;
  final bool showUpdate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.notes),
        title: const Text('Transcript',
            style: TextStyle(fontWeight: FontWeight.w700)),
        subtitle: const Text('Original words are kept. Edit if needed.'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          TextField(
            controller: controller,
            minLines: 3,
            maxLines: 7,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Your words',
            ),
          ),
          if (showUpdate)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => onUpdate(controller.text),
                child: const Text('Update understanding'),
              ),
            ),
        ],
      ),
    );
  }
}

class _Waveform extends StatelessWidget {
  const _Waveform({required this.amplitude, required this.paused});

  final double amplitude;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    final strength = paused ? 0.1 : ((amplitude + 60) / 60).clamp(0.08, 1.0);
    return SizedBox(
      height: 92,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(29, (index) {
          final base = 12 + ((index * 19) % 39);
          final height = (base * strength).clamp(8.0, 72.0);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 5,
            height: height,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF007A72)
                  .withValues(alpha: paused ? 0.35 : 0.55 + strength * 0.45),
              borderRadius: BorderRadius.circular(9),
            ),
          );
        }),
      ),
    );
  }
}
