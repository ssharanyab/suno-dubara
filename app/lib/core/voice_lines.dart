/// Short spoken lines in the user's language (under 15 words, calm, never blaming).
/// Hindi is written in Devanagari so both Gemini and browser voices pronounce it well.
library;

import 'package:intl/intl.dart';

class VoiceLines {
  const VoiceLines(this.language);

  final String language;
  bool get hi => language == 'hi';

  String count(int n, String one, String many, {String? hiOne, String? hiMany}) =>
      hi ? '$n ${n == 1 ? (hiOne ?? one) : (hiMany ?? many)}' : '$n ${n == 1 ? one : many}';

  // ---- preview headline ----
  String previewHeadline(int actions, int toConfirm) {
    if (hi) {
      final a = 'मैंने आपके $actions काम लिख लिए हैं';
      return toConfirm == 0
          ? '$a। सब कुछ साफ़ है।'
          : '$a। बस $toConfirm ${toConfirm == 1 ? 'बात आपसे पक्की करनी है' : 'बातें आपसे पक्की करनी हैं'}।';
    }
    final a = 'You have $actions ${actions == 1 ? 'task' : 'tasks'}';
    return toConfirm == 0 ? '$a. Everything is clear.' : '$a. $toConfirm to confirm.';
  }

  // ---- asking again ----
  String didNotCatch(String question) =>
      hi ? 'माफ़ कीजिए, मैं ठीक से सुन नहीं पाई। एक बार फिर बोलिए। $question' : 'I didn’t catch that. Please say it again. $question';

  // ---- teach-back ----
  String teachBackIntro(int n) => hi
      ? (n == 1
          ? 'मैं आपका काम पढ़ती हूँ। सुनकर हाँ या नहीं बोलिए।'
          : 'मैं $n काम एक-एक करके पढ़ती हूँ। हर काम पर हाँ या नहीं बोलिए।')
      : 'I’ll read back $n ${n == 1 ? 'task' : 'tasks'}. Say yes or no after each.';
  String teachBackItem(int i, String text) =>
      hi ? '${_hiOrdinal(i)} काम: $text। क्या यह सही है?' : '$i. $text. Is this right?';
  String teachBackWhatChange() => hi ? 'ठीक है। बताइए, इसमें क्या बदलना है?' : 'Okay. What should it say?';
  String teachBackUpdated(String text) => hi ? 'ठीक है, अब ऐसे लिख दिया है: $text' : 'Updated: $text';
  String teachBackDone() => hi ? 'बहुत अच्छा। मैं सब कुछ सेव कर रही हूँ।' : 'Thank you. Saving it now.';
  String teachBackYesNo() => hi ? 'बस हाँ या नहीं बोल दीजिए।' : 'Please say yes or no.';

  // ---- read my day ----
  String readMyDay({
    required List<String> today,
    required List<String> tomorrow,
    required int toConfirm,
    required int overdue,
  }) {
    final parts = <String>[];
    if (today.isEmpty && tomorrow.isEmpty && toConfirm == 0) {
      return hi ? 'आज और कल के लिए कोई काम नहीं है।' : 'Nothing is planned for today or tomorrow.';
    }
    if (hi) {
      parts.add(today.isEmpty ? 'आज कोई काम नहीं है।' : 'आज आपके ${_kaam(today.length)}।');
      for (final (i, t) in today.indexed) {
        parts.add(today.length == 1 ? '$t।' : '${_hiOrdinal(i + 1)}, $t।');
      }
      if (overdue > 0) parts.add('$overdue ${overdue == 1 ? 'काम की' : 'कामों की'} तारीख़ निकल चुकी है।');
      if (tomorrow.isNotEmpty) {
        parts.add('और कल ${_kaam(tomorrow.length)}।');
        for (final t in tomorrow) {
          parts.add('$t।');
        }
      }
      if (toConfirm > 0) {
        parts.add('$toConfirm ${toConfirm == 1 ? 'बात अभी पक्की करनी है' : 'बातें अभी पक्की करनी हैं'}।');
      }
      return parts.join(' ');
    }
    parts.add(today.isEmpty ? 'Nothing for today.' : 'Today you have ${today.length} ${today.length == 1 ? 'task' : 'tasks'}.');
    for (final (i, t) in today.indexed) {
      parts.add('${i + 1}. $t.');
    }
    if (overdue > 0) parts.add('$overdue ${overdue == 1 ? 'task is' : 'tasks are'} overdue.');
    if (tomorrow.isNotEmpty) {
      parts.add('Tomorrow, ${tomorrow.length} ${tomorrow.length == 1 ? 'task' : 'tasks'}.');
      for (final t in tomorrow) {
        parts.add('$t.');
      }
    }
    if (toConfirm > 0) parts.add('$toConfirm ${toConfirm == 1 ? 'thing still needs' : 'things still need'} confirming.');
    return parts.join(' ');
  }

  // ---- ask your memory ----
  String askNotFound() => hi ? 'यह आपकी सेव की हुई बातों में नहीं मिला।' : 'I couldn’t find that in your saved conversations.';

  // ---- voice reminders ----
  String reminderConfirm(DateTime at) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final diff = day.difference(today).inDays;
    if (hi) {
      final dayWord = diff == 0 ? 'आज' : diff == 1 ? 'कल' : '${at.day} ${_hiMonth(at.month)}';
      final h = at.hour, m = at.minute;
      final part = h < 12 ? 'सुबह' : h < 16 ? 'दोपहर' : h < 20 ? 'शाम' : 'रात';
      final h12 = h % 12 == 0 ? 12 : h % 12;
      final time = m == 0 ? '$h12 बजे' : '$h12 बजकर $m मिनट';
      return '$dayWord $part $time याद दिलाऊँगी। ठीक है?';
    }
    final dayWord = diff == 0 ? 'Today' : diff == 1 ? 'Tomorrow' : DateFormat('EEEE d MMMM').format(at);
    return '$dayWord at ${DateFormat('h:mm a').format(at)}. Shall I remind you then?';
  }

  String reminderNotUnderstood() =>
      hi ? 'समय ठीक से समझ नहीं आया। ऐसे बोलिए, जैसे: कल शाम छह बजे।' : 'I didn’t get the time. Try: tomorrow at 6 pm.';

  static String _kaam(int n) => n == 1 ? 'एक काम है' : '$n काम हैं';

  /// "पहला", "दूसरा"…: a voice reads these naturally, while "1." can come out as "one dot".
  static String _hiOrdinal(int i) => const ['पहला', 'दूसरा', 'तीसरा', 'चौथा', 'पाँचवाँ', 'छठा', 'सातवाँ', 'आठवाँ', 'नौवाँ', 'दसवाँ']
      .elementAtOrNull(i - 1) ?? '$i नंबर का';

  static String _hiMonth(int m) => const [
        'जनवरी', 'फ़रवरी', 'मार्च', 'अप्रैल', 'मई', 'जून',
        'जुलाई', 'अगस्त', 'सितंबर', 'अक्टूबर', 'नवंबर', 'दिसंबर'
      ][m - 1];
}

/// Yes / no / unclear from a short spoken reply in Hindi, Hinglish or English.
enum YesNo { yes, no, unclear }

YesNo classifyYesNo(String text) {
  final t = text.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{M}\s]', unicode: true), ' ');
  final words = t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toSet();
  const no = {'no', 'nope', 'not', 'wrong', 'nahi', 'nahin', 'nai', 'na', 'galat', 'नहीं', 'ना', 'गलत', 'ग़लत'};
  const yes = {
    'yes', 'yeah', 'yep', 'right', 'correct', 'ok', 'okay', 'haan', 'han', 'ha', 'haa', 'hanji', 'ji',
    'sahi', 'theek', 'thik', 'bilkul', 'हाँ', 'हां', 'जी', 'सही', 'ठीक', 'बिल्कुल'
  };
  // "sahi nahi" / "not right" is a no: check no first.
  if (words.any(no.contains)) return YesNo.no;
  if (words.any(yes.contains)) return YesNo.yes;
  return YesNo.unclear;
}
