import 'package:intl/intl.dart';

DateFormat? _fullIndonesianFormat;
DateFormat? _shortIndonesianFormat;
DateFormat? _dayMonthYearIndonesianFormat;

final DateFormat _fullFallbackFormat = DateFormat('EEEE, d MMMM yyyy');
final DateFormat _shortFallbackFormat = DateFormat('d MMM yyyy');
final DateFormat _dayMonthYearFallbackFormat = DateFormat('d MMMM y');

String formatFullIndonesianDate(DateTime date) {
  try {
    _fullIndonesianFormat ??= DateFormat('EEEE, d MMMM yyyy', 'id_ID');
    return _fullIndonesianFormat!.format(date);
  } catch (_) {
    return _fullFallbackFormat.format(date);
  }
}

String formatShortIndonesianDate(DateTime date) {
  try {
    _shortIndonesianFormat ??= DateFormat('d MMM yyyy', 'id_ID');
    return _shortIndonesianFormat!.format(date);
  } catch (_) {
    return _shortFallbackFormat.format(date);
  }
}

String formatDayMonthYearIndonesian(DateTime date) {
  try {
    _dayMonthYearIndonesianFormat ??= DateFormat('d MMMM y', 'id_ID');
    return _dayMonthYearIndonesianFormat!.format(date);
  } catch (_) {
    return _dayMonthYearFallbackFormat.format(date);
  }
}
