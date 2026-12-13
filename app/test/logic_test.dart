import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suno_dobara/core/theme.dart';
import 'package:suno_dobara/features/voice/voice_flow.dart';
import 'package:suno_dobara/models/extraction.dart';
import 'package:suno_dobara/services/reminders.dart';
import 'package:suno_dobara/services/voice_recorder.dart';

const _step = Duration(milliseconds: 100);

RecordingEnd? _feed(VadTracker t, double db, Duration length) {
  RecordingEnd? end;
  for (var i = 0; i < length.inMilliseconds ~/ 100; i++) {
    end = t.add(db, _step);
    if (end != null) return end;
  }
  return end;
}

void main() {
  useWebFonts = false;
  group('voice activity rules', () {
    test('8 seconds of silence discards the recording', () {
      final t = VadTracker(VadRules.conversation);
      expect(_feed(t, -70, const Duration(milliseconds: 7900)), isNull);
      expect(t.add(-70, _step), RecordingEnd.noSpeech);
    });

    test('after speech: countdown from 2 s of quiet, finish at 5 s', () {
      final t = VadTracker(VadRules.conversation);
      _feed(t, -70, const Duration(seconds: 1)); // room noise
      _feed(t, -20, const Duration(seconds: 3)); // speech
      expect(t.heardSpeech, isTrue);
      expect(_feed(t, -70, const Duration(milliseconds: 1900)), isNull);
      expect(t.countdown, isNull);
      _feed(t, -70, const Duration(milliseconds: 200));
      expect(t.countdown, 3);
      expect(_feed(t, -70, const Duration(milliseconds: 2800)), isNull);
      expect(t.add(-70, _step), RecordingEnd.finished);
    });

    test('speaking again cancels the countdown', () {
      final t = VadTracker(VadRules.conversation);
      _feed(t, -70, const Duration(seconds: 1));
      _feed(t, -20, const Duration(seconds: 1));
      _feed(t, -70, const Duration(seconds: 3));
      expect(t.countdown, isNotNull);
      t.add(-20, _step);
      expect(t.countdown, isNull);
    });

    test('a noisy room still finishes when the speaker stops', () {
      final t = VadTracker(VadRules.conversation);
      _feed(t, -55, const Duration(seconds: 1)); // quiet start
      _feed(t, -18, const Duration(seconds: 4)); // the person talking close to the phone
      // Venue chatter: well above the early floor, well below the speaker's voice.
      RecordingEnd? end;
      for (var i = 0; i < 60 && end == null; i++) {
        end = t.add(i.isEven ? -36 : -40, _step);
      }
      expect(end, RecordingEnd.finished);
    });

    test('answers finish after 3 s of quiet and keep short answers', () {
      final t = VadTracker(VadRules.answer);
      _feed(t, -70, const Duration(milliseconds: 500));
      _feed(t, -20, const Duration(milliseconds: 400)); // a short "haan"
      expect(_feed(t, -70, const Duration(milliseconds: 2900)), isNull);
      expect(t.add(-70, _step), RecordingEnd.finished);
    });

    test('recording stops at two minutes', () {
      final t = VadTracker(VadRules.conversation);
      _feed(t, -70, const Duration(milliseconds: 500));
      expect(_feed(t, -20, const Duration(seconds: 120)), RecordingEnd.finished);
      expect(t.elapsed, const Duration(minutes: 2));
    });

    test('steady background noise is not mistaken for speech', () {
      final t = VadTracker(VadRules.conversation);
      expect(_feed(t, -38, const Duration(seconds: 8)), RecordingEnd.noSpeech);
    });
  });

  test('loudness from PCM samples', () {
    expect(pcm16Dbfs(Uint8List(320)), -160);
    final loud = ByteData(320);
    for (var i = 0; i < 160; i++) {
      loud.setInt16(i * 2, i.isEven ? 16384 : -16384, Endian.little);
    }
    expect(pcm16Dbfs(loud.buffer.asUint8List()), closeTo(-6.02, 0.1));
  });

  test('WAV header wraps 16 kHz mono PCM', () {
    final wav = wavFromPcm16(Uint8List(3200));
    final b = ByteData.sublistView(wav);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    expect(b.getUint32(24, Endian.little), 16000);
    expect(b.getUint16(22, Endian.little), 1);
    expect(b.getUint32(40, Endian.little), 3200);
    expect(wav.length, 3244);
  });

  group('reminders', () {
    const evening = TimeOfDay(hour: 19, minute: 0);
    const morning = TimeOfDay(hour: 9, minute: 0);

    test('previous day 7 PM and same day 9 AM', () {
      final r = defaultReminders(
          date: '2026-12-07', dayBefore: evening, sameDay: morning, now: DateTime(2026, 11, 29, 19));
      expect(r, [DateTime(2026, 12, 6, 19), DateTime(2026, 12, 7, 9)]);
    });

    test('only future times are scheduled', () {
      final r = defaultReminders(
          date: '2026-11-30', dayBefore: evening, sameDay: morning, now: DateTime(2026, 11, 29, 20));
      expect(r, [DateTime(2026, 11, 30, 9)]);
      expect(
          defaultReminders(date: null, dayBefore: evening, sameDay: morning, now: DateTime(2026)), isEmpty);
    });

    test('medicine reminders need source check and confirmed time', () {
      expect(reminderBlockReason(clear: false, medicine: false, checked: false, timeConfirmed: false),
          contains('Remind me to ask'));
      expect(reminderBlockReason(clear: true, medicine: true, checked: false, timeConfirmed: true),
          contains('checked'));
      expect(reminderBlockReason(clear: true, medicine: true, checked: true, timeConfirmed: false),
          contains('Confirm'));
      expect(reminderBlockReason(clear: true, medicine: true, checked: true, timeConfirmed: true), isNull);
      expect(reminderBlockReason(clear: true, medicine: false, checked: false, timeConfirmed: false), isNull);
    });

    test('next morning is tomorrow after 9 AM', () {
      expect(nextMorning(now: DateTime(2026, 11, 29, 19)), DateTime(2026, 11, 30, 9));
      expect(nextMorning(now: DateTime(2026, 11, 29, 7)), DateTime(2026, 11, 29, 9));
    });
  });

  test('preview groups', () {
    ActionGroup g(String c, ItemStatus s, {String? amount, String? date}) =>
        groupFor(category: c, status: s, amount: amount, date: date);
    expect(g('medicine', ItemStatus.unclear), ActionGroup.toConfirm);
    expect(g('medication', ItemStatus.clear, amount: '1 tablet'), ActionGroup.toDo);
    expect(amountLabel('medication'), 'Dose');
    expect(g('deadline', ItemStatus.clear, date: '2026-12-07'), ActionGroup.toDo);
    expect(g('money', ItemStatus.clear), ActionGroup.payments);
    expect(g('other', ItemStatus.clear, amount: '500'), ActionGroup.payments);
    expect(g('documents to bring', ItemStatus.clear), ActionGroup.toBring);
    expect(g('note', ItemStatus.clear), ActionGroup.notes);
  });

  test('typed language detection', () {
    expect(guessLanguage('Doctor bola subah tablet khane ke baad leni hai'), 'hi');
    expect(guessLanguage('डॉक्टर ने कहा'), 'hi');
    expect(guessLanguage('Blood test next Monday at the clinic'), 'en');
  });

  test('basic mode from the server is kept and saved with the extraction', () {
    final e = Extraction.fromJson({'context': 'c', 'emergency': false, 'items': [], 'limited_mode': true});
    expect(e.limitedMode, isTrue);
    expect(Extraction.fromJson(e.toJson()).limitedMode, isTrue);
    expect(Extraction.fromJson({'context': 'c', 'emergency': false, 'items': []}).limitedMode, isFalse);
  });

  test('ask-later gaps are read and kept with the saved extraction', () {
    final e = Extraction.fromJson({
      'context': 'c', 'emergency': false, 'items': [],
      'ask_later': [{'item_id': 'm', 'prompt': 'What is the name of this medicine?', 'source_phrase': 'goli leni hai'}],
    });
    expect(e.askLater.single.prompt, 'What is the name of this medicine?');
    expect(Extraction.fromJson(e.toJson()).askLater.single.sourcePhrase, 'goli leni hai');
  });

  test('checks are kept and a medical test is not a medicine', () {
    ActionItem item(String category, [List<String> checks = const []]) => ActionItem.fromJson({
          'id': 'x', 'category': category, 'status': 'clear', 'display_text': 'd', 'checks': checks});
    expect(item('Medical Test').isMedicine, isFalse);
    expect(item('medication').isMedicine, isTrue);
    expect(item('health', ['Recognised as a medicine from your words, not from the AI’s label']).isMedicine, isTrue);
    expect(ActionItem.fromJson(item('x', ['a', 'b']).toJson()).checks, ['a', 'b']);
  });
}
