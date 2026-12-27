import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/cycle_mascot.dart';

void main() {
  test('all 20 3D avatar WebP assets exist, are valid RIFF/WEBP, and stay lightweight', () {
    final paths = <String>[
      for (final c in MascotCharacter.values)
        for (final m in MascotMoodState.values) c.assetPath(m),
      for (final p in PartnerAvatar.values) p.assetPath,
    ];

    expect(paths.length, 20);

    var totalBytes = 0;
    for (final relPath in paths) {
      final file = File(relPath);
      expect(file.existsSync(), isTrue, reason: 'Missing asset: $relPath');

      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThan(2048), reason: 'Asset too small/corrupt: $relPath');
      expect(bytes.length, lessThan(130 * 1024), reason: 'Asset exceeds 130KB budget: $relPath');

      // Check RIFF....WEBP header
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF', reason: 'Not RIFF: $relPath');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP', reason: 'Not WEBP: $relPath');

      totalBytes += bytes.length;
    }

    // Total bundle size budget <= 2.0 MB
    expect(totalBytes, lessThanOrEqualTo(2 * 1024 * 1024));
  });
}
