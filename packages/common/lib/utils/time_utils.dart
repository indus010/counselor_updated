// Shared time utilities for parsing server-side ISO datetimes into IST (Asia/Kolkata)

DateTime? parseServerToIst(String? iso) {
  if (iso == null) return null;
  final s = iso.trim();
  if (s.isEmpty) return null;
  final dt = DateTime.tryParse(s);
  if (dt == null) return null;
  // Convert parsed value to UTC, add IST offset, and return a non-UTC DateTime
  final ms = dt.toUtc().millisecondsSinceEpoch +
      const Duration(hours: 5, minutes: 30).inMilliseconds;
  return DateTime.fromMillisecondsSinceEpoch(ms);
}
