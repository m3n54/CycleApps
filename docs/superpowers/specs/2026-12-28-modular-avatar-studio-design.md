# Modular 2.5D Soft-Clay Avatar Studio — Design Specification

**Tanggal:** 2026-12-28  
**Proyek:** Siklus (`c:\Menza\CycleApps`)  
**Status:** Disetujui untuk Perencanaan Implementasi  
**Target Rilis:** `v1.1.0+8` (atau rilis minor berikutnya setelah verifikasi visual)

---

## 1. Tujuan & Latar Belakang

Siklus telah menghadirkan 4 karakter wanita (`Mika`, `Luna`, `Chloe`, `Sora`) dan 4 karakter pria (`Leo`, `Kai`, `Raka`, `Bima`) dalam bentuk gambar WebP statis. Pengguna ingin karakter tersebut terasa jauh lebih personal lewat kustomisasi ringan namun bermakna — gaya & warna rambut, tone kulit, model & warna pakaian, detail wajah ringan, aksesoris, tema latar medali, *Couple Twinning*, serta nama & gaya sapaan maskot pendamping — tanpa menambah tab baru di Bottom Navigation dan tanpa membengkakkan ukuran APK.

### Tujuan Utama
1. **Full Modular 2.5D Soft-Clay Engine (`ClayAvatarPainter`):** Membangun 4+4 preset dasar dan seluruh variasi kustomisasi di atas satu mesin render `CustomPainter` Flutter bergaya *soft-clay* (3-tone shading lembut, *ambient shadow*, highlight pipi/rambut) dengan ukuran APK `+0 MB` dan ketajaman penuh di ukuran `36px` hingga `220px`.
2. **Personalisasi Mendalam namun Ringkas:** Menyediakan 6 kategori tampilan + detail wajah ringan + *Couple Twinning* 1-ketuk + tombol *Acak Gaya* & *Reset Preset* + kustomisasi nama & gaya bahasa sapaan maskot pendamping.
3. **Ekspresi Siklus Tetap Otomatis:** Ekspresi avatar wanita (`comfyRest`, `sparklingHappy`, `glowingLove`, `cravingPouty`) tetap beradaptasi otomatis mengikuti fase siklus & catatan mood harian, ditambah animasi kedip mata lembut.
4. **Pengalaman Pasangan Fleksibel:** Baik pemilik siklus maupun pasangan bebas mengedit Avatar Wanita dan Avatar Pria dalam satu halaman **Studio Avatar**, tersinkron *real-time* via Firestore dengan kompatibilitas penuh terhadap aplikasi versi lama (`v1.0.5`/`v1.0.6`).

### Non-Goals (Eksplisit di Luar Ruang Lingkup)
- Tidak menambah tab ke-5 pada Bottom Navigation (tetap 4 tab: **Beranda, Kalender, Pasangan, Pengaturan**).
- Tidak menyediakan slider morfologi wajah detail (jarak mata, bentuk hidung, rahang).
- Tidak menggunakan engine 3D real-time (`glTF`, Unity, Rive) maupun package SVG eksternal (`flutter_svg`).
- Tidak mengubah aturan bisnis prediksi siklus atau fitur kalender.

---

## 2. Batasan Global (Global Constraints)

- **SDK & Stack:** Flutter / Dart SDK `^3.13.5`, Riverpod (`flutter_riverpod`), Cloud Firestore, Material 3 (`CycleTheme.lightTheme` & `CycleTheme.darkTheme`).
- **Tanpa Dependency Baru:** Mesin `ClayAvatarPainter` menggunakan `dart:ui` dan Flutter `Canvas` murni.
- **Bahasa UI:** Seluruh label, tooltip, pesan sapaan, dan pesan galat berbahasa Indonesia yang hangat dan natural.
- **Aksesibilitas & Dark Mode:**
  - Seluruh warna interaktif mengikuti `CycleColors.adaptivePrimary(context)` dan `CycleColors.adaptiveAccent(context)` agar lulus kontras WCAG AA pada latar gelap `#160F1A` / `#24182B`.
  - Seluruh tombol pilihan dan swatch warna memiliki hit area minimal `44×44px`.
  - Animasi kedip mata & transisi otomatis berhenti saat `MediaQuery.disableAnimationsOf(context)` aktif atau di lingkungan widget test.
- **Kompatibilitas Mundur:** Profil lama yang hanya menyimpan `selectedMascot` & `partnerAvatar` tetap valid dan otomatis dipetakan ke `AvatarConfig` preset yang sesuai. Field lama tetap diperbarui bersamaan saat menyimpan dari Studio Avatar agar klien `v1.0.6` tetap berjalan tanpa error.

---

## 3. Model Domain & Katalog Personalisasi

### 3.1 File Baru: `lib/domain/avatar_config.dart`

```dart
enum AvatarGender { female, male }

enum AvatarSkinTone {
  porcelain,   // Cerah Porselen
  peachWarm,   // Peach Hangat
  honey,       // Madu Natural
  caramel,     // Karamel Manis
  mocha,       // Sawo Matang
}

enum AvatarHairStyle {
  // Wanita (6)
  bobWave,       // Bob Wave (Mika)
  longFlow,      // Panjang Lembut (Luna / Chloe)
  twinBraids,    // Kepang Dua (Sora)
  highPonytail,  // Kuncir Tinggi
  softCurtain,   // Curtain Bangs
  cuteBun,       // Cepol Imut
  // Pria (6)
  softBangs,     // Poni Lembut (Leo)
  fluffyCurly,   // Ikal Fluffy (Kai)
  neatPart,      // Belah Rapi (Raka)
  layeredShort,  // Layered Pendek
  beanieHair,    // Gaya Beanie (Bima)
  wavyMedium,    // Wavy Santai
}

enum AvatarHairColor {
  espresso,      // Hitam Kopi
  chestnut,      // Cokelat Hangat
  caramel,       // Karamel
  sunnyBlonde,   // Pirang Manis
  peachCoral,    // Peach Coral
  lilacPastel,   // Lilac Lembut
  midnightBlue,  // Biru Malam
  roseBrown,     // Rose Brown
}

enum AvatarOutfitStyle {
  knitSweater,   // Sweater Rajut
  casualTee,     // Kaos Kasual
  cozyHoodie,    // Hoodie Nyaman
  cardigan,      // Cardigan Hangat
  collaredShirt, // Kemeja Kerah
}

enum AvatarOutfitColor {
  blushRose,     // Blush Rose
  lavender,      // Lavender
  skyBlue,       // Biru Langit
  sageMint,      // Sage Mint
  butterCream,   // Krem Mentega
  charcoal,      // Abu Arang
  terracotta,    // Terracotta
  berryPink,     // Berry Pink
}

enum AvatarFaceDetail {
  none,          // Polos
  softBlush,     // Pipi Merona Halus
  rosyBlush,     // Pipi Merona Cerah
  cuteFreckles,  // Freckles Imut
  beautyMark,    // Tahi Lalat Manis
  lightStubble,  // Kumis & Jenggot Tipis (khusus opsi pria)
}

enum AvatarAccessory {
  none,          // Tanpa Aksesoris
  roundGlasses,  // Kacamata Bulat
  squareGlasses, // Kacamata Kotak
  hairRibbon,    // Pita Rambut
  beanieHat,     // Topi Beanie
  headband,      // Bando / Headphone
  tinyEarrings,  // Anting Kecil
}

enum AvatarBackdrop {
  blushPink,     // Blush Pink
  lilacDream,    // Lilac Dream
  peachSun,      // Peach Sun
  skyMist,       // Sky Mist
  sageCalm,      // Sage Calm
  midnightVelvet,// Midnight Velvet
}

enum MascotVoiceStyle {
  sweetRomantic, // Manja & Romantis (default)
  cheerfulBright,// Ceria & Semangat
  calmWarm,      // Kalem & Hangat
}
```

### 3.2 Kelas `AvatarConfig`
Kelas immutable dengan field:
- `AvatarGender gender`
- `String basePreset` (`MascotCharacter.name` untuk wanita, `PartnerAvatar.name` untuk pria)
- `AvatarSkinTone skinTone`
- `AvatarHairStyle hairStyle`
- `AvatarHairColor hairColor`
- `AvatarOutfitStyle outfitStyle`
- `AvatarOutfitColor outfitColor`
- `AvatarFaceDetail faceDetail`
- `AvatarAccessory accessory`
- `AvatarBackdrop backdrop`

**Factory & Utilitas Wajib:**
- `AvatarConfig.fromFemalePreset(MascotCharacter character)` — memetakan 4 preset wanita (`peachBob` → Mika, `lilacWave` → Luna, `sunnyBlonde` → Chloe, `twinBraids` → Sora).
- `AvatarConfig.fromMalePreset(PartnerAvatar avatar)` — memetakan 4 preset pria (`skyBangs` → Leo, `mochaCurly` → Kai, `glassesNeat` → Raka, `beanieChill` → Bima).
- `AvatarConfig.fromMap(Map<String, dynamic>? raw, {required AvatarGender gender, required AvatarConfig fallback})` — parsing defensif dengan fallback enum aman (tidak pernah throw pada nilai tidak dikenal).
- `Map<String, String> toMap()` — menghasilkan map flat 9 key string (`basePreset`, `skinTone`, `hairStyle`, `hairColor`, `outfitStyle`, `outfitColor`, `faceDetail`, `accessory`, `backdrop`).
- `AvatarConfig randomized(Random random)` — mengacak gaya rambut sesuai gender, warna rambut, pakaian, warna pakaian, detail wajah sesuai gender, aksesoris, dan latar.
- `AvatarConfig copyWith(...)`, `operator ==`, `hashCode`.

**Helper Couple Twinning (Pure Functions):**
- `AvatarConfig matchOutfitColorFrom(AvatarConfig other)` → menyamakan `outfitColor` dengan `other.outfitColor`.
- `AvatarConfig matchBackdropFrom(AvatarConfig other)` → menyamakan `backdrop` dengan `other.backdrop`.

### 3.3 Pembaruan `lib/domain/cycle_mascot.dart` & `lib/domain/cycle_profile.dart`
- `CycleMascotAdvisor.bubbleMessages(...)` menerima parameter opsional `String? customName` dan `MascotVoiceStyle voiceStyle = MascotVoiceStyle.sweetRomantic`.
  - Jika `customName` tidak kosong (setelah `trim()`), menggantikan `character.displayName` di kartu & kalimat sapaan.
  - Menyediakan variasi kalimat yang berbeda untuk `sweetRomantic`, `cheerfulBright`, dan `calmWarm` pada keempat `MascotMoodState` × (`isPartner: true/false`).
- `CycleProfile` menambah 4 field opsional:
  - `final AvatarConfig? femaleAvatarConfig;`
  - `final AvatarConfig? maleAvatarConfig;`
  - `final String mascotCustomName;` (default `''`)
  - `final MascotVoiceStyle mascotVoiceStyle;` (default `MascotVoiceStyle.sweetRomantic`)
- Getter resolusi aman pada `CycleProfile`:
  - `AvatarConfig get resolvedFemaleAvatar => femaleAvatarConfig ?? AvatarConfig.fromFemalePreset(selectedMascot);`
  - `AvatarConfig get resolvedMaleAvatar => maleAvatarConfig ?? AvatarConfig.fromMalePreset(partnerAvatar);`
  - `String get resolvedMascotName => mascotCustomName.trim().isNotEmpty ? mascotCustomName.trim() : selectedMascot.displayName;`

---

## 4. Skema Firestore, Security Rules & Repository

### 4.1 Dokumen `profiles/{profileId}`
Field opsional baru yang ditulis saat menyimpan dari Studio Avatar:
```json
{
  "selectedMascot": "peachBob",
  "partnerAvatar": "skyBangs",
  "femaleAvatarConfig": {
    "basePreset": "peachBob",
    "skinTone": "peachWarm",
    "hairStyle": "bobWave",
    "hairColor": "peachCoral",
    "outfitStyle": "knitSweater",
    "outfitColor": "lavender",
    "faceDetail": "softBlush",
    "accessory": "roundGlasses",
    "backdrop": "lilacDream"
  },
  "maleAvatarConfig": {
    "basePreset": "skyBangs",
    "skinTone": "peachWarm",
    "hairStyle": "softBangs",
    "hairColor": "midnightBlue",
    "outfitStyle": "cozyHoodie",
    "outfitColor": "lavender",
    "faceDetail": "none",
    "accessory": "none",
    "backdrop": "lilacDream"
  },
  "mascotCustomName": "Mochi",
  "mascotVoiceStyle": "sweetRomantic"
}
```

### 4.2 Pembaruan `firestore.rules`
1. Tambahkan helper `validAvatarConfigMap(cfg)` di blok `match /profiles/{profileId}`:
   - Memastikan `cfg == null || (cfg is map && cfg.keys().hasOnly(['basePreset', 'skinTone', 'hairStyle', 'hairColor', 'outfitStyle', 'outfitColor', 'faceDetail', 'accessory', 'backdrop']) && setiap nilai string panjang <= 32)`.
2. Tambahkan validasi di `validProfileFields(data)`:
   - `femaleAvatarConfig`: `validAvatarConfigMap(data.femaleAvatarConfig)`
   - `maleAvatarConfig`: `validAvatarConfigMap(data.maleAvatarConfig)`
   - `mascotCustomName`: `data.mascotCustomName == null || (data.mascotCustomName is string && data.mascotCustomName.size() <= 24)`
   - `mascotVoiceStyle`: `data.mascotVoiceStyle == null || (data.mascotVoiceStyle is string && data.mascotVoiceStyle in ['sweetRomantic', 'cheerfulBright', 'calmWarm'])`
3. Tambahkan 4 key baru tersebut ke allowlist `affectedKeys().hasOnly([...])` pada `allow update` anggota profil, sambil mempertahankan logika scoped `signalUpdatedAt == request.time`.
4. Tambahkan uji regresi di `firestore-tests/rules.test.mjs` untuk validasi update Studio Avatar (diterima untuk anggota, ditolak untuk key ilegal / nama > 24 karakter / non-anggota).

### 4.3 Pembaruan `lib/data/profile_repository.dart`
Tambahkan satu metode terpadu:
```dart
Future<void> updateAvatarStudio({
  required String profileId,
  required AvatarConfig femaleAvatar,
  required AvatarConfig maleAvatar,
  required String mascotCustomName,
  required MascotVoiceStyle mascotVoiceStyle,
})
```
Metode ini melakukan single atomic `update(...)` yang juga menyinkronkan `selectedMascot` (`femaleAvatar.basePreset`) dan `partnerAvatar` (`maleAvatar.basePreset`) untuk menjaga kompatibilitas klien lama.

---

## 5. Arsitektur Mesin Rendering 2.5D Soft-Clay

Seluruh file mesin ditempatkan di `lib/features/common/widgets/clay_avatar/`:

| File | Tanggung Jawab Tunggal |
| :--- | :--- |
| `clay_palette.dart` | Definisi `ClayColorRamp(base, highlight, shadow, rim)` untuk setiap `AvatarSkinTone`, `AvatarHairColor`, `AvatarOutfitColor`, dan `AvatarBackdrop` (adaptif Light & Dark Mode). |
| `hair_layers.dart` | Fungsi murni `drawBackHair(Canvas, Size, AvatarConfig, ClayColorRamp)` & `drawFrontHair(Canvas, Size, AvatarConfig, ClayColorRamp)` untuk 6 gaya wanita & 6 gaya pria, lengkap dengan *clay specular arc*. |
| `outfit_layers.dart` | Fungsi murni `drawOutfit(Canvas, Size, AvatarConfig, ClayColorRamp, ClayColorRamp skin)` untuk 5 model pakaian (garis rajut sweater, tali hoodie, kerah kemeja, kancing cardigan, kaos kasual) yang rapat di tepi bawah medali. |
| `expression_layers.dart` | Fungsi murni `drawFaceDetail(...)` & `drawExpression(Canvas, Size, {required AvatarGender, required MascotMoodState, required double blinkProgress})` — 4 ekspresi wanita otomatis sesuai siklus + ekspresi ramah pria + animasi kedip mata lembut. |
| `accessory_layers.dart` | Fungsi murni `drawAccessory(Canvas, Size, AvatarConfig, ClayColorRamp hairRamp)` untuk 6 aksesoris aktif (kacamata bulat/kotak dengan kilau lensa, pita rambut, beanie rajut, bando/headphone, anting kecil). |
| `clay_avatar_painter.dart` | `CustomPainter` yang mengeksekusi 8 layer berurutan pada koordinat proporsional `0..1` + *ambient drop shadow* di bawah dagu & poni; `shouldRepaint` membandingkan `config`, `mood`, `blinkProgress`, dan `isDark`. |
| `clay_avatar_view.dart` | Widget `ClayAvatarView` (StatefulWidget opsional animasi kedip mata setiap 3.8–5.2 detik) dibungkus `RepaintBoundary`, `ClipOval`, border ring konsentris (`foregroundDecoration`), dan badge mood opsional di pojok kanan bawah (`right: -2, bottom: -2`). |

### Urutan Layer `ClayAvatarPainter`
1. **Latar Medali:** Radial gradient 3-stop sesuai `AvatarBackdrop` + vignette halus agar karakter menonjol di Light maupun Dark Mode.
2. **Rambut Belakang:** Volume rambut di belakang bahu/telinga (misal *longFlow*, *twinBraids*, *highPonytail*, *cuteBun*).
3. **Leher, Bahu & Pakaian:** Proporsi bahu menyentuh tepi bawah medali (`y = 0.72..1.05`) sehingga tidak pernah terlihat melayang atau terpotong janggal; bayangan elips halus di leher bawah dagu.
4. **Kepala & Telinga:** Oval lembut dengan *radial subsurface highlight* di kening/pipi serta telinga kiri-kanan dengan shadow bagian dalam.
5. **Detail Wajah Ringan:** Rona pipi (*soft/rosy blush*), *freckles* 3 titik per pipi, *beauty mark*, atau *light stubble* pria.
6. **Ekspresi & Mata:** Mata clay berdimensi (iris gradien + 2 titik kilau putih + kelopak mengikuti `blinkProgress`), alis ekspresif, hidung titik/lengkung lembut, dan mulut sesuai `MascotMoodState`.
7. **Rambut Depan & Poni:** Bayangan poni lembut di dahi + rambut depan + *specular clay sheen*.
8. **Aksesoris:** Digambar di atas poni/telinga agar tidak terpotong (kecuali `tinyEarrings` yang sejajar lobus telinga).

---

## 6. Desain UX "Studio Avatar" & Integrasi Layar

### 6.1 File Baru: `lib/features/avatar_studio/`
- `avatar_studio_screen.dart` — Halaman penuh dengan state lokal draft (`_femaleDraft`, `_maleDraft`, `_activeGender`, `_previewMood`, `_customNameController`, `_voiceStyle`, `_hasChanges`, `_isSaving`).
- `widgets/studio_preview_stage.dart` — Stage atas sticky:
  - Toggle pill **Avatar Wanita** ↔ **Avatar Pria**.
  - Medali `ClayAvatarView` ukuran `148px` dengan animasi `AnimatedScale` ringan saat item berubah.
  - Khusus tab Wanita: 4 chip interaktif untuk menguji ekspresi fase (**🧸 Istirahat · ✨ Ceria · 💖 Berbinar · 🍫 Manja**).
  - Tombol pil **Couple Twinning 💕** membuka bottom sheet mini dengan 2 tombol instan: *"Samakan Warna Baju Pasangan"* & *"Samakan Tema Latar Medali"*.
- `widgets/studio_category_panel.dart` — Tab kategori horizontal (`Preset`, `Kulit`, `Rambut`, `Pakaian`, `Wajah`, `Aksesoris`, `Latar`, `Sapaan`) + grid opsi (`ChoiceTile` / `ColorSwatchCircle`, minimal `44×44px`).
  - Tab **Sapaan** hanya tampil di mode Wanita (atau menampilkan catatan bahwa sapaan berlaku untuk maskot pendamping di Beranda): input *Nama Panggilan Maskot* (maks. 24 karakter, opsional) + 3 kartu pilih `MascotVoiceStyle` disertai 1 baris pratinjau kalimat langsung!

### 6.2 Titik Masuk & Penggantian Widget Lintas Aplikasi
1. **`MascotCompanionCard` (`lib/features/home/widgets/mascot_companion_card.dart`):**
   - Menampilkan `ClayAvatarView` menggunakan `profile.resolvedFemaleAvatar` + `moodState`.
   - Judul pill menampilkan `profile.resolvedMascotName • ${moodState.statusLabel}`.
   - Tombol **Kustomisasi** (key `changeMascotButton`) membuka `AvatarStudioScreen(initialGender: AvatarGender.female)`.
2. **`LoveHeaderBadge` (`lib/features/couple/widgets/love_header_badge.dart`):**
   - Menampilkan `ClayAvatarView` (`size: 54`) untuk pemilik (`resolvedFemaleAvatar`) dan pasangan (`resolvedMaleAvatar`).
   - Mengetuk avatar langsung membuka `AvatarStudioScreen` pada gender avatar yang diketuk.
3. **`LoveTimelineCard` (`lib/features/couple/widgets/love_timeline_card.dart`):**
   - Menampilkan `ClayAvatarView` (`size: 36`, `enableBlink: false`) sesuai pengirim pesan.
4. **`SettingsScreen` (`lib/features/settings/settings_screen.dart`):**
   - Menambahkan baris **Studio Avatar Pasangan** dengan preview ganda mini (`ClayAvatarView` `size: 32`) yang membuka `AvatarStudioScreen`.
5. **`CoupleProfileEditDialog` (`lib/features/couple/widgets/couple_profile_edit_dialog.dart`):**
   - Tetap fokus pada pengeditan Nama Pemilik, Nama Pasangan, & Tanggal Jadian, dilengkapi kartu pintas *"Atur Gaya Avatar di Studio →"* (menghindari duplikasi picker mini).
6. **Pembersihan Aset Lama:**
   - Setelah seluruh layar & test terverifikasi menggunakan `ClayAvatarView`, `lib/features/common/widgets/avatar_3d_view.dart` dan direktori `assets/avatars/` (20 file `.webp`, ~0,48 MB) dihapus bersih beserta deklarasinya di `pubspec.yaml` dan `test/domain/avatar_assets_integrity_test.dart` diganti dengan `test/domain/avatar_config_test.dart`.

---

## 7. Strategi Error Handling, Pengujian & Gerbang Visual

1. **Penanganan Error & Offline:**
   - Saat menekan **Simpan**, tombol menampilkan loading indicator dan mencegah ketukan ganda (`_isSaving`).
   - Jika gagal menulis ke Firestore (offline / timeout / rules), tampilkan `SnackBar` pesan ramah dari `appErrorMessage(e)` dan **pertahankan seluruh draft di layar** agar pengguna tidak kehilangan hasil kustomisasi.
   - Jika pengguna menekan tombol kembali saat `_hasChanges == true`, tampilkan dialog konfirmasi (*"Buang Perubahan?"* / *"Lanjut Edit"*).
2. **Pengujian Otomatis (TDD):**
   - **Unit Tests (`test/domain/avatar_config_test.dart`):** Semua 8 preset, serialisasi `toMap`/`fromMap`, fallback nilai rusak/null, `randomized`, `matchOutfitColorFrom`, `matchBackdropFrom`, `CycleProfile.resolvedFemaleAvatar/MaleAvatar/MascotName`, serta 3 `MascotVoiceStyle` di `CycleMascotAdvisor`.
   - **Repository Tests (`test/data/profile_repository_test.dart`):** Verifikasi `updateAvatarStudio` menulis `femaleAvatarConfig`, `maleAvatarConfig`, `mascotCustomName`, `mascotVoiceStyle`, plus menjaga sinkronisasi `selectedMascot` & `partnerAvatar`.
   - **Widget Tests (`test/features/clay_avatar_view_test.dart`, `test/features/avatar_studio_screen_test.dart`):** Render semua 8 preset × Light/Dark Mode × 4 mood tanpa exception, interaksi Studio (switch gender, pilih rambut/warna/baju/aksesoris, Couple Twinning, Acak, Reset, Simpan, guard unsaved changes), dan uji viewport sempit `320×640`.
   - **Firestore Rules Tests (`firestore-tests/rules.test.mjs`):** Validasi schema baru & regresi `signalUpdatedAt`.
3. **Gerbang Verifikasi Visual Wajib (Before Release):**
   - Menjalankan widget golden generator test untuk merender lembar PNG resolusi tinggi berisi **seluruh 8 preset + 4 variasi kustom + 4 ekspresi siklus di Light Mode dan Dark Mode**, lalu meninjau gambar hasil render secara visual bersama pengguna sebelum membangun & merilis APK.
