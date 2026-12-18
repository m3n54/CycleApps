/// Id dokumen hari: yyyy-MM-dd (waktu lokal).
String dateKey(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

final _dateKeyPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

DateTime? tryParseDateKey(String key) {
  if (key.length != 10 || !_dateKeyPattern.hasMatch(key)) return null;
  final parts = key.split('-');
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  final dt = DateTime(y, m, d);
  if (dt.year != y || dt.month != m || dt.day != d) return null;
  return dt;
}

DateTime parseDateKey(String key) {
  final dt = tryParseDateKey(key);
  if (dt == null) {
    throw FormatException('Invalid date key (expected yyyy-MM-dd): $key', key);
  }
  return dt;
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Selisih hari kalender; dihitung di UTC agar kebal DST.
int daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}
