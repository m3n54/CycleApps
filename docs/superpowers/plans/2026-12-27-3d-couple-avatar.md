# Sistem Avatar 3D Soft Clay-Pixar Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mengganti maskot 2D `CustomPainter` di Beranda dan lingkaran inisial di Ruang Pasangan dengan sistem Avatar 3D Soft Clay-Pixar (4 preset Cewek × 4 ekspresi mood + 4 preset Cowok) menggunakan aset lokal WebP transparan `512×512` dan widget 2.5D ringan `Avatar3DView`.

**Architecture:** Seluruh 20 aset 3D dibundel lokal di `assets/avatars/female/` dan `assets/avatars/male/` tanpa plugin native/WebView tambahan agar ringan (~1 MB), 60 FPS di Android & Web, serta kompatibel dengan Shorebird Code Push. `MascotCharacter` menampung 4 preset Cewek (dipakai bersama di Beranda & avatar profil Cewek) dengan pemetaan *backward-compatible* dari 4 maskot hewan lama, sementara `PartnerAvatar` baru menampung 4 preset Cowok yang disimpan di `profiles/{profileId}.partnerAvatar`. Satu widget reusable `Avatar3DView` melayani `MascotCompanionCard`, `LoveHeaderBadge`, dan `CoupleProfileEditDialog`.

**Tech Stack:** Flutter (Dart SDK ^3.13.5), Riverpod 2.6.1, Cloud Firestore + `firestore.rules`, `flutter_test` + `fake_cloud_firestore`, Node.js `@firebase/rules-unit-testing`, Python Pillow (`PIL`) + `numpy` untuk pemrosesan WebP transparan, `image-generator` (Nano Banana) untuk pembuatan aset 3D.

**Spec:** `docs/superpowers/specs/2026-12-27-3d-couple-avatar-design.md`

## Global Constraints

- Tanpa dependensi plugin native/WebView baru di `pubspec.yaml` (wajib aman untuk Android, Web, dan `shorebird_code_push`).
- Seluruh 20 aset WebP berdimensi `512×512` px, background transparan, target ~35–55 KB/file (total ≤ 2.0 MB, ideal ~0.8–1.2 MB).
- Gaya visual seragam **Soft Clay-Pixar (Paket B — tanpa hijab)**: `peachBob` (Mika), `lilacWave` (Luna), `sunnyBlonde` (Chloe), `twinBraids` (Sora) × 4 ekspresi (`sparklingHappy`, `comfyRest`, `glowingLove`, `cravingPouty`), plus `skyBangs` (Leo), `mochaCurly` (Kai), `glassesNeat` (Raka), `beanieChill` (Bima).
- Backward compatibility wajib untuk Firestore data lama: `'mochiKitten'` → `peachBob`, `'fluffyBunny'` → `lilacWave`, `'babyDino'` → `sunnyBlonde`, `'chibiGirl'` → `twinBraids`.
- Animasi berulang (`AnimationController.repeat`) wajib dinonaktifkan saat `WidgetsBinding.instance.runtimeType.toString().contains('Test')` agar `pumpAndSettle()` tidak pernah timeout.
- Semua `Key` widget yang sudah ada (`mascotTapArea`, `changeMascotButton`, `mascot_option_<name>`, `editCoupleMetadataBtn`, `profileNameInput`, `partnerNameInput`, `pickAnniversaryDateBtn`, `saveCoupleMetadataBtn`) wajib dipertahankan.

---

### Task 1: Domain Models (`MascotCharacter`, `PartnerAvatar`, `CycleProfile`) & Backward-Compatible Mapping

**Files:**
- Modify: `lib/domain/cycle_mascot.dart`
- Modify: `lib/domain/cycle_profile.dart`
- Modify: `test/domain/cycle_mascot_and_streak_test.dart`
- Modify: `test/domain/cycle_profile_test.dart`

**Interfaces:**
- Consumes: `CyclePhase` (`lib/domain/cycle_phase.dart`), `DayEntry` (`lib/domain/day_entry.dart`), `enumOrNull` (`lib/domain/day_entry.dart`).
- Produces:
  - `enum MascotCharacter { peachBob, lilacWave, sunnyBlonde, twinBraids }` with fields `emoji`, `displayName`, `tagline`, `accentColorValue` (`int`), method `String assetPath(MascotMoodState mood)`, getter `String get profileAssetPath`, and `static MascotCharacter fromStorageKey(String? raw)`.
  - `enum PartnerAvatar { skyBangs, mochaCurly, glassesNeat, beanieChill }` with fields `emoji`, `displayName`, `tagline`, `accentColorValue` (`int`), getter `String get assetPath`, and `static PartnerAvatar fromStorageKey(String? raw)`.
  - `CycleProfile` with `selectedMascot` (default `MascotCharacter.peachBob`) and new `PartnerAvatar partnerAvatar` (default `PartnerAvatar.skyBangs`).

- [ ] **Step 1: Update & add failing domain unit tests**

Update `test/domain/cycle_mascot_and_streak_test.dart` by replacing the final `group('CycleProfile new fields serialization', ...)` block with:

```dart
  group('MascotCharacter and PartnerAvatar storage keys & asset paths', () {
    test('maps current and legacy mascot keys safely to 3D female presets', () {
      expect(MascotCharacter.fromStorageKey('peachBob'), MascotCharacter.peachBob);
      expect(MascotCharacter.fromStorageKey('lilacWave'), MascotCharacter.lilacWave);
      expect(MascotCharacter.fromStorageKey('sunnyBlonde'), MascotCharacter.sunnyBlonde);
      expect(MascotCharacter.fromStorageKey('twinBraids'), MascotCharacter.twinBraids);

      // Legacy 2D animal keys
      expect(MascotCharacter.fromStorageKey('mochiKitten'), MascotCharacter.peachBob);
      expect(MascotCharacter.fromStorageKey('fluffyBunny'), MascotCharacter.lilacWave);
      expect(MascotCharacter.fromStorageKey('babyDino'), MascotCharacter.sunnyBlonde);
      expect(MascotCharacter.fromStorageKey('chibiGirl'), MascotCharacter.twinBraids);

      // Fallback on null or unknown
      expect(MascotCharacter.fromStorageKey(null), MascotCharacter.peachBob);
      expect(MascotCharacter.fromStorageKey('unknown'), MascotCharacter.peachBob);
    });

    test('resolves partner avatar storage keys with safe fallback', () {
      expect(PartnerAvatar.fromStorageKey('skyBangs'), PartnerAvatar.skyBangs);
      expect(PartnerAvatar.fromStorageKey('mochaCurly'), PartnerAvatar.mochaCurly);
      expect(PartnerAvatar.fromStorageKey('glassesNeat'), PartnerAvatar.glassesNeat);
      expect(PartnerAvatar.fromStorageKey('beanieChill'), PartnerAvatar.beanieChill);
      expect(PartnerAvatar.fromStorageKey(null), PartnerAvatar.skyBangs);
      expect(PartnerAvatar.fromStorageKey('invalid'), PartnerAvatar.skyBangs);
    });

    test('generates deterministic WebP asset paths for all characters and moods', () {
      expect(
        MascotCharacter.peachBob.assetPath(MascotMoodState.comfyRest),
        'assets/avatars/female/peachBob_comfyRest.webp',
      );
      expect(
        MascotCharacter.sunnyBlonde.profileAssetPath,
        'assets/avatars/female/sunnyBlonde_sparklingHappy.webp',
      );
      expect(
        PartnerAvatar.mochaCurly.assetPath,
        'assets/avatars/male/mochaCurly.webp',
      );
    });
  });

  group('CycleProfile new fields serialization', () {
    test('parses selectedMascot (including legacy), partnerAvatar, partnerName, and anniversaryDate', () {
      final profile = CycleProfile.fromMap('p1', {
        'ownerUid': 'u1',
        'memberUids': ['u1', 'u2'],
        'name': 'Nata',
        'partnerName': 'Menza',
        'selectedMascot': 'fluffyBunny',
        'partnerAvatar': 'glassesNeat',
        'anniversaryDate': '2025-02-14',
      });

      expect(profile.partnerName, 'Menza');
      expect(profile.selectedMascot, MascotCharacter.lilacWave);
      expect(profile.partnerAvatar, PartnerAvatar.glassesNeat);
      expect(profile.anniversaryDate, DateTime(2025, 2, 14));
    });
  });
```

Update `test/domain/cycle_profile_test.dart` to test the new defaults, legacy mapping, `partnerAvatar`, `copyWith`, and equality:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/domain/cycle_profile.dart';

void main() {
  group('CycleProfile', () {
    test('constructs with defaults and fromMap deserializes correctly', () {
      const direct = CycleProfile(
        id: 'p0',
        ownerUid: 'user-0',
        memberUids: ['user-0'],
        name: 'Default Profile',
      );
      expect(direct.defaultCycleLength, 28);
      expect(direct.defaultPeriodLength, 5);
      expect(direct.partnerName, '');
      expect(direct.selectedMascot, MascotCharacter.peachBob);
      expect(direct.partnerAvatar, PartnerAvatar.skyBangs);
      expect(direct.anniversaryDate, isNull);

      final profile = CycleProfile.fromMap('p1', {
        'ownerUid': 'user-1',
        'memberUids': ['user-1', 'user-2'],
        'name': 'My Cycle',
        'partnerName': 'Love',
        'defaultCycleLength': 30,
        'defaultPeriodLength': 6,
        'selectedMascot': 'babyDino',
        'partnerAvatar': 'beanieChill',
        'anniversaryDate': '2024-05-20',
      });

      expect(profile.id, 'p1');
      expect(profile.ownerUid, 'user-1');
      expect(profile.memberUids, ['user-1', 'user-2']);
      expect(profile.name, 'My Cycle');
      expect(profile.partnerName, 'Love');
      expect(profile.defaultCycleLength, 30);
      expect(profile.defaultPeriodLength, 6);
      expect(profile.selectedMascot, MascotCharacter.sunnyBlonde);
      expect(profile.partnerAvatar, PartnerAvatar.beanieChill);
      expect(profile.anniversaryDate, DateTime(2024, 5, 20));
    });

    test('fromMap uses defaults when optional fields missing', () {
      final profile = CycleProfile.fromMap('p2', {
        'ownerUid': 'user-3',
      });

      expect(profile.id, 'p2');
      expect(profile.ownerUid, 'user-3');
      expect(profile.memberUids, isEmpty);
      expect(profile.name, '');
      expect(profile.partnerName, '');
      expect(profile.defaultCycleLength, 28);
      expect(profile.defaultPeriodLength, 5);
      expect(profile.selectedMascot, MascotCharacter.peachBob);
      expect(profile.partnerAvatar, PartnerAvatar.skyBangs);
      expect(profile.anniversaryDate, isNull);
    });

    test('copyWith and equality cover selectedMascot and partnerAvatar', () {
      const base = CycleProfile(
        id: 'p3',
        ownerUid: 'u3',
        memberUids: ['u3'],
        name: 'Profile',
      );
      final updated = base.copyWith(
        partnerName: 'Dear',
        selectedMascot: MascotCharacter.twinBraids,
        partnerAvatar: PartnerAvatar.mochaCurly,
        anniversaryDate: DateTime(2023, 1, 1),
      );
      expect(updated.partnerName, 'Dear');
      expect(updated.selectedMascot, MascotCharacter.twinBraids);
      expect(updated.partnerAvatar, PartnerAvatar.mochaCurly);
      expect(updated.anniversaryDate, DateTime(2023, 1, 1));
      expect(updated == base, isFalse);
      expect(updated == updated.copyWith(), isTrue);
    });
  });
}
```

- [ ] **Step 2: Run domain tests to verify they fail**

Run: `flutter test test/domain/cycle_mascot_and_streak_test.dart test/domain/cycle_profile_test.dart`
Expected: FAIL (compilation errors: `peachBob`, `PartnerAvatar`, `partnerAvatar` not defined yet).

- [ ] **Step 3: Implement `MascotCharacter`, `PartnerAvatar`, and `CycleProfile` updates**

Replace `lib/domain/cycle_mascot.dart` enum section (keeping `MascotMoodState` and `CycleMascotAdvisor` intact):

```dart
import 'cycle_phase.dart';
import 'day_entry.dart';

enum MascotCharacter {
  peachBob(
    emoji: '🧡',
    displayName: 'Mika',
    tagline: 'Bob peach hangat & penuh semangat',
    accentColorValue: 0xFF8B5CF6,
  ),
  lilacWave(
    emoji: '💜',
    displayName: 'Luna',
    tagline: 'Rambut lilac lembut & ceria',
    accentColorValue: 0xFFA855F7,
  ),
  sunnyBlonde(
    emoji: '✨',
    displayName: 'Chloe',
    tagline: 'Pirang manis & hangat menemani',
    accentColorValue: 0xFFF59E0B,
  ),
  twinBraids(
    emoji: '🌸',
    displayName: 'Sora',
    tagline: 'Kepang dua imut & ekspresif',
    accentColorValue: 0xFFF43F5E,
  );

  const MascotCharacter({
    required this.emoji,
    required this.displayName,
    required this.tagline,
    required this.accentColorValue,
  });

  final String emoji;
  final String displayName;
  final String tagline;
  final int accentColorValue;

  String assetPath(MascotMoodState mood) =>
      'assets/avatars/female/${name}_${mood.name}.webp';

  String get profileAssetPath => assetPath(MascotMoodState.sparklingHappy);

  static MascotCharacter fromStorageKey(Object? raw) {
    if (raw is! String) return MascotCharacter.peachBob;
    return switch (raw) {
      'peachBob' || 'mochiKitten' => MascotCharacter.peachBob,
      'lilacWave' || 'fluffyBunny' => MascotCharacter.lilacWave,
      'sunnyBlonde' || 'babyDino' => MascotCharacter.sunnyBlonde,
      'twinBraids' || 'chibiGirl' => MascotCharacter.twinBraids,
      _ => MascotCharacter.peachBob,
    };
  }
}

enum PartnerAvatar {
  skyBangs(
    emoji: '💙',
    displayName: 'Leo',
    tagline: 'Kalem, rapi & selalu perhatian',
    accentColorValue: 0xFF3B82F6,
  ),
  mochaCurly(
    emoji: '🌿',
    displayName: 'Kai',
    tagline: 'Rambut ikal santai & hangat',
    accentColorValue: 0xFF10B981,
  ),
  glassesNeat(
    emoji: '🤓',
    displayName: 'Raka',
    tagline: 'Berkacamata ramah & penyabar',
    accentColorValue: 0xFFD97706,
  ),
  beanieChill(
    emoji: '🧢',
    displayName: 'Bima',
    tagline: 'Gaya beanie santai & siap jaga',
    accentColorValue: 0xFF6366F1,
  );

  const PartnerAvatar({
    required this.emoji,
    required this.displayName,
    required this.tagline,
    required this.accentColorValue,
  });

  final String emoji;
  final String displayName;
  final String tagline;
  final int accentColorValue;

  String get assetPath => 'assets/avatars/male/$name.webp';

  static PartnerAvatar fromStorageKey(Object? raw) {
    if (raw is! String) return PartnerAvatar.skyBangs;
    return switch (raw) {
      'skyBangs' => PartnerAvatar.skyBangs,
      'mochaCurly' => PartnerAvatar.mochaCurly,
      'glassesNeat' => PartnerAvatar.glassesNeat,
      'beanieChill' => PartnerAvatar.beanieChill,
      _ => PartnerAvatar.skyBangs,
    };
  }
}
```

In `lib/domain/cycle_profile.dart`:
- Change `this.selectedMascot = MascotCharacter.peachBob,`
- Add `this.partnerAvatar = PartnerAvatar.skyBangs,` and `final PartnerAvatar partnerAvatar;`
- Add `PartnerAvatar? partnerAvatar,` to `copyWith` and pass `partnerAvatar: partnerAvatar ?? this.partnerAvatar,`
- In `CycleProfile.fromMap`:
  ```dart
      selectedMascot: MascotCharacter.fromStorageKey(map['selectedMascot']),
      partnerAvatar: PartnerAvatar.fromStorageKey(map['partnerAvatar']),
  ```
- Include `partnerAvatar == other.partnerAvatar` in `operator ==` and `partnerAvatar` in `hashCode`.

- [ ] **Step 4: Run domain tests to verify they pass**

Run: `flutter test test/domain/cycle_mascot_and_streak_test.dart test/domain/cycle_profile_test.dart`
Expected: PASS (all domain tests green).

- [ ] **Step 5: Commit**

```bash
git add lib/domain/cycle_mascot.dart lib/domain/cycle_profile.dart test/domain/cycle_mascot_and_streak_test.dart test/domain/cycle_profile_test.dart
git commit -m "feat(domain): add 3D female mascot presets, partner avatars, and legacy mapping"
```

---

### Task 2: Repository (`ProfileRepository`) & Firestore Security Rules (`firestore.rules`)

**Files:**
- Modify: `lib/data/profile_repository.dart:343-370`
- Modify: `firestore.rules:42-98`
- Modify: `test/data/couple_interaction_repository_test.dart:108-125`
- Modify: `firestore-tests/rules.test.mjs`

**Interfaces:**
- Consumes: `MascotCharacter`, `PartnerAvatar` from `lib/domain/cycle_mascot.dart`.
- Produces:
  - `ProfileRepository.updatePartnerAvatar({required String profileId, required PartnerAvatar avatar})`
  - `ProfileRepository.updateCoupleMetadata({required String profileId, String? name, String? partnerName, DateTime? anniversaryDate, MascotCharacter? selectedMascot, PartnerAvatar? partnerAvatar})`
  - `firestore.rules` allows `partnerAvatar` (`string`, `size() <= 40`) in `profiles/{profileId}` create/update.

- [ ] **Step 1: Write failing repository & Firestore rules tests**

Update `test/data/couple_interaction_repository_test.dart` test at line 108:

```dart
  test('updateMascot, updatePartnerAvatar, and updateCoupleMetadata persist to profile document', () async {
    await repo.updateMascot(
      profileId: 'p1',
      mascot: MascotCharacter.sunnyBlonde,
    );
    await repo.updatePartnerAvatar(
      profileId: 'p1',
      avatar: PartnerAvatar.mochaCurly,
    );
    await repo.updateCoupleMetadata(
      profileId: 'p1',
      name: 'Nata Cantik',
      partnerName: 'Menza Sayang',
      anniversaryDate: DateTime(2024, 5, 10),
      selectedMascot: MascotCharacter.twinBraids,
      partnerAvatar: PartnerAvatar.glassesNeat,
    );

    final doc = await db.doc('profiles/p1').get();
    expect(doc.data()?['name'], 'Nata Cantik');
    expect(doc.data()?['selectedMascot'], 'twinBraids');
    expect(doc.data()?['partnerAvatar'], 'glassesNeat');
    expect(doc.data()?['partnerName'], 'Menza Sayang');
    expect(doc.data()?['anniversaryDate'], '2024-05-10');
  });
```

Append to `firestore-tests/rules.test.mjs`:

```javascript
test('members can update valid selectedMascot and partnerAvatar and invalid values fail', async () => {
  const db = as('alice');
  await assertSucceeds(updateDoc(doc(db, 'profiles/p1'), {
    selectedMascot: 'peachBob',
    partnerAvatar: 'mochaCurly',
  }));
  await assertFails(updateDoc(doc(db, 'profiles/p1'), {
    partnerAvatar: 12345,
  }));
  await assertFails(updateDoc(doc(db, 'profiles/p1'), {
    partnerAvatar: 'x'.repeat(41),
  }));
});
```

- [ ] **Step 2: Run repository test to verify it fails**

Run: `flutter test test/data/couple_interaction_repository_test.dart`
Expected: FAIL (`updatePartnerAvatar` and `selectedMascot`/`partnerAvatar` parameters not defined).

- [ ] **Step 3: Implement repository methods and `firestore.rules` updates**

In `lib/data/profile_repository.dart`, update lines 343–370:

```dart
  Future<void> updateMascot({
    required String profileId,
    required MascotCharacter mascot,
  }) =>
      _profile(profileId).update({
        'selectedMascot': mascot.name,
      });

  Future<void> updatePartnerAvatar({
    required String profileId,
    required PartnerAvatar avatar,
  }) =>
      _profile(profileId).update({
        'partnerAvatar': avatar.name,
      });

  Future<void> updateCoupleMetadata({
    required String profileId,
    String? name,
    String? partnerName,
    DateTime? anniversaryDate,
    MascotCharacter? selectedMascot,
    PartnerAvatar? partnerAvatar,
  }) {
    final updates = <String, dynamic>{};
    if (name != null) {
      updates['name'] = name.trim();
    }
    if (partnerName != null) {
      updates['partnerName'] = partnerName.trim();
    }
    if (anniversaryDate != null) {
      updates['anniversaryDate'] = dateKey(anniversaryDate);
    }
    if (selectedMascot != null) {
      updates['selectedMascot'] = selectedMascot.name;
    }
    if (partnerAvatar != null) {
      updates['partnerAvatar'] = partnerAvatar.name;
    }
    if (updates.isEmpty) return Future.value();
    return _profile(profileId).update(updates);
  }
```

In `firestore.rules`:
- In `validProfileFields(data)`: add `&& (!('partnerAvatar' in data) || (data.partnerAvatar is string && data.partnerAvatar.size() <= 40))` right after the `selectedMascot` line.
- In `allow update` `affectedKeys().hasOnly([...])`: add `'partnerAvatar',` right after `'selectedMascot',`.

- [ ] **Step 4: Run repository tests to verify they pass**

Run: `flutter test test/data/couple_interaction_repository_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/profile_repository.dart firestore.rules test/data/couple_interaction_repository_test.dart firestore-tests/rules.test.mjs
git commit -m "feat(data): persist partnerAvatar and allow it in firestore rules"
```

---

### Task 3: Generate, Cut Out & Optimize 20 Soft Clay-Pixar 3D Avatar Assets (WebP `512×512`) + `pubspec.yaml`

**Files:**
- Create: `assets/avatars/female/peachBob_sparklingHappy.webp`
- Create: `assets/avatars/female/peachBob_comfyRest.webp`
- Create: `assets/avatars/female/peachBob_glowingLove.webp`
- Create: `assets/avatars/female/peachBob_cravingPouty.webp`
- Create: `assets/avatars/female/lilacWave_sparklingHappy.webp`
- Create: `assets/avatars/female/lilacWave_comfyRest.webp`
- Create: `assets/avatars/female/lilacWave_glowingLove.webp`
- Create: `assets/avatars/female/lilacWave_cravingPouty.webp`
- Create: `assets/avatars/female/sunnyBlonde_sparklingHappy.webp`
- Create: `assets/avatars/female/sunnyBlonde_comfyRest.webp`
- Create: `assets/avatars/female/sunnyBlonde_glowingLove.webp`
- Create: `assets/avatars/female/sunnyBlonde_cravingPouty.webp`
- Create: `assets/avatars/female/twinBraids_sparklingHappy.webp`
- Create: `assets/avatars/female/twinBraids_comfyRest.webp`
- Create: `assets/avatars/female/twinBraids_glowingLove.webp`
- Create: `assets/avatars/female/twinBraids_cravingPouty.webp`
- Create: `assets/avatars/male/skyBangs.webp`
- Create: `assets/avatars/male/mochaCurly.webp`
- Create: `assets/avatars/male/glassesNeat.webp`
- Create: `assets/avatars/male/beanieChill.webp`
- Modify: `pubspec.yaml` (add `assets:` entries)
- Create: `test/domain/avatar_assets_integrity_test.dart`

**Interfaces:**
- Consumes: `MascotCharacter.assetPath`, `MascotMoodState.values`, `PartnerAvatar.assetPath` from Task 1.
- Produces: All 20 bundled transparent WebP `512×512` assets registered in `pubspec.yaml`.

- [ ] **Step 1: Write failing asset integrity test**

Create `test/domain/avatar_assets_integrity_test.dart`:

```dart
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
```

- [ ] **Step 2: Run asset integrity test to verify it fails**

Run: `flutter test test/domain/avatar_assets_integrity_test.dart`
Expected: FAIL (`Missing asset: assets/avatars/female/peachBob_comfyRest.webp`).

- [ ] **Step 3: Generate all 20 Soft Clay-Pixar 3D portraits via `image-generator`**

Generate in two stages so facial identity stays 100% locked across expressions:
1. **Stage A (8 base portraits in parallel via `image-generator`):**
   - Style anchor across all prompts: *"Cute stylized 3D clay-Pixar bust avatar icon, smooth matte clay shading, soft studio lighting, centered front-facing head-and-shoulders bust portrait with generous padding around hair and shoulders, adorable rosy cheeks, clean minimalist cute proportions legible even at small icon size, NO text, NO watermark, NO props floating outside bust, isolated on a completely flat solid pure chroma-contrasting background."*
   - Background choice per character to prevent color collision during cutout:
     - `peachBob_sparklingHappy` (Mika: fluffy peach-orange bob hair, soft lilac-purple knit turtleneck sweater, bright happy smile & sparkling dark eyes) → solid flat `#D8F3DC` mint-green background.
     - `lilacWave_sparklingHappy` (Luna: wavy shoulder-length pastel lilac-purple hair, warm golden-yellow knit sweater, bright happy smile) → solid flat `#D0EBFF` light-sky background.
     - `sunnyBlonde_sparklingHappy` (Chloe: long soft pastel blonde hair, clean cream-white minimalist t-shirt, cute dot-oval eyes & open happy smile like 3D Icon.Png) → solid flat `#74C0FC` sky-blue background.
     - `twinBraids_sparklingHappy` (Sora: neat dark-black hair in twin braids, soft rose-pink knit sweater, bright happy smile) → solid flat `#D8F3DC` mint-green background.
     - `skyBangs` (Leo: neat dark blue-grey soft bangs hair, pastel sky-blue knit sweater, warm friendly gentle smile) → solid flat `#FFE8CC` soft-peach background.
     - `mochaCurly` (Kai: fluffy warm mocha-brown curly hair, soft mint-sage cozy sweater, warm cheerful smile) → solid flat `#FFE3EC` soft-pink background.
     - `glassesNeat` (Raka: neat short dark-brown hair, thin round dark glasses, warm cream-caramel sweater, gentle kind smile) → solid flat `#74C0FC` sky-blue background.
     - `beanieChill` (Bima: cozy pastel navy knit beanie over short dark hair, soft slate-blue sweater, relaxed warm smile) → solid flat `#FFE8CC` soft-peach background.
2. **Stage B (12 mood variations via `image-generator` editing each Stage A female base portrait):**
   - For each of the 4 female characters (`peachBob`, `lilacWave`, `sunnyBlonde`, `twinBraids`), pass the Stage A `sparklingHappy` image as reference with explicit instruction: *"Keep the EXACT same character, hair, sweater, lighting, framing, camera angle, and flat solid background color. ONLY change the facial expression:"*
     - `comfyRest`: peacefully closed smiling curved eyes (U/inverted-U comfy closed eyes), gentle warm relaxed smile, soft rosy cheeks.
     - `glowingLove`: extra warm rosy blushing cheeks, starry sparkling affectionate eyes, sweet loving smile.
     - `cravingPouty`: adorable slightly puffed rosy cheeks, cute gentle pouty lips, sweet puppy-dog pleading eyes.

- [ ] **Step 4: Cut out backgrounds & convert all 20 images to `512×512` transparent WebP**

Create and run a scratch Python script at `<Artifact Directory Path>/scratch/process_avatars.py` (never commit scratch scripts into repo) using `PIL` + `numpy`:
- Samples the 4 corner pixels to compute median background RGB.
- Runs border-seeded flood-fill with soft distance feathering (`low_thresh=24`, `high_thresh=64` in RGB Euclidean distance) so only the exterior solid background becomes transparent and anti-aliased fringe pixels blend cleanly without eroding interior hair/sweater/eyes.
- Auto-centers the bust consistently within a `512×512` canvas (bottom-aligned or centered with 6% top/side margin so busts sit nicely inside both circular and open-stage frames).
- Saves as `WEBP` (`quality=88`, `method=6`) into `assets/avatars/female/` and `assets/avatars/male/`.
- Visually inspect a composite contact sheet of all 20 processed WebP cutouts (over a checkerboard pattern) via `read_file` to verify zero cutout artifacts, zero text/watermarks, and consistent framing!

- [ ] **Step 5: Register assets in `pubspec.yaml`**

In `pubspec.yaml`, under `flutter:`, right after `uses-material-design: true`, add:

```yaml
  assets:
    - assets/avatars/female/
    - assets/avatars/male/
```

- [ ] **Step 6: Run asset integrity test to verify it passes**

Run: `flutter test test/domain/avatar_assets_integrity_test.dart`
Expected: PASS (all 20 WebP files valid & within budget).

- [ ] **Step 7: Commit**

```bash
git add assets/avatars/ pubspec.yaml test/domain/avatar_assets_integrity_test.dart
git commit -m "feat(assets): bundle 20 Soft Clay-Pixar 3D WebP avatar assets"
```

---

### Task 4: Reusable `Avatar3DView` Widget

**Files:**
- Create: `lib/features/common/widgets/avatar_3d_view.dart`
- Create: `test/features/avatar_3d_view_test.dart`

**Interfaces:**
- Consumes: Flutter Material widgets, `Image.asset`.
- Produces:
  - `class Avatar3DView extends StatelessWidget` with constructor:
    ```dart
    const Avatar3DView({
      super.key,
      required this.assetPath,
      required this.fallbackEmoji,
      required this.accentColor,
      this.size = 64,
      this.isCircular = true,
      this.showRing = true,
      this.badgeEmoji,
      this.semanticsLabel,
    });
    ```

- [ ] **Step 1: Write failing widget test for `Avatar3DView`**

Create `test/features/avatar_3d_view_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/features/common/widgets/avatar_3d_view.dart';
import 'package:siklus/theme/cycle_theme.dart';

void main() {
  testWidgets('Avatar3DView renders bundled 3D asset in circular profile mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Scaffold(
          body: Avatar3DView(
            assetPath: MascotCharacter.peachBob.profileAssetPath,
            fallbackEmoji: MascotCharacter.peachBob.emoji,
            accentColor: CycleColors.primary,
            size: 54,
            isCircular: true,
            semanticsLabel: 'Avatar Mika',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(find.bySemanticsLabel('Avatar Mika'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Avatar3DView renders stage mode with mood badge and handles dark theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.darkTheme,
        home: Scaffold(
          body: Avatar3DView(
            assetPath: MascotCharacter.lilacWave.assetPath(MascotMoodState.glowingLove),
            fallbackEmoji: MascotCharacter.lilacWave.emoji,
            accentColor: CycleColors.secondary,
            size: 96,
            isCircular: false,
            badgeEmoji: '💖',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('💖'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Avatar3DView shows emoji fallback cleanly when asset path is invalid', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: const Scaffold(
          body: Avatar3DView(
            assetPath: 'assets/avatars/does_not_exist.webp',
            fallbackEmoji: '🧡',
            accentColor: CycleColors.primary,
            size: 64,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('🧡'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/avatar_3d_view_test.dart`
Expected: FAIL (`avatar_3d_view.dart` does not exist).

- [ ] **Step 3: Implement `Avatar3DView`**

Create `lib/features/common/widgets/avatar_3d_view.dart`:

```dart
import 'package:flutter/material.dart';

class Avatar3DView extends StatelessWidget {
  const Avatar3DView({
    super.key,
    required this.assetPath,
    required this.fallbackEmoji,
    required this.accentColor,
    this.size = 64,
    this.isCircular = true,
    this.showRing = true,
    this.badgeEmoji,
    this.semanticsLabel,
  });

  final String assetPath;
  final String fallbackEmoji;
  final Color accentColor;
  final double size;
  final bool isCircular;
  final bool showRing;
  final String? badgeEmoji;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final cachePx = (size * dpr).round().clamp(64, 512);

    final image = Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      cacheWidth: cachePx,
      cacheHeight: cachePx,
      errorBuilder: (context, error, stackTrace) => Center(
        child: Text(
          fallbackEmoji,
          style: TextStyle(fontSize: size * 0.44),
        ),
      ),
    );

    final Widget content;
    if (isCircular) {
      content = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: isDark
                ? [
                    accentColor.withValues(alpha: 0.32),
                    accentColor.withValues(alpha: 0.12),
                  ]
                : [
                    Colors.white,
                    accentColor.withValues(alpha: 0.2),
                  ],
            center: const Alignment(0, -0.15),
          ),
          border: showRing
              ? Border.all(
                  color: accentColor.withValues(alpha: isDark ? 0.65 : 0.45),
                  width: 2,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: isDark ? 0.22 : 0.16),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipOval(
          child: Padding(
            padding: EdgeInsets.only(top: size * 0.04),
            child: image,
          ),
        ),
      );
    } else {
      final haloSize = size * 0.86;
      content = SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned(
              bottom: 1,
              child: Container(
                width: size * 0.56,
                height: size * 0.11,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
                  borderRadius: BorderRadius.circular(size),
                ),
              ),
            ),
            Container(
              width: haloSize,
              height: haloSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: isDark
                      ? [
                          accentColor.withValues(alpha: 0.34),
                          accentColor.withValues(alpha: 0.06),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.95),
                          accentColor.withValues(alpha: 0.22),
                        ],
                ),
                border: showRing
                    ? Border.all(
                        color: accentColor.withValues(alpha: isDark ? 0.35 : 0.22),
                        width: 1.5,
                      )
                    : null,
              ),
            ),
            image,
            if (badgeEmoji != null && badgeEmoji!.isNotEmpty)
              Positioned(
                right: 0,
                bottom: 2,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.3),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    badgeEmoji!,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (semanticsLabel == null) return content;
    return Semantics(
      label: semanticsLabel,
      image: true,
      child: content,
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/features/avatar_3d_view_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/common/widgets/avatar_3d_view.dart test/features/avatar_3d_view_test.dart
git commit -m "feat(ui): add reusable Avatar3DView widget with pastel halo and fallback"
```

---

### Task 5: Upgrade `MascotCompanionCard` (Beranda 3D Mascot, 2.5D Animations & 2×2 Visual Picker)

**Files:**
- Modify: `lib/features/home/widgets/mascot_companion_card.dart`
- Modify: `test/features/mascot_companion_card_test.dart`
- Modify: `test/features/home_screen_test.dart:118-137`

**Interfaces:**
- Consumes: `Avatar3DView` (Task 4), `MascotCharacter` & `MascotMoodState` (Task 1).
- Produces: `MascotCompanionCard` (unchanged public constructor signature) rendering 96×96 `Avatar3DView`, floating + tap-bounce + `AnimatedSwitcher`, and 2×2 visual grid bottom sheet picker.

- [ ] **Step 1: Update widget tests for new 3D `MascotCompanionCard`**

Replace `test/features/mascot_companion_card_test.dart` with:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/domain/cycle_phase.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/features/common/widgets/avatar_3d_view.dart';
import 'package:siklus/features/home/widgets/mascot_companion_card.dart';
import 'package:siklus/theme/cycle_theme.dart';

void main() {
  testWidgets('MascotCompanionCard renders 3D avatar, cycles bubble quote on tap, and opens 2x2 visual picker', (tester) async {
    MascotCharacter? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Scaffold(
          body: MascotCompanionCard(
            character: MascotCharacter.peachBob,
            phase: CyclePhase.menstrual,
            todayEntry: null,
            isPartner: false,
            partnerName: 'Nata',
            onSelectMascot: (next) => selected = next,
          ),
        ),
      ),
    );

    expect(find.byType(Avatar3DView), findsOneWidget);
    expect(find.textContaining('Mika'), findsOneWidget);
    expect(find.textContaining('Mode Istirahat'), findsOneWidget);

    final quotes = CycleMascotAdvisor.bubbleMessages(
      character: MascotCharacter.peachBob,
      state: MascotMoodState.comfyRest,
      isPartner: false,
      partnerName: 'Nata',
    );
    expect(find.text(quotes[0]), findsOneWidget);

    await tester.tap(find.byKey(const Key('mascotTapArea')));
    await tester.pumpAndSettle();
    expect(find.text(quotes[1]), findsOneWidget);

    await tester.tap(find.byKey(const Key('changeMascotButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mascot_option_lilacWave')), findsOneWidget);
    expect(find.text('Luna'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mascot_option_lilacWave')));
    await tester.pumpAndSettle();

    expect(selected, MascotCharacter.lilacWave);
  });

  testWidgets('MascotCompanionCard renders in dark theme and supports partner mode', (tester) async {
    MascotCharacter? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.darkTheme,
        home: Scaffold(
          body: MascotCompanionCard(
            character: MascotCharacter.sunnyBlonde,
            phase: CyclePhase.luteal,
            todayEntry: const DayEntry(
              date: '2026-10-29',
              moods: {Mood.sensitive},
            ),
            isPartner: true,
            partnerName: 'Siti',
            onSelectMascot: (next) => selected = next,
          ),
        ),
      ),
    );

    expect(find.byType(Avatar3DView), findsOneWidget);
    expect(find.textContaining('Chloe'), findsOneWidget);
    expect(find.textContaining('Mode Manja'), findsOneWidget);

    final quotes = CycleMascotAdvisor.bubbleMessages(
      character: MascotCharacter.sunnyBlonde,
      state: MascotMoodState.cravingPouty,
      isPartner: true,
      partnerName: 'Siti',
    );
    expect(find.text(quotes[0]), findsOneWidget);

    await tester.tap(find.byKey(const Key('changeMascotButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mascot_option_twinBraids')), findsOneWidget);
    await tester.tap(find.byKey(const Key('mascot_option_twinBraids')));
    await tester.pumpAndSettle();

    expect(selected, MascotCharacter.twinBraids);
  });

  testWidgets('MascotCompanionCard renders without overflow on 320px mobile viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: MascotCompanionCard(
              character: MascotCharacter.peachBob,
              phase: CyclePhase.menstrual,
              todayEntry: null,
              isPartner: false,
              partnerName: 'Nata',
              onSelectMascot: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(MascotCompanionCard), findsOneWidget);
  });
}
```

Update the last test in `test/features/home_screen_test.dart`:

```dart
  testWidgets('changing mascot on HomeScreen updates profile in Firestore', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.byType(MascotCompanionCard), findsOneWidget);
    expect(find.textContaining('Mika'), findsOneWidget);

    await tester.tap(find.byKey(const Key('changeMascotButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mascot_option_sunnyBlonde')), findsOneWidget);
    await tester.tap(find.byKey(const Key('mascot_option_sunnyBlonde')));
    await tester.pumpAndSettle();

    final profileSnap = await db.doc('profiles/p1').get();
    expect(profileSnap.data()?['selectedMascot'], 'sunnyBlonde');
  });
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/features/mascot_companion_card_test.dart test/features/home_screen_test.dart`
Expected: FAIL (`Avatar3DView` not yet rendered by `MascotCompanionCard`, and old `_MascotVectorPainter` still references removed enum names).

- [ ] **Step 3: Implement upgraded `MascotCompanionCard`**

Replace `lib/features/home/widgets/mascot_companion_card.dart` with:

```dart
import 'package:flutter/material.dart';

import '../../../domain/cycle_mascot.dart';
import '../../../domain/cycle_phase.dart';
import '../../../domain/day_entry.dart';
import '../../../theme/cycle_theme.dart';
import '../../common/widgets/avatar_3d_view.dart';

class MascotCompanionCard extends StatefulWidget {
  const MascotCompanionCard({
    super.key,
    required this.character,
    required this.phase,
    required this.todayEntry,
    required this.isPartner,
    required this.partnerName,
    required this.onSelectMascot,
  });

  final MascotCharacter character;
  final CyclePhase phase;
  final DayEntry? todayEntry;
  final bool isPartner;
  final String partnerName;
  final ValueChanged<MascotCharacter> onSelectMascot;

  @override
  State<MascotCompanionCard> createState() => _MascotCompanionCardState();
}

class _MascotCompanionCardState extends State<MascotCompanionCard>
    with TickerProviderStateMixin {
  int _quoteIndex = 0;
  late final AnimationController _floatController;
  late final AnimationController _bounceController;
  late final Animation<double> _bounceScale;
  bool _isTestEnv = false;

  @override
  void initState() {
    super.initState();
    _isTestEnv = WidgetsBinding.instance.runtimeType.toString().contains('Test');
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _bounceScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.93), weight: 35),
      TweenSequenceItem(tween: Tween(begin: 0.93, end: 1.05), weight: 35),
      TweenSequenceItem(tween: Tween(begin: 1.05, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _bounceController, curve: Curves.easeOut));

    if (!_isTestEnv) {
      _floatController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _floatController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  void _cycleQuote() {
    setState(() {
      _quoteIndex++;
    });
    if (!_isTestEnv) {
      _bounceController.forward(from: 0);
    }
  }

  Future<void> _openMascotPicker(BuildContext context) async {
    final chosen = await showModalBottomSheet<MascotCharacter>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pilih Avatar 3D Pendamping ✨',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Avatar pilihanmu tampil di Beranda (berubah ekspresi sesuai fase siklus) sekaligus jadi foto profil di Ruang Pasangan.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.88,
                    children: [
                      for (final item in MascotCharacter.values)
                        _MascotPickerTile(
                          character: item,
                          isSelected: item == widget.character,
                          isDark: isDark,
                          onTap: () => Navigator.of(sheetCtx).pop(item),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    if (chosen != null && chosen != widget.character) {
      widget.onSelectMascot(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final moodState = CycleMascotAdvisor.resolveMoodState(
      phase: widget.phase,
      todayEntry: widget.todayEntry,
    );
    final messages = CycleMascotAdvisor.bubbleMessages(
      character: widget.character,
      state: moodState,
      isPartner: widget.isPartner,
      partnerName: widget.partnerName,
    );
    final activeQuote = messages[_quoteIndex % messages.length];
    final accentColor = Color(widget.character.accentColorValue);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  CycleColors.surfaceDark,
                  accentColor.withValues(alpha: 0.16),
                ]
              : [
                  Colors.white,
                  accentColor.withValues(alpha: 0.12),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.32 : 0.22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: CycleColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${moodState.badgeEmoji} ${widget.character.displayName} • ${moodState.statusLabel}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: CycleColors.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              TextButton.icon(
                key: const Key('changeMascotButton'),
                onPressed: () => _openMascotPicker(context),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                ),
                icon: const Icon(Icons.auto_awesome_rounded, size: 14, color: CycleColors.primary),
                label: const Text(
                  'Ganti',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: CycleColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            key: const Key('mascotTapArea'),
            borderRadius: BorderRadius.circular(16),
            onTap: _cycleQuote,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_floatController, _bounceController]),
                      builder: (context, child) {
                        final dy = _isTestEnv
                            ? 0.0
                            : (Curves.easeInOut.transform(_floatController.value) - 0.5) * 8.0;
                        return Transform.translate(
                          offset: Offset(0, dy),
                          child: Transform.scale(
                            scale: _bounceScale.value,
                            child: child,
                          ),
                        );
                      },
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.92, end: 1.0).animate(anim),
                            child: child,
                          ),
                        ),
                        child: Avatar3DView(
                          key: ValueKey('${widget.character.name}_${moodState.name}'),
                          assetPath: widget.character.assetPath(moodState),
                          fallbackEmoji: widget.character.emoji,
                          accentColor: accentColor,
                          size: 96,
                          isCircular: false,
                          badgeEmoji: moodState.badgeEmoji,
                          semanticsLabel:
                              'Avatar ${widget.character.displayName} ${moodState.statusLabel}',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.black.withValues(alpha: 0.25)
                            : Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeQuote,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.38,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Ketuk avatar untuk sapaan lainnya 💬',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MascotPickerTile extends StatelessWidget {
  const _MascotPickerTile({
    required this.character,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  final MascotCharacter character;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Color(character.accentColorValue);
    return InkWell(
      key: Key('mascot_option_${character.name}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: isDark ? 0.24 : 0.12)
              : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.withValues(alpha: 0.05)),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? CycleColors.primary : Colors.grey.withValues(alpha: 0.22),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Stack(
          children: [
            if (isSelected)
              const Positioned(
                top: 0,
                right: 0,
                child: Icon(Icons.check_circle_rounded, size: 18, color: CycleColors.primary),
              ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Avatar3DView(
                    assetPath: character.profileAssetPath,
                    fallbackEmoji: character.emoji,
                    accentColor: accent,
                    size: 72,
                    isCircular: true,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    character.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    character.tagline,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/features/mascot_companion_card_test.dart test/features/home_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/home/widgets/mascot_companion_card.dart test/features/mascot_companion_card_test.dart test/features/home_screen_test.dart
git commit -m "feat(home): upgrade MascotCompanionCard to 3D Soft Clay-Pixar avatar with 2.5D animation"
```

---

### Task 6: Upgrade `LoveHeaderBadge` & `CoupleProfileEditDialog` (Ruang Pasangan 3D Avatars)

**Files:**
- Modify: `lib/features/couple/widgets/love_header_badge.dart`
- Modify: `lib/features/couple/widgets/couple_profile_edit_dialog.dart`
- Modify: `test/features/couple_space_screen_test.dart`

**Interfaces:**
- Consumes: `Avatar3DView` (Task 4), `MascotCharacter`, `PartnerAvatar` (Task 1), `ProfileRepository.updateCoupleMetadata` with `selectedMascot` & `partnerAvatar` (Task 2).
- Produces:
  - `LoveHeaderBadge` renders clickable 54×54 circular `Avatar3DView` for Female (`profile.selectedMascot.profileAssetPath`) and Male (`profile.partnerAvatar.assetPath`) positioned left/right according to `isOwner`.
  - `CoupleProfileEditDialog` displays 4-thumbnail 3D Female (`Key('female_avatar_option_${item.name}')`) & Male (`Key('male_avatar_option_${item.name}')`) pickers and saves them atomically on Save.

- [ ] **Step 1: Add failing widget tests in `test/features/couple_space_screen_test.dart`**

Append to `test/features/couple_space_screen_test.dart`:

```dart
  testWidgets('LoveHeaderBadge renders 3D female and male avatars and dialog updates both avatars', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todayProvider.overrideWithValue(DateTime(2026, 10, 29)),
          firebaseAuthProvider.overrideWithValue(auth),
          firestoreProvider.overrideWithValue(db),
          activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
          activeProfileProvider.overrideWith(
            (ref) => Stream.value(
              const CycleProfile(
                id: 'p1',
                name: 'Nata',
                partnerName: 'Menza',
                ownerUid: 'u1',
                memberUids: ['u1', 'u2'],
                selectedMascot: MascotCharacter.peachBob,
                partnerAvatar: PartnerAvatar.skyBangs,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: CycleTheme.lightTheme,
          home: const CoupleSpaceScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Both partner (male) and owner (female) 3D avatars render in LoveHeaderBadge
    expect(find.byType(Avatar3DView), findsNWidgets(2));

    // Tap avatar to open edit dialog
    await tester.tap(find.byType(Avatar3DView).first);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('female_avatar_option_twinBraids')), findsOneWidget);
    expect(find.byKey(const Key('male_avatar_option_mochaCurly')), findsOneWidget);

    await tester.tap(find.byKey(const Key('female_avatar_option_twinBraids')));
    await tester.tap(find.byKey(const Key('male_avatar_option_mochaCurly')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('saveCoupleMetadataBtn')));
    await tester.pumpAndSettle();

    final profileDoc = await db.doc('profiles/p1').get();
    expect(profileDoc.data()?['selectedMascot'], 'twinBraids');
    expect(profileDoc.data()?['partnerAvatar'], 'mochaCurly');
  });
```

(Add imports `package:siklus/domain/cycle_mascot.dart` and `package:siklus/features/common/widgets/avatar_3d_view.dart` at top of `test/features/couple_space_screen_test.dart`.)

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/couple_space_screen_test.dart`
Expected: FAIL (`Avatar3DView` not yet rendered in `LoveHeaderBadge`, and avatar options not in `CoupleProfileEditDialog`).

- [ ] **Step 3: Update `LoveHeaderBadge` and `CoupleProfileEditDialog`**

In `lib/features/couple/widgets/love_header_badge.dart`:
- Import `../../common/widgets/avatar_3d_view.dart`.
- In `build`, remove the now-unused `partnerInitial` and `myInitial` local variables, and compute:
  ```dart
    final femaleAsset = widget.profile.selectedMascot.profileAssetPath;
    final femaleEmoji = widget.profile.selectedMascot.emoji;
    final maleAsset = widget.profile.partnerAvatar.assetPath;
    final maleEmoji = widget.profile.partnerAvatar.emoji;

    final myAsset = isOwner ? femaleAsset : maleAsset;
    final myEmoji = isOwner ? femaleEmoji : maleEmoji;
    final partnerAsset = isOwner ? maleAsset : femaleAsset;
    final partnerEmoji = isOwner ? maleEmoji : femaleEmoji;
  ```
- Replace the two `_buildAvatar(...)` calls and `_buildAvatar` helper:
  ```dart
              _buildAvatar(
                context: context,
                label: myDisplayName,
                assetPath: myAsset,
                fallbackEmoji: myEmoji,
                color: isOwner ? CycleColors.primary : CycleColors.secondary,
              ),
  ```
  and
  ```dart
              _buildAvatar(
                context: context,
                label: partnerDisplayName,
                assetPath: partnerAsset,
                fallbackEmoji: partnerEmoji,
                color: isOwner ? CycleColors.secondary : CycleColors.primary,
              ),
  ```
  Helper:
  ```dart
  Widget _buildAvatar({
    required BuildContext context,
    required String label,
    required String assetPath,
    required String fallbackEmoji,
    required Color color,
  }) {
    return InkWell(
      onTap: () => _openCoupleMetadataDialog(context),
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          children: [
            Avatar3DView(
              assetPath: assetPath,
              fallbackEmoji: fallbackEmoji,
              accentColor: color,
              size: 54,
              isCircular: true,
              semanticsLabel: 'Avatar $label',
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 86),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
  ```

In `lib/features/couple/widgets/couple_profile_edit_dialog.dart`:
- Import `../../../domain/cycle_mascot.dart` and `../../common/widgets/avatar_3d_view.dart`.
- Add state fields:
  ```dart
  late MascotCharacter _selectedFemaleAvatar;
  late PartnerAvatar _selectedMaleAvatar;
  ```
  initialized in `initState()`:
  ```dart
    _selectedFemaleAvatar = widget.profile.selectedMascot;
    _selectedMaleAvatar = widget.profile.partnerAvatar;
  ```
- In `_save()`, pass `selectedMascot: _selectedFemaleAvatar, partnerAvatar: _selectedMaleAvatar` into `updateCoupleMetadata(...)`.
- Add compact 4-thumbnail 3D picker rows directly under the owner name `TextField` (for Female Avatar: `Key('female_avatar_option_${item.name}')`) and directly under the partner name `TextField` (for Male Avatar: `Key('male_avatar_option_${item.name}')`), using a small helper `_buildAvatarPickerRow`:
  ```dart
  Widget _buildAvatarPickerRow<T>({
    required List<T> items,
    required T selected,
    required String Function(T) keyName,
    required String Function(T) assetPath,
    required String Function(T) emoji,
    required String Function(T) label,
    required Color Function(T) accentColor,
    required ValueChanged<T> onSelected,
  }) {
    return Row(
      children: [
        for (final item in items)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: InkWell(
                key: Key(keyName(item)),
                onTap: () => onSelected(item),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                  decoration: BoxDecoration(
                    color: item == selected
                        ? accentColor(item).withValues(alpha: 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: item == selected
                          ? accentColor(item)
                          : Colors.grey.withValues(alpha: 0.25),
                      width: item == selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Avatar3DView(
                        assetPath: assetPath(item),
                        fallbackEmoji: emoji(item),
                        accentColor: accentColor(item),
                        size: 40,
                        isCircular: true,
                        showRing: item == selected,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        label(item),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: item == selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
  ```

- [ ] **Step 4: Run couple space tests to verify they pass**

Run: `flutter test test/features/couple_space_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/couple/widgets/love_header_badge.dart lib/features/couple/widgets/couple_profile_edit_dialog.dart test/features/couple_space_screen_test.dart
git commit -m "feat(couple): display and edit 3D female and male avatars in CoupleSpace"
```

---

### Task 7: Full Verification Gate (`flutter analyze`, Full Test Suite, & Asset Audit)

**Files:**
- Verify only (no planned code changes unless fixing issues surfaced by verification).

- [ ] **Step 1: Run `flutter analyze`**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 2: Run full Flutter test suite**

Run: `flutter test`
Expected: All tests pass (0 failures).

- [ ] **Step 3: Check asset size report & git status**

Run: `Get-ChildItem -Path assets\avatars -Recurse -File | Measure-Object -Property Length -Sum; git status -s`
Expected: `Count = 20`, total size around 0.8–1.5 MB (≤ 2.0 MB), clean working tree.
