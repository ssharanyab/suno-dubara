import 'package:intl/intl.dart';

DateTime? parseIsoDate(String? iso) {
  if (iso == null) return null;
  final d = DateTime.tryParse(iso);
  return d == null ? null : DateTime(d.year, d.month, d.day);
}

String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// "Mon, 30 Nov 2026 · 09:00" style, or the raw values if unparseable.
String friendlyWhen(String? date, String? time) {
  final d = parseIsoDate(date);
  final parts = <String>[
    if (d != null) DateFormat('EEE, d MMM yyyy').format(d) else if (date != null) date,
    if (time != null) time,
  ];
  return parts.join(' · ');
}

String friendlyDateTime(DateTime dt) => DateFormat('d MMM yyyy, h:mm a').format(dt);

/// Matches the screenshot format "2026-11-29 19:00:41".
String stampDateTime(DateTime dt) => DateFormat('yyyy-MM-dd HH:mm:ss').format(dt);

bool isOverdue(String? date, {DateTime? now}) {
  final d = parseIsoDate(date);
  if (d == null) return false;
  final n = now ?? DateTime.now();
  return d.isBefore(DateTime(n.year, n.month, n.day));
}
