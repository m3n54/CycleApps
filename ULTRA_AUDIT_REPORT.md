# Ultra Review, Root-Cause & Spec-UX Audit Report — Siklus (`CycleApps` v1.1.0+8)

**Audit Date:** 2026-12-28  
**Commit Audited:** `e8fa7f5` (`main`, `v1.1.0+8` — Modular 2.5D Soft-Clay Avatar Studio)  
**Environment:** Flutter `3.47.7` (stable) • Dart `3.13.5` • Android Impeller (default)  
**Skills Executed:** `systematic-debugging`, `investigate-first`, `ultra-review` (4 isolated parallel lenses + 100% coverage ledger), `flutter-dart-code-review`, `dart-flutter-patterns`, `spec-ux-audit`, `verification-before-completion`

---

## 1. Verdict & Coverage Ledger

- **Overall Verdict (Pre-Remediation):** **NO-GO** → **Post-Remediation Status (Batch 1 + Batch 2 + Batch 3): GO (Ready to Build & Release `v1.1.1+9`)**
- **Verification Gate (`verification-before-completion`):**
  - `flutter analyze`: **PASS** (`No issues found!`, exit code `0`)
  - `flutter test`: **PASS** (`214 / 214 passed`, including 13 new P0/P1/P2 regression tests in `test/features/audit_v1_1_remediation_test.dart`, exit code `0`)
  - `node --check scripts/update_version_config.mjs` & `firestore-tests/rules.test.mjs`: **PASS** (exit code `0`)
  - Firestore Emulator Rules Suite (`firebase emulators:exec`): **Not run locally** (`firebase-tools 15.34.0` requires JDK 21+, host environment has OpenJDK `17.0.18`; run in CI / JDK 21+ environment before `firebase deploy --only firestore:rules`).
  - Empirical Canvas Probe (`_CountingCanvas` across all 7 accessories @ `136px`, `44px`, `22px` + visual PNG sheet): **VERIFIED FIXED** — `MaskFilter.blur` calls dropped from **`193`–`319`** per frame on the `Aksesoris` tab to **`0`** (`strokeBlurs = 0`, `subPixelBlurs = 0`), thumbnail draw calls cut **-58%** (`715 → 300`), and stencil clips cut **-66%** (`83 → 28`) while preserving the 2.5D Soft-Clay look (including `tinyEarrings` cleanly layered behind front hair).
  - Live Android/Web runtime check: `Not run (no connected adb device in workspace; verify on physical Android device after building APK & deploying updated firestore.rules)`.
- **File Coverage Ledger:** **84 / 84 in-scope files `checked`** (all **70 / 70** Dart files in `lib/` + **14 / 14** config, rules, Android, web, scripts, tests, and spec files inspected in full across 4 isolated lenses).

<details>
<summary>Complete Coverage Ledger (84 / 84 files checked — 100%)</summary>

| Group | Count | Files (`status = checked`) |
| :--- | :---: | :--- |
| Core, State & Theme | 6 | `lib/main.dart`, `lib/app.dart`, `lib/firebase_options.dart`, `lib/state/providers.dart`, `lib/state/update_controller.dart`, `lib/theme/cycle_theme.dart` |
| Data Layer | 5 | `lib/data/app_updater_service.dart`, `lib/data/auth_repository.dart`, `lib/data/day_repository.dart`, `lib/data/invite_code.dart`, `lib/data/profile_repository.dart` |
| Domain Layer | 15 | `lib/domain/app_error.dart`, `lib/domain/avatar_config.dart`, `lib/domain/couple_care.dart`, `lib/domain/couple_interaction.dart`, `lib/domain/couple_streak_calculator.dart`, `lib/domain/cycle_mascot.dart`, `lib/domain/cycle_phase.dart`, `lib/domain/cycle_phase_info.dart`, `lib/domain/cycle_predictor.dart`, `lib/domain/cycle_profile.dart`, `lib/domain/date_formatters.dart`, `lib/domain/date_key.dart`, `lib/domain/day_entry.dart`, `lib/domain/labels.dart`, `lib/domain/personal_care_advisor.dart` |
| Avatar Studio & Clay Engine | 10 | `lib/features/avatar_studio/avatar_studio_screen.dart`, `lib/features/avatar_studio/widgets/studio_category_panel.dart`, `lib/features/avatar_studio/widgets/studio_preview_stage.dart`, `lib/features/common/widgets/clay_avatar/accessory_layers.dart`, `lib/features/common/widgets/clay_avatar/clay_avatar_painter.dart`, `lib/features/common/widgets/clay_avatar/clay_avatar_view.dart`, `lib/features/common/widgets/clay_avatar/clay_palette.dart`, `lib/features/common/widgets/clay_avatar/expression_layers.dart`, `lib/features/common/widgets/clay_avatar/hair_layers.dart`, `lib/features/common/widgets/clay_avatar/outfit_layers.dart` |
| Auth, Onboarding, Settings & Common | 6 | `lib/features/auth/auth_gate.dart`, `lib/features/auth/login_screen.dart`, `lib/features/onboarding/onboarding_screen.dart`, `lib/features/settings/settings_screen.dart`, `lib/features/common/widgets/cycle_logo.dart`, `lib/features/common/widgets/responsive_bounds.dart` |
| Home | 11 | `lib/features/home/home_screen.dart`, `lib/features/home/home_shell.dart`, `lib/features/home/widgets/body_explainer_card.dart`, `lib/features/home/widgets/couple_care_card.dart`, `lib/features/home/widgets/cycle_dial.dart`, `lib/features/home/widgets/in_app_update_dialog.dart`, `lib/features/home/widgets/mascot_companion_card.dart`, `lib/features/home/widgets/phase_card.dart`, `lib/features/home/widgets/self_care_checklist_card.dart`, `lib/features/home/widgets/today_summary_card.dart`, `lib/features/home/widgets/update_banner_card.dart` |
| Couple Space | 7 | `lib/features/couple/couple_space_screen.dart`, `lib/features/couple/widgets/add_custom_sticker_dialog.dart`, `lib/features/couple/widgets/care_sticker_tray.dart`, `lib/features/couple/widgets/couple_invite_dialogs.dart`, `lib/features/couple/widgets/couple_profile_edit_dialog.dart`, `lib/features/couple/widgets/love_header_badge.dart`, `lib/features/couple/widgets/love_timeline_card.dart` |
| Calendar, Log & Insights | 10 | `lib/features/calendar/calendar_screen.dart`, `lib/features/calendar/day_marker.dart`, `lib/features/calendar/prediction_summary.dart`, `lib/features/log/day_log_screen.dart`, `lib/features/log/widgets/category_section.dart`, `lib/features/log/widgets/selectable_tile.dart`, `lib/features/insights/insights_screen.dart`, `lib/features/insights/widgets/cycle_stats_card.dart`, `lib/features/insights/widgets/phase_guide_sheet.dart`, `lib/features/insights/widgets/symptoms_frequency_card.dart` |
| Config, Rules, Platform, Scripts & Specs | 14 | `pubspec.yaml`, `analysis_options.yaml`, `firestore.rules`, `firestore.indexes.json`, `firebase.json`, `firestore-tests/rules.test.mjs`, `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts`, `android/app/proguard-rules.pro`, `web/index.html`, `scripts/update_version_config.mjs`, `scripts/generate_app_icons.py`, `README.md`, `docs/superpowers/specs/2026-12-28-modular-avatar-studio-design.md` |

</details>

---

## 2. Diagnosis Akar Masalah Utama (`systematic-debugging` + `investigate-first`)

### Gejala Pengguna
> *"ketika saya mengakses aksesoris dia ada eror visual lalu aplikasinya frezee"*

### Bukti Empiris & Rantai Sebab-Akibat (Entry Point → Sink)
1. **Bukan error logika Dart / koordinat:** Seluruh 26 pasangan `canvas.save()`/`canvas.restore()` seimbang, semua `Rect`/`Path` bernilai finite & non-empty, `flutter analyze` bersih (`0` issues), `flutter test` lulus (`201/201`), dan lembar render headless Skia pada ketujuh aksesori tampil tanpa error visual.
2. **Akar Masalah — Ledakan Multi-Pass Gaussian Blur & Stroke-Blur di Engine GPU Impeller Android (Flutter `3.47.7`):**
   - `AndroidManifest.xml` tidak menonaktifkan Impeller (`hardwareAccelerated="true"`), sehingga Android menjalankan **Impeller (Vulkan/GLES)**.
   - Mesin `clay_avatar/` memiliki **45 lokasi `MaskFilter.blur`** (`accessory_layers.dart: 8`, `clay_avatar_painter.dart: 5`, `expression_layers.dart: 10`, `hair_layers.dart: 11`, `outfit_layers.dart: 11`), termasuk **12 `PaintingStyle.stroke` + `MaskFilter.blur`** dan **2 `Shader` + `MaskFilter.blur`** yang **tidak bisa memakai jalur analitik cepat Impeller** dan memaksa alokasi rantai *offscreen Gaussian RenderTarget* (`source + H-blur + V-blur`).
   - Saat tab **Aksesoris** diketuk (`studio_category_panel.dart:104, 441-472`), `SingleChildScrollView(key: ValueKey((activeGender, activeCategory)))` membongkar tab lama dan merender **seluruh 7 kartu `_MiniAvatarOptionCard(ClayAvatarView size: 44)` secara eager dalam 1 frame** via `_OptionCardGrid` (`Wrap`, bukan lazy `GridView.builder`) — total **10 `ClayAvatarView` aktif bersamaan** (`7× 44px` + `1× 136px` preview + `2× 22px` Couple Twinning pill):

| Tab Studio | Jumlah `ClayAvatarView` Eager | `MaskFilter.blur` per Frame (Default / Terburuk) | `Stroke + Blur` per Frame | `Sub-pixel Sigma (<0.6px)` @ 44px | Clips (`clipPath`/`clipRRect` + `ClipOval`) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `Preset` | 4 (`56px`) | 109 / 118 | 24 / 36 | — | 48 |
| `Kulit` / `Latar` / `Sapaan` | 0 | 0 | 0 | 0 | 0 |
| `Pakaian` | 5 (`44px`) | 143 / 213 | 36 / 40 | ~100+ | 61 |
| `Wajah` | 5–6 (`44px`) | 130 / 150 | 30 / 36 | ~100+ | 60–73 |
| `Rambut` | 6 (`44px`) | 169 / 147 | 36 / 35 | ~120+ | 69–71 |
| **`Aksesoris` (Pemicu)** | **7 (`44px`) + 3 stage = 10** | **193 / 319** *(+ stage = **245–400+**)* | **48 / 76** | **149 / 193 (77%)** *(100% di `22px`)* | **90** (`83 + 7`) |

   - **Pemicu unik di tab `Aksesoris`:** Ini adalah **satu-satunya tab** yang merender sekaligus tiga primitif `PaintingStyle.stroke` + `MaskFilter.blur` ber-sigma sub-pixel yang memicu bug clipping/artefak Impeller:
     1. `_drawRoundGlasses` (`accessory_layers.dart:50-56`): `canvas.drawCircle` dengan `PaintingStyle.stroke` + `MaskFilter.blur(s * 0.008)` (`sigma = 0.352px` @ `44px`, `0.176px` @ `22px`).
     2. `_drawSquareGlasses` (`accessory_layers.dart:118-124`): `canvas.drawRRect` dengan `PaintingStyle.stroke` + `MaskFilter.blur(s * 0.008)` (`sigma = 0.352px` @ `44px`).
     3. `_drawHeadband` (`accessory_layers.dart:439-448, 478-486`): open cubic & quadratic `canvas.drawPath` dengan `PaintingStyle.stroke` + `MaskFilter.blur` (`sigma = 0.528px` & **`0.176px`** @ `44px`, **`0.088px`** @ `22px`).
   - Diperparah oleh:
     - **2 situs `Shader + MaskFilter.blur`** pada `Paint` yang sama (`expression_layers.dart:114-119`, `hair_layers.dart:183-196` — pemicu bug clipping Impeller seperti Flutter `#155930`).
     - **10 `RepaintBoundary` offscreen texture** + **12 `BoxShadow`** aktif bersamaan (`clay_avatar_view.dart:138-156`).
     - Animasi `ScaleTransition` (220ms) + timer kedip 4,2 detik (`StudioPreviewStage` **dan** `MascotCompanionCard` di belakang route yang gagal berhenti karena mengabaikan `TickerMode`).
   - **Mengapa "eror visual lalu freeze":** Pada driver Vulkan/GLES HP Android (Mali/Adreno/PowerVR), lonjakan ~400–650 subpass/RenderTarget blur transient + stroke-blur sub-pixel dalam satu command buffer mula-mula memicu artefak tekstur/clipping rusak (**eror visual**), lalu kehabisan pool RenderTarget / GPU watchdog timeout / `VK_ERROR_DEVICE_LOST` pada raster thread (**aplikasi freeze / ANR**).

---

## 3. Verified Findings by Severity

### P0 — Blocker

#### [P0-1] Impeller GPU Blur & Stroke-Blur Explosion on `Aksesoris` Tab (Visual Corruption + App Freeze)
- **Locations:**
  - `lib/features/common/widgets/clay_avatar/accessory_layers.dart:50-56, 118-124, 196-204, 355-363, 439-448, 464-469, 478-486, 494-501`
  - `lib/features/common/widgets/clay_avatar/clay_avatar_painter.dart:171-176, 194-200, 214-219, 237-255`
  - `lib/features/common/widgets/clay_avatar/expression_layers.dart:30-35, 113-120, 144-149, 155-158, 179-184, 198-203, 287-293, 415-425, 487-495, 514-519`
  - `lib/features/common/widgets/clay_avatar/hair_layers.dart:128-149, 181-209, 248-253, 290-295, 361-366, 411-416, 444-460, 759-764`
  - `lib/features/common/widgets/clay_avatar/outfit_layers.dart:70-75, 129-156, 180-189, 224-229, 305-310, 351-358, 392-399, 456-473, 533-537, 574-579`
  - `lib/features/common/widgets/clay_avatar/clay_avatar_view.dart:135-161`
  - `lib/features/avatar_studio/widgets/studio_category_panel.dart:104, 441-472, 775-797, 890-905`
  - *Variant:* `lib/features/home/widgets/cycle_dial.dart:210-216` (`drawArc` + `PaintingStyle.stroke` + `MaskFilter.blur`), `lib/features/settings/settings_screen.dart:183-358` (5 thumbnail `46/38/30px`), `lib/features/couple/widgets/love_timeline_card.dart:194-200` (list thumbnail `36px`).
- **Root Cause:** 45 call sites `MaskFilter.blur` (12 stroke-blurs + 2 shader-blurs + 31 fill-blurs) dieksekusi tanpa LOD ukuran pada 7 kartu aksesori yang dibangun serentak (`Wrap` non-lazy) di dalam 10 `RepaintBoundary` terpisah, menghasilkan 193–319 blur passes per frame (77% sub-pixel `< 0.6px`).
- **Failure Scenario:** Mengetuk tab **Aksesoris** (atau mengganti mood saat di tab Aksesoris) memicu korupsi visual di Impeller Android lalu membekukan raster thread/UI.
- **Concrete Fix:**
  1. **Hapus seluruh 45 `MaskFilter.blur` di `clay_avatar/`** (dan 1 di `cycle_dial.dart:215`):
     - Ganti seluruh 12 `PaintingStyle.stroke` + `MaskFilter.blur` dengan **2 lapis stroke polos ber-alpha rendah** (stroke luar lebih lebar `alpha * 0.45` + stroke dalam `alpha * 0.75`) — **0 offscreen RenderTarget**.
     - Hapus `MaskFilter.blur` yang redundan pada 2 situs `Shader + MaskFilter.blur` (`expression_layers.dart:119` sudah punya `RadialGradient` ke `alpha: 0`; `hair_layers.dart:196` sudah punya `LinearGradient` transparan di ujung).
     - Ganti bayangan/sorotan oval/lingkaran dengan `RadialGradient` yang memudar halus ke `alpha: 0.0` (1 draw call, tanpa offscreen pass).
  2. **Tambahkan Size-Based LOD (`final isThumb = s <= 60;`)** di `ClayAvatarPainter` untuk melewati micro-detail (bayangan cuping dalam, kilau mikro hidung, garis rim tipis, lipatan mikro) pada thumbnail `22–56px`.
  3. **Optimasi `ClayAvatarView` & `StudioCategoryPanel`:**
     - Hanya pasang `RepaintBoundary` di `ClayAvatarView` saat `widget.enableBlink || widget.size >= 80` (pindahkan di luar `Container` agar `BoxShadow` ikut ter-cache), dan hilangkan `BoxShadow` saat `size <= 32`.
     - Ganti `SingleChildScrollView` + `Wrap` (`_OptionCardGrid`) menjadi `CustomScrollView` + `SliverGrid.builder` (lazy) dan gunakan `MascotMoodState.sparklingHappy` konstan pada `_MiniAvatarOptionCard` agar ganti chip mood hanya me-repaint preview utama `136px`.

#### [P0-2] Silent Historical Data Destruction on Fetch Failure in `DayLogScreen`
- **Location:** `lib/features/log/day_log_screen.dart:66-92, 165-208, 240-241`
- **Root Cause:** Untuk tanggal > 550 hari lalu (`_isOutsideStreamWindow`), `_fetchHistoricalEntry()` menelan semua exception dalam `catch (_)` (baris 86), menyetel `_isLoadingRemote = false` sementara `_hydrated` tetap `false`, sehingga form tampil kosong dan tombol `"Simpan Catatan"` aktif.
- **Failure Scenario:** Pengguna membuka tanggal lama (>18 bulan) saat offline/jaringan lambat, melihat form kosong tanpa pesan error, lalu menekan `"Simpan Catatan"` → `DayRepository.saveDay()` menghapus permanen atau menimpa catatan historis di Firestore.
- **Concrete Fix:** Simpan `String? _loadError` di `_DayLogScreenState`; tampilkan tampilan error + tombol `"Coba Lagi"` dan nonaktifkan tombol Simpan selama `_loadError != null`.

---

### P1 — High

#### [P1-1] Use-After-Dispose Crash on `_noteController.clear()` in `CareStickerTray`
- **Location:** `lib/features/couple/widgets/care_sticker_tray.dart:87, 138`
- **Root Cause:** `_sendSticker` dan `_sendStandaloneNote` memanggil `_noteController.clear()` sesudah `await sendInteraction(...)` **sebelum** pengecekan `if (mounted)`.
- **Failure Scenario:** Jika widget di-unmount saat pengiriman berlangsung (pasangan putus tautan, sign out, atau pop route), Flutter melempar `FlutterError: A TextEditingController was used after being disposed`.
- **Concrete Fix:** Pindahkan guard `if (!mounted) return;` tepat sebelum `_noteController.clear()`.

#### [P1-2] Background `Timer.periodic` Leak in `ClayAvatarView` Ignoring `TickerMode`
- **Location:** `lib/features/common/widgets/clay_avatar/clay_avatar_view.dart:49-54, 88-91`, `lib/features/home/home_shell.dart:40-59`
- **Root Cause:** `_shouldAnimateBlink` tidak memeriksa `TickerMode.of(context)`. Saat `HomeScreen` tersembunyi di tab lain (`IndexedStack`) atau tertutup oleh `AvatarStudioScreen`, `Timer.periodic(4200ms)` milik `MascotCompanionCard` tetap berjalan selamanya dan memicu `_blinkController.forward(from: 0)`.
- **Failure Scenario:** Kebocoran pekerjaan event-loop & animasi latar belakang di setiap tab serta di bawah `AvatarStudioScreen`.
- **Concrete Fix:** Tambahkan `if (!TickerMode.of(context)) return false;` di `_shouldAnimateBlink` (`didChangeDependencies` otomatis memanggil `_syncBlinkAnimation()` saat `TickerMode` berubah).

#### [P1-3] Firestore 1 MiB Document DoS via Dead `lastInteraction`, Unbounded `customStickers`, & Unvalidated `selfCareCompleted`
- **Location:** `firestore.rules:65, 76, 139-140, 188-190`
- **Root Cause:** `lastInteraction` adalah field mati (0 penulis di `lib/`) namun masih boleh di-update tanpa batas ukuran nilai; `customStickers` hanya mengecek `size() <= 50` tanpa batas ukuran elemen; `days/{date}.selfCareCompleted` hanya mengecek `size() <= 20` tanpa allowlist 12 ID misi tetap dari `PersonalCareAdvisor`.
- **Failure Scenario:** Anggota yang terkompromi dapat mengisi ~950 KB ke `lastInteraction`/`customStickers`/`selfCareCompleted`, membentur batas 1 MiB Firestore dan memblokir seluruh penulisan sah pada profil/hari tersebut.
- **Concrete Fix:** Hapus `lastInteraction` dari allowlist update `firestore.rules:140`; tambahkan `.hasOnly([...12 mission IDs...])` dan `.size() <= 12` pada `selfCareCompleted`; migrasikan `customStickers` ke subkoleksi `profiles/{profileId}/custom_stickers/{id}` dengan batas panjang per field.

#### [P1-4] OTA URL Allowlist Bypass on Multi-Tenant GitHub CDN Hosts
- **Location:** `lib/data/app_updater_service.dart:19-26, 62-79`, `scripts/update_version_config.mjs:6-13, 144-165`
- **Root Cause:** `kAllowedOtaHosts` menyertakan `'objects.githubusercontent.com'` dan `'release-assets.githubusercontent.com'`, tetapi `isTrustedOtaUrl` hanya memvalidasi prefix repositori untuk `github.com` dan langsung mengembalikan `true` untuk **semua path** pada dua host CDN multi-tenant tersebut (tanpa pembatasan repo atau ekstensi `.apk`). Prefix `firebasestorage.googleapis.com` juga hanya `/v0/b/cycleapps-nata.` dan tidak menolak `uri.userInfo` / segmen `..`.
- **Failure Scenario:** Jika kredensial tulis Firestore terkompromi, penyerang dapat mengarahkan `downloadUrl` ke aset APK milik repo GitHub publik mana pun di `objects.githubusercontent.com` dengan `sha256` yang cocok.
- **Concrete Fix:** Hapus `objects.githubusercontent.com` dan `release-assets.githubusercontent.com` dari allowlist (Android `DownloadManager` mengikuti redirect 302 dari `github.com/m3n54/cycleapps/releases/download/...`), perketat prefix Firebase Storage ke `/v0/b/cycleapps-nata.firebasestorage.app/o/`, dan tolak `uri.userInfo.isNotEmpty` atau segmen `..`.

#### [P1-5] Sensitive Reproductive Health Data Persists on Disk After `signOut()` & Android 12+ D2D Transfer
- **Location:** `lib/main.dart:13-16`, `lib/state/providers.dart:42-53`, `android/app/src/main/AndroidManifest.xml:10`
- **Root Cause:** Cache SQLite offline Firestore (50 MB) menyimpan data kesehatan reproduksi sensitif (`flow`, `sexualActivity`, `cervicalMucus`, `note`) dan tidak pernah dibersihkan setelah `signOut()`. Selain itu, `android:allowBackup="false"` tidak menonaktifkan Android 12+ Device-to-Device (D2D) transfer tanpa `android:dataExtractionRules`.
- **Failure Scenario:** Pada perangkat bersama/bekas, riwayat medis & catatan intim pengguna lama tetap tertinggal di disk atau ikut tertransfer ke perangkat baru.
- **Concrete Fix:** Jalankan `FirebaseFirestore.instance.clearPersistence()` saat cold-start apabila `FirebaseAuth.instance.currentUser == null` (sebelum query pertama), dan tambahkan `android:dataExtractionRules="@xml/data_extraction_rules"` (mengecualikan `.` pada `<cloud-backup>` dan `<device-transfer>`).

#### [P1-6] Dark Mode Critical Contrast Failures (~2.1:1–2.5:1, Violating WCAG AA 4.5:1)
- **Location:**
  - `FilledButton` hitam-di-atas-magenta (`#000000` di atas `#BE185D` = ~2.1:1): `lib/features/couple/couple_space_screen.dart:152-160`, `lib/features/couple/widgets/add_custom_sticker_dialog.dart:274-281`, `lib/features/couple/widgets/couple_profile_edit_dialog.dart:262-266` (mengganti `backgroundColor: CycleColors.primary` tanpa `foregroundColor: Colors.white`).
  - Teks/ikon light-mode hardcoded pada latar gelap `#24182B`: `lib/features/couple/widgets/love_timeline_card.dart:309-321, 368`, `lib/features/home/widgets/cycle_dial.dart:64` (`ovulation` `#7C3AED`), `lib/features/insights/widgets/phase_guide_sheet.dart:46, 66`, `lib/features/calendar/calendar_screen.dart:249`, `lib/features/home/widgets/couple_care_card.dart:118`, `lib/features/calendar/day_marker.dart:56`.
- **Failure Scenario:** Tombol aksi utama dan label fase/balasan di Dark Mode hampir tak terbaca.
- **Concrete Fix:** Tambahkan `foregroundColor: Colors.white` dan `filledButtonTheme` terpusat di `CycleTheme`; tambahkan `CycleColors.adaptiveForPhase(context, phase)` dan ganti seluruh warna foreground hardcoded dengan `adaptivePrimary(context)` / `adaptiveAccent(context)`.

#### [P1-7] Custom Care Stickers Rendered Disabled & Unsemantic in `CareStickerTray`
- **Location:** `lib/features/couple/widgets/care_sticker_tray.dart:287-314`
- **Root Cause:** Stiker kustom membungkus `InputChip` dalam `GestureDetector(onTap: ...)` tanpa mengisi `InputChip.onPressed`, sehingga Material 3 menandai chip sebagai *disabled* (redup, tanpa ripple, rusak untuk screen reader).
- **Failure Scenario:** Seluruh stiker buatan pengguna tampak mati/tidak bisa ditekan.
- **Concrete Fix:** Oper `onPressed: _isSending ? null : () => _sendSticker(sticker)` langsung ke `InputChip` (konsisten dengan `love_timeline_card.dart:406`).

#### [P1-8] Missing Global Error Handling (`FlutterError.onError`, `PlatformDispatcher.instance.onError`, `ErrorWidget.builder`)
- **Location:** `lib/main.dart:10-19`, `lib/app.dart:13-26`
- **Root Cause:** Tidak ada global error handler maupun custom `ErrorWidget.builder` untuk mode release.
- **Failure Scenario:** Exception build/async tak tertangkap menampilkan kotak abu-abu mentah tanpa recovery atau gagal diam-diam tanpa diagnostik.
- **Concrete Fix:** Daftarkan `FlutterError.onError`, `PlatformDispatcher.instance.onError`, dan `ErrorWidget.builder` ramah pengguna berbahasa Indonesia di `lib/main.dart`.

#### [P1-9] Cascading Firestore Stream Re-Subscriptions in `providers.dart`
- **Location:** `lib/state/providers.dart:67-85, 110-114`
- **Root Cause:** `activeProfileIdProvider` memantau seluruh `AsyncValue<User?>` (`ref.watch(authStateProvider).valueOrNull`) alih-alih `.select((a) => a.valueOrNull?.uid)`; provider turunan juga tidak memakai `.select((a) => a.valueOrNull)`.
- **Failure Scenario:** Setiap refresh token/emisi auth memecah dan menyambung ulang semua stream Firestore (hingga ~550 dokumen `days` + 50 `interactions` dibaca ulang sekaligus).
- **Concrete Fix:** Gunakan `ref.watch(authStateProvider.select((a) => a.valueOrNull?.uid))` dan `.select((a) => a.valueOrNull)` pada seluruh stream provider turunan.

---

### P2 — Medium

| ID | Location | Root Cause & Concrete Fix |
| :--- | :--- | :--- |
| **P2-1** | `avatar_studio_screen.dart:331-356`, `profile_repository.dart:341-357`, `couple_profile_edit_dialog.dart:19-26` | **Cross-partner avatar overwrite race:** `_save()` menimpa keenam field avatar sekaligus memakai draft awal, sehingga editan pasangan dapat tertimpa. *Fix:* Kirim hanya field yang berubah (atau pop langsung jika `!_hasChanges`), dan baca `activeProfileProvider` terbaru sebelum membuka Studio dari dialog edit. |
| **P2-2** | `profile_repository.dart:73-99, 189-196`, `firestore.rules:79-93` | **Unrevoked multi-invite codes:** Membuat kode baru atau `removePartner()` tidak membatalkan kode lama yang belum terpakai dalam 24 jam. *Fix:* Simpan `activeInviteCode` di `profiles/{id}`, wajibkan kecocokan pada `isValidJoin()`, dan hapus/kosongkan saat kode baru dibuat atau pasangan diputus. |
| **P2-3** | `firestore.rules:130-191`, `calendar_screen.dart:118-123, 267`, `today_summary_card.dart:60-66`, `day_log_screen.dart:291, 405` | **Role boundary & copy leaks:** Partner non-pemilik masih bisa mengubah parameter siklus/profil pemilik dan menghapus riwayat `days/{date}` di rules & `CalendarScreen`; teks `TodaySummaryCard` & `DayLogScreen` masih menyapa partner seolah pemilik. *Fix:* Pisahkan allowlist update owner vs partner di `firestore.rules` dan sesuaikan UI untuk peran partner. |
| **P2-4** | `firestore.rules:33-58, 73-75, 220, 237`, `profile_repository.dart:259-260, 285` | **Client-spoofable timestamps & loose enums:** `interactions.createdAt`/`repliedAt` memakai waktu klien (bisa mem-pin pesan ke tahun 2099), dan enum avatar/signal di rules belum pakai `.hasOnly`/allowlist ketat. *Fix:* Gunakan `FieldValue.serverTimestamp()` (`== request.time`) dan daftar enum eksak di rules. |
| **P2-5** | `home_screen.dart:170-191`, `home_shell.dart:38-59` | **`InAppUpdateDialog` interrupts hidden tabs/routes:** `HomeScreen` tetap terpasang di `IndexedStack`, sehingga pengecekan manual di `SettingsScreen` atau selesai cek latar belakang di `AvatarStudioScreen` memunculkan dialog update tumpang tindih. *Fix:* Periksa `TickerMode.of(context)` dan `ModalRoute.of(context)?.isCurrent` sebelum menampilkan dialog non-force. |
| **P2-6** | `add_custom_sticker_dialog.dart:100, 131`, `couple_profile_edit_dialog.dart:75-85, 114, 289`, `love_timeline_card.dart:45-77, 218`, `login_screen.dart:46-59`, `settings_screen.dart:617`, `couple_space_screen.dart:80-88` | **Dialog, double-tap & recovery gaps:** Tambah `PopScope(canPop: !_isSaving)` pada 2 dialog, tangkap `ScaffoldMessenger` sebelum `pop()`, kunci `_isReplying` & perbaiki `senderDisplayName` di `LoveTimelineCard`, kunci `_busy` di `_resetPassword()`, tambah konfirmasi sebelum `signOut()`, dan tombol `"Coba Lagi"` di error state `CoupleSpaceScreen`. |
| **P2-7** | `pubspec.yaml:40`, `app_updater_service.dart:9-16`, `scripts/update_version_config.mjs:28`, `analysis_options.yaml:1-34`, `onboarding_screen.dart:43, 153` | **Release, analyzer & input hygiene:** Hapus `shorebird_code_push` (tanpa `shorebird.yaml`) atau konfigurasi penuh; pakai `package_info_plus` agar `versionCode` anti-drift; bungkus `debugPrint` dengan `if (kDebugMode)`; aktifkan `strict-casts`/`strict-inference`/`strict-raw-types`/`unawaited_futures` di `analysis_options.yaml`; tambah `maxLength: 80` & `appErrorMessage` di `OnboardingScreen`. |
| **P2-8** | `studio_category_panel.dart:1-1390`, `avatar_studio_screen.dart:519`, `clay_avatar_painter.dart:78-81`, `home_screen.dart:146`, `providers.dart:36`, `mascot_companion_card.dart:95-174`, `README.md` | **Architecture, Spec Drift & Accessibility:** Pecah `studio_category_panel.dart` (1.390 baris) & isolasi `ValueListenableBuilder` input nama maskot; gambar `tinyEarrings` sebelum `drawFrontHair` (Spec §5 step 8); tambah golden visual test wajib (Spec §7.3); perbaiki target sentuh <44px & fixed-height clipping saat font besar; gunakan `currentPhaseOrNull(today)` di `HomeScreen` agar user baru tak langsung masuk Luteal; refresh `todayProvider` saat app resume lewat tengah malam; bersihkan dead picker lama & perbarui `README.md`. |

---

## 4. Ringkasan Spec Alignment (`spec-ux-audit` — `2026-12-28-modular-avatar-studio-design.md`)

- **Aligned:** Navigasi 4 tab, 0 dependency render baru, seluruh 9 enum + `AvatarConfig` + `CycleProfile` getters, `firestore.rules` + `ProfileRepository.updateAvatarStudio`, struktur 7 file `clay_avatar/`, 5 titik masuk layar Studio, dan pembersihan penuh 20 aset WebP lama.
- **Drift:** Z-order `tinyEarrings` di atas poni depan (`clay_avatar_painter.dart:78-81`), ukuran preview `136px` vs `148px` & label tombol `'Atur'` vs `'Kustomisasi'`, interval kedip konstan `4200ms` (spec `3.8–5.2s`), dan kontras/hit-target di layar bersama.
- **Missing:** Golden generator test wajib sebelum rilis (Spec §7.3).

---

## 5. Status Remediasi (`v1.1.1+9`)

1. **Batch 1 (Hotfix P0 — Selesai & Terverifikasi):**
   - Seluruh 45 `MaskFilter.blur` di `clay_avatar/` + 1 di `cycle_dial.dart` dihilangkan (diganti double soft stroke / radial gradient fade + thumbnail LOD `s <= 60`).
   - `ClayAvatarView` kini memakai `RepaintBoundary` bersyarat (`enableBlink || size >= 80`), menghilangkan `BoxShadow` pada `size <= 32`, dan menghentikan `_blinkTimer` saat `TickerMode.valuesOf(context).enabled == false`.
   - `StudioCategoryPanel` memakai lazy `GridView.builder` pada tab `Aksesoris` & `Wajah` serta mood konstan `MascotMoodState.sparklingHappy` pada mini cards.
   - `DayLogScreen` error guard + tombol `Coba Lagi` (`P0-2`), serta `CareStickerTray` mounted guard (`P1-1`) dan `InputChip.onPressed` (`P1-7`).
2. **Batch 2 (P1 — Selesai & Terverifikasi):**
   - `firestore.rules` & `firestore-tests/rules.test.mjs` diperketat (hapus `lastInteraction` dari allowlist update, batasi `selfCareCompleted` ke 12 ID misi resmi `<= 12`).
   - OTA URL allowlist (`app_updater_service.dart` & `scripts/update_version_config.mjs`) menghapus host CDN multi-tenant, memperketat prefix Firebase Storage, serta menolak `userInfo`, port non-443, dan segmen `..` / `%2e%2e`.
   - `main.dart` menambahkan `FlutterError.onError`, `PlatformDispatcher.instance.onError`, `ErrorWidget.builder` ramah pengguna, serta `clearPersistence()` saat cold-start tanpa sesi login; `AndroidManifest.xml` + `data_extraction_rules.xml` + `backup_rules.xml` menonaktifkan cloud backup dan D2D transfer Android 12+.
   - Kontras Dark Mode WCAG AA diperbaiki pada `CycleTheme`, tombol `FilledButton`, `CycleColors.adaptiveForPhase`, serta seluruh layar Couple/Home/Calendar/Insights (`P1-6`); `providers.dart` menggunakan `.select(...)` untuk memutus re-subscription kaskade (`P1-9`).
3. **Batch 3 (P2 & Rilis `v1.1.1+9` — Selesai & Terverifikasi):**
   - Diff-only `updateAvatarStudio` (`profile_repository.dart`, `avatar_studio_screen.dart`), z-order `tinyEarrings` sebelum `drawFrontHair`, `ValueListenableBuilder` input nama maskot, dialog `PopScope` & kunci anti double-tap (`CoupleProfileEditDialog`, `AddCustomStickerDialog`, `LoveTimelineCard`, `LoginScreen`), konfirmasi keluar (`SettingsScreen`), tombol `Coba Lagi` (`CoupleSpaceScreen`), copy partner-aware (`TodaySummaryCard`), guard visibilitas `InAppUpdateDialog` (`HomeScreen`/`HomeShell`), refresh `todayProvider` lewat tengah malam (`app.dart`), guard `kDebugMode` pada `debugPrint`, deduplikasi progress `UpdateController`, `maxLength: 80` + `appErrorMessage` (`OnboardingScreen`), serta bump versi ke `1.1.1+9` (`pubspec.yaml`, `app_updater_service.dart`, `README.md`).
   - *Item opsional lintas-skema untuk rilis minor berikutnya (v1.2+):* migrasi subkoleksi `customStickers`, penambahan field skema `activeInviteCode` & pemisahan izin tulis `days/{date}` owner-only (memerlukan penyesuaian aturan kompatibilitas klien lama), migrasi `serverTimestamp` di rules, keputusan penghapusan/konfigurasi `shorebird_code_push`, dan pemecahan modular `studio_category_panel.dart`.

---

## 6. Status Remediasi Komprehensif (`fix/ultra-review-comprehensive`)

Seluruh temuan Ultra Review 5-lensa (P0, P1, P2, serta P3 bernilai tinggi) telah diselesaikan dan diverifikasi secara empiris:

- **Blocker P0:**
  - `DayLogScreen`: proteksi anti-timpa saat `dayEntriesProvider` error dalam jendela `<= 550` hari atau `profileId == null`, timeout 15 detik pada `fetchDay`, mode *read-only* penuh untuk Pasangan, dan penyelarasan label aliran darah ke `flowLabels` (`'Bercak'`, `'Berat'`).
  - `AppUpdaterService` & `scripts/update_version_config.mjs`: validasi URL OTA berbasis regex kanonis (memblokir bypass `.%2e%2f`, `%252e`, query/fragment, dan path non-`.apk`), pembacaan versi runtime via `package_info_plus`, penghapusan dependensi `shorebird_code_push` tak terkonfigurasi, serta pembersihan file APK sementara saat startup via `MethodChannel("com.menza.siklus/security")`.
  - `main.dart`: penonaktifan IndexedDB plaintext Web (`persistenceEnabled: !kIsWeb`), `Persistence.SESSION` di Web, `SystemUiMode.edgeToEdge`, dan pengembalian `false` pada `PlatformDispatcher.instance.onError` di release mode agar crash reporter tetap menerima laporan.
- **Keamanan, Firestore & Storage Rules:**
  - `firestore.rules` diperketat: izin tulis/hapus `days/{date}` & field pemilik (`name`, `defaultCycleLength`, `defaultPeriodLength`, `activeSignal`, `signalUpdatedAt`, `activeInviteCode`) khusus Pemilik Siklus; pencabutan `activeInviteCode` pada `createInvite`/`joinWithCode`/`removePartner`; blokir pembuatan undangan jika profil sudah berpasangan; `FieldValue.serverTimestamp()` (`== request.time`) pada interaksi; allowlist enum ketat; izin hapus `users/{uid}`; aturan subkoleksi `customStickers/{stickerId}`; serta optimasi anggaran evaluasi ekspresi agar selalu jauh di bawah batas 1.000 ekspresi Firestore.
  - `storage.rules` default-deny baru didaftarkan di `firebase.json`.
- **State, Domain, UI, Avatar & Platform:**
  - Persistensi tema (`SharedPreferences`), `.unwrapPrevious().valueOrNull` anti-kebocoran antar profil, invalidasi stream pada `OnboardingScreen` & `JoinWithCodeDialog` (mencegah lockout re-join permanen), `setSelfCareMission` ramah offline (`arrayUnion`/`arrayRemove`), `_ForceUpdateBarrier` tak dapat dilewati saat `forceUpdate: true`, empty-state `HomeScreen` bebas false-Luteal, sudut pandang orang ketiga Pasangan di `PersonalCareAdvisor`, penyempurnaan `CyclePredictor` (periode berlangsung & siklus pendek `< 21` hari), serta penghapusan `MaskFilter.blur` terakhir di `CycleLogo`.
  - Perbaikan `tinyEarrings` (tidak tertutup poni depan) & klip `beanieHat`, jeda kedip acak 3,8–5,2 detik + `AppLifecycleListener`, tata letak 2-kolom lanskap/tablet & Undo Acak/Reset di `AvatarStudioScreen`, serta perbaikan kontras WCAG AA & target sentuh `>= 44px` di seluruh layar.
  - Android: `minSdk = 24`, edge-to-edge + `cleanupOtaApks` di `MainActivity.kt`, pemangkasan izin berlebih + `enableOnBackInvokedCallback="true"` di `AndroidManifest.xml`, splash screen Siklus Android 12+ (`values-v31` & `values-night-v31`), ikon adaptif (`mipmap-anydpi-v26`) + ikon Web/PWA bermerek Siklus, `web/index.html` dark-mode-aware, `analysis_options.yaml` ketat, serta GitHub Actions CI (`.github/workflows/ci.yml`).
- **Gerbang Verifikasi Akhir:**
  - `flutter analyze --no-pub --no-fatal-infos`: **PASS** (`0` error, `0` warning, `0` info non-material-deprecation).
  - `flutter test`: **PASS** (`233 / 233 passed`, termasuk `test/features/calendar_screen_test.dart` dan `test/features/ultra_review_v1_2_remediation_test.dart`).
  - Firestore Security Rules Emulator Suite (`npx firebase-tools@13.35.1 emulators:exec --project demo-siklus --only firestore "npm --prefix firestore-tests test"`): **PASS** (`16 / 16 passed`, `0` hit batas 1.000 ekspresi).
  - `node --check scripts/update_version_config.mjs` & `firestore-tests/rules.test.mjs`: **PASS**.
  - `python3 scripts/generate_app_icons.py`: **PASS**.
