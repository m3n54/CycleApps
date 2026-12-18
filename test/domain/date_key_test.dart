import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/date_key.dart';

void main() {
  test('dateKey pads month and day', () {
    expect(dateKey(DateTime(2026, 3, 7, 22, 15)), '2026-03-07');
  });

  test('parseDateKey is the inverse of dateKey', () {
    expect(parseDateKey('2026-12-31'), DateTime(2026, 12, 31));
  });

  test('tryParseDateKey parses valid dates and rejects malformed or invalid calendar dates', () {
    expect(tryParseDateKey('2026-10-15'), DateTime(2026, 10, 15));
    expect(tryParseDateKey('2024-02-29'), DateTime(2024, 2, 29));

    expect(tryParseDateKey(''), isNull);
    expect(tryParseDateKey('not-a-date'), isNull);
    expect(tryParseDateKey('2026-2-1'), isNull);
    expect(tryParseDateKey('2026/02/01'), isNull);
    expect(tryParseDateKey('2026-02-01\n'), isNull);
    expect(tryParseDateKey('2026-02-31'), isNull);
    expect(tryParseDateKey('2026-02-29'), isNull);
    expect(tryParseDateKey('2026-04-31'), isNull);
    expect(tryParseDateKey('2026-13-01'), isNull);
    expect(tryParseDateKey('2026-00-10'), isNull);
    expect(tryParseDateKey('2026-01-00'), isNull);

    expect(() => parseDateKey('2026-02-31'), throwsFormatException);
    expect(() => parseDateKey('not-a-date'), throwsFormatException);
  });

  test('addDays crosses month and year boundaries', () {
    expect(addDays(DateTime(2026, 12, 30), 3), DateTime(2027, 1, 2));
    expect(addDays(DateTime(2026, 3, 1), -1), DateTime(2026, 2, 28));
  });

  test('daysBetween ignores time of day', () {
    expect(daysBetween(DateTime(2026, 1, 1, 23), DateTime(2026, 1, 29, 1)), 28);
    expect(daysBetween(DateTime(2026, 1, 29), DateTime(2026, 1, 1)), -28);
  });
}
