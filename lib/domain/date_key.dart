final RegExp _dateKeyPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Id dokumen hari: yyyy-MM-dd (waktu lokal).
String dateKey(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

/// Mengurai `yyyy-MM-dd` secara aman, mengembalikan `null` jika format/tanggal tidak valid.
DateTime? tryParseDateKey(String key) {
  final match = _dateKeyPattern.firstMatch(key);
  if (match == null) return null;
  final y = int.tryParse(match.group(1)!);
  final m = int.tryParse(match.group(2)!);
  final d = int.tryParse(match.group(3)!);
  if (y == null || m == null || d == null) return null;
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final parsed = DateTime(y, m, d);
  if (parsed.year != y || parsed.month != m || parsed.day != d) return null;
  return parsed;
}

DateTime parseDateKey(String key) {
  final parsed = tryParseDateKey(key);
  if (parsed == null) {
    throw FormatException('Invalid date key format (expected yyyy-MM-dd)', key);
  }
  return parsed;
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Selisih hari kalender; dihitung di UTC agar kebal DST.
int daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}
