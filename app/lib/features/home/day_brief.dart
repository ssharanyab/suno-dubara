import '../../core/format.dart';
import '../../core/voice_lines.dart';
import '../../data/app_database.dart';
import '../../models/extraction.dart';

/// Today's and tomorrow's open actions, split the way Home and "Read my day" show them.
class DayBrief {
  DayBrief(List<ActionWithConversation> open, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final todayKey = isoDate(n);
    final tomorrowKey = isoDate(DateTime(n.year, n.month, n.day + 1));
    for (final a in open) {
      final action = a.action;
      if (parseStatus(action.status) != ItemStatus.clear) {
        toConfirm.add(a);
        continue;
      }
      final d = action.actionDate;
      if (d == null) {
        later.add(a);
      } else if (d.compareTo(todayKey) < 0) {
        overdue.add(a);
      } else if (d == todayKey) {
        today.add(a);
      } else if (d == tomorrowKey) {
        tomorrow.add(a);
      } else {
        later.add(a);
      }
    }
  }

  final List<ActionWithConversation> overdue = [];
  final List<ActionWithConversation> today = [];
  final List<ActionWithConversation> tomorrow = [];
  final List<ActionWithConversation> later = [];
  final List<ActionWithConversation> toConfirm = [];

  /// Overdue first, then today: what to do now.
  List<ActionWithConversation> get now => [...overdue, ...today];

  static String _line(SavedAction a) {
    final t = a.actionTime;
    return t == null ? a.spokenText : '${a.spokenText}, $t';
  }

  /// One short spoken briefing in the user's language.
  String spoken(String language) => VoiceLines(language).readMyDay(
        today: [for (final a in now) _line(a.action)],
        tomorrow: [for (final a in tomorrow) _line(a.action)],
        toConfirm: toConfirm.length,
        overdue: overdue.length,
      );
}
