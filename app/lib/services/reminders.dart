import 'package:flutter/material.dart';

import '../core/format.dart';

/// Default in-app reminders for an approved, clear action with a date:
/// the previous day at [dayBefore] and the same day at [sameDay]. Only future times.
List<DateTime> defaultReminders({
  required String? date,
  required TimeOfDay dayBefore,
  required TimeOfDay sameDay,
  DateTime? now,
}) {
  final d = parseIsoDate(date);
  if (d == null) return const [];
  final n = now ?? DateTime.now();
  final previous = DateTime(d.year, d.month, d.day - 1, dayBefore.hour, dayBefore.minute);
  final same = DateTime(d.year, d.month, d.day, sameDay.hour, sameDay.minute);
  return [previous, same].where((t) => t.isAfter(n)).toList();
}

/// Whether reminders may be scheduled for this action.
/// Medicine reminders need "checked with source" and a confirmed time.
String? reminderBlockReason({
  required bool clear,
  required bool medicine,
  required bool checked,
  required bool timeConfirmed,
}) {
  if (!clear) return 'Unresolved — use “Remind me to ask” instead.';
  if (medicine && !checked) {
    return 'Medicine reminders need the instructions checked with a doctor or pharmacist first.';
  }
  if (medicine && !timeConfirmed) return 'Confirm the medicine time first.';
  return null;
}

/// Next 9 AM (tomorrow if it has passed today), used by Snooze and Remind me to ask.
DateTime nextMorning({DateTime? now, TimeOfDay at = const TimeOfDay(hour: 9, minute: 0)}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day, at.hour, at.minute);
  return today.isAfter(n) ? today : today.add(const Duration(days: 1));
}
