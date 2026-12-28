# Ultra Review & Spec-UX Audit Report — Siklus (`CycleApps`)

**Audit Date:** 2026-12-28  
**Commit Audited:** `50d18c8` (`main`, 8 commits ahead of `origin/main`)  
**Skills Executed:** `ultra-review` (4 isolated lenses + 100% file coverage), `investigate-first`, `spec-ux-audit`, `verification-before-completion`

---

## 1. Verdict & Coverage Ledger

- **Overall Verdict (Pre-Remediation):** **NO-GO** → **Post-Remediation Status (Batch 1 + Batch 2): GO (Ready to Build & Release `v1.0.5+6`)**
- **Static & Test Verification (`verification-before-completion`):**
  - `flutter analyze`: **PASS** (`No issues found!`, exit code `0`)
  - `flutter test`: **PASS** (`161/161` tests passed including 5 new P0/P1 regression tests, exit code `0`)
  - Asset audit (`assets/avatars/**/*.webp`): `20/20` file valid `512×512` WebP (total `494 KB` / `0.48 MB`), `13` unik + `7` duplikat sementara.
- **File Coverage Ledger:** **66 / 66 in-scope files `checked`** (100% across all 4 isolated lenses: Correctness, Architecture, Security, Performance + Spec/UX Audit)

<details>
<summary>Complete Coverage Ledger (66 / 66 files checked)</summary>

| Group | Count | Files (`status = checked`) |
| :--- | :---: | :--- |
| Core, State & Theme | 6 | `lib/main.dart`, `lib/app.dart`, `lib/firebase_options.dart`, `lib/state/providers.dart`, `lib/state/update_controller.dart`, `lib/theme/cycle_theme.dart` |
| Data Layer | 5 | `lib/data/app_updater_service.dart`, `lib/data/auth_repository.dart`, `lib/data/day_repository.dart`, `lib/data/invite_code.dart`, `lib/data/profile_repository.dart` |
| Domain Layer | 14 | `lib/domain/app_error.dart`, `lib/domain/couple_care.dart`, `lib/domain/couple_interaction.dart`, `lib/domain/couple_streak_calculator.dart`, `lib/domain/cycle_mascot.dart`, `lib/domain/cycle_phase.dart`, `lib/domain/cycle_phase_info.dart`, `lib/domain/cycle_predictor.dart`, `lib/domain/cycle_profile.dart`, `lib/domain/date_formatters.dart`, `lib/domain/date_key.dart`, `lib/domain/day_entry.dart`, `lib/domain/labels.dart`, `lib/domain/personal_care_advisor.dart` |
| Features — Auth, Onboarding, Settings, Common | 7 | `lib/features/auth/auth_gate.dart`, `lib/features/auth/login_screen.dart`, `lib/features/onboarding/onboarding_screen.dart`, `lib/features/settings/settings_screen.dart`, `lib/features/common/widgets/avatar_3d_view.dart`, `lib/features/common/widgets/cycle_logo.dart`, `lib/features/common/widgets/responsive_bounds.dart` |
| Features — Home | 11 | `lib/features/home/home_screen.dart`, `lib/features/home/home_shell.dart`, `lib/features/home/widgets/body_explainer_card.dart`, `lib/features/home/widgets/couple_care_card.dart`, `lib/features/home/widgets/cycle_dial.dart`, `lib/features/home/widgets/in_app_update_dialog.dart`, `lib/features/home/widgets/mascot_companion_card.dart`, `lib/features/home/widgets/phase_card.dart`, `lib/features/home/widgets/self_care_checklist_card.dart`, `lib/features/home/widgets/today_summary_card.dart`, `lib/features/home/widgets/update_banner_card.dart` |
| Features — Calendar, Log, Insights | 10 | `lib/features/calendar/calendar_screen.dart`, `lib/features/calendar/day_marker.dart`, `lib/features/calendar/prediction_summary.dart`, `lib/features/log/day_log_screen.dart`, `lib/features/log/widgets/category_section.dart`, `lib/features/log/widgets/selectable_tile.dart`, `lib/features/insights/insights_screen.dart`, `lib/features/insights/widgets/cycle_stats_card.dart`, `lib/features/insights/widgets/phase_guide_sheet.dart`, `lib/features/insights/widgets/symptoms_frequency_card.dart` |
| Features — Couple | 7 | `lib/features/couple/couple_space_screen.dart`, `lib/features/couple/widgets/add_custom_sticker_dialog.dart`, `lib/features/couple/widgets/care_sticker_tray.dart`, `lib/features/couple/widgets/couple_invite_dialogs.dart`, `lib/features/couple/widgets/couple_profile_edit_dialog.dart`, `lib/features/couple/widgets/love_header_badge.dart`, `lib/features/couple/widgets/love_timeline_card.dart` |
| Config, Rules, Android & Scripts | 6 | `pubspec.yaml`, `firestore.rules`, `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts`, `scripts/update_version_config.mjs`, `scripts/generate_app_icons.py` |

</details>

---

## 2. Diagnosis Langsung Masalah yang Dilaporkan Pengguna (`investigate-first`)

### A. Mengapa Aplikasi di HP Masih di Versi 1.0.4 dan Belum Ada Update Avatar 3D?
Terverifikasi 5 tautan putus pada rantai rilis:
1. **Perubahan baru ada di lokal:** `git status -sb` menunjukkan `main...origin/main [ahead 8]` — 8 commit fitur Avatar 3D (`5e0f548..50d18c8`) belum di-push ke GitHub.
2. **Versi belum dinaikkan:** `pubspec.yaml:19` masih `1.0.4+5` dan `lib/data/app_updater_service.dart:9-16` masih `kAppVersion = '1.0.4'`, `kAppVersionCode = 5`.
3. **Belum ada APK rilis `v1.0.5` di GitHub Releases:** `gh release list` mengonfirmasi rilis terbaru masih `Siklus v1.0.4` (24 Des 2026).
4. **Konfigurasi live Firestore masih di v1.0.4:** Pembacaan langsung ke `projects/cycleapps-nata/databases/(default)/documents/app_config/version` mengembalikan `versionCode: 5`, `versionName: "1.0.4"`, `downloadUrl: .../v1.0.4/app-release.apk`. Saat HP mengecek update (`app_updater_service.dart:183`), `5 > 5` bernilai `false` → `UpdateStatus.upToDate`.
5. **Shorebird tidak terkonfigurasi:** Tidak ada `shorebird.yaml` di repositori, padahal UI menampilkan `"Auto-Update Aktif"`. Selain itu, 20 file aset gambar baru (`assets/avatars/`) wajib melalui rilis APK penuh (`versionCode` baru via OTA APK), tidak cukup Dart patch.

### B. Mengapa Tulisan & Peletakan `"Ruang Pasangan"` di Bottom Nav Salah?
- **Bukti kode:** `lib/features/home/home_shell.dart:58-85` dan `lib/theme/cycle_theme.dart:43-104`.
- **Akar masalah:** Tab ke-3 memakai `label: 'Ruang Pasangan'` (14 karakter, 2 kata) pada `NavigationBar` 4 tab (~90–103dp/tab). Di Flutter SDK Material 3 `NavigationBar`, label dirender dengan `Text(label)` tanpa `textAlign: TextAlign.center` dan tanpa `maxLines: 1`. Karena melewati lebar kolom, teks turun 2 baris rata kiri (`"Ruang\nPasangan"`), sehingga ikon hati terdorong ke atas tidak sejajar dengan `Beranda`, `Kalender`, dan `Pengaturan`.

---

## 3. Verified Findings by Severity

### P0 — Blocker

#### [P0-1] Silent Permanent Deletion / Overwrite of Historical Logs Older Than 550 Days
- **Location:** `lib/state/providers.dart:76-82`, `lib/features/calendar/calendar_screen.dart:106`, `lib/features/log/day_log_screen.dart:36-54,117-156`, `lib/data/day_repository.dart:41-52`
- **Root Cause:** `dayEntriesProvider` only streams entries within the last 550 days (`sinceDateKey = dateKey(addDays(today, -550))`), whereas `CalendarScreen` allows navigating back to `DateTime(2020, 1, 1)` and opening any date in `DayLogScreen`. `DayLogScreen` hydrates exclusively from `dayEntriesProvider`, so any existing document older than 550 days opens blank; saving calls `ref.delete()` when empty or full-document `ref.set(...)` otherwise.
- **Failure Scenario:** User opens an 18+ month old date that had logged period/symptoms, sees an empty form, and taps `"Simpan Catatan"` — permanently deleting or overwriting historical Firestore data.
- **Concrete Fix:** Fetch the single document `profiles/{profileId}/days/{_key}` in `DayLogScreen` whenever `widget.date` is older than `addDays(today, -550)` (gating edits/save until loaded), or clamp `CalendarScreen.firstDay` to `addDays(today, -550)`.

#### [P0-2] Version Single-Source-of-Truth Drift Risk (Infinite Self-Update Loop on Next Release)
- **Location:** `pubspec.yaml:19`, `lib/data/app_updater_service.dart:9-16,123`, `lib/state/update_controller.dart:21`, `scripts/update_version_config.mjs:19-33,145-157`
- **Root Cause:** `pubspec.yaml` drives Android Gradle `versionCode`/`versionName` and `scripts/update_version_config.mjs`, while runtime update checks compare against hardcoded Dart constants (`kAppVersion = '1.0.4'`, `kAppVersionCode = 5`) unless manually overridden with `--dart-define`.
- **Failure Scenario:** Bumping `pubspec.yaml` to `1.0.5+6`, building with `flutter build apk --release`, and running `update_version_config.mjs` (which publishes `versionCode: 6`) causes the newly installed `1.0.5+6` APK to still read `currentVersionCode == 5`, evaluating `6 > 5` forever in an **infinite self-update loop** (permanent lockout if `forceUpdate: true`).
- **Concrete Fix:** Sync `kAppVersion`/`kAppVersionCode` dynamically from native package metadata (`package_info_plus`) or enforce a release script that validates parity between `pubspec.yaml` and `app_updater_service.dart` / passes `--dart-define=APP_VERSION=... --dart-define=APP_VERSION_CODE=...` automatically.

---

### P1 — High

#### [P1-1] Single-Use Invite Enforcement Bypass Allows Revoked Partner Re-Join
- **Location:** `firestore.rules:48-61,215-219`, `lib/data/profile_repository.dart:177-184`
- **Root Cause:** `isValidJoin()` checks only pre-write `get(.../invites/$(code)).data.usedBy == null` and never asserts `getAfter(.../invites/$(code)).data.usedBy == request.auth.uid`; `removePartner()` also leaves `joinedWithCode` intact on the profile document.
- **Failure Scenario:** A partner joins via direct `updateDoc` on `profiles/{id}` without marking the invite used. After the owner revokes access via `"Putuskan akses pasangan"`, the invite remains unused for the rest of the 24h TTL, letting the revoked partner immediately re-join and read private cycle/intimacy logs.
- **Concrete Fix:** Add `&& getAfter(/databases/$(database)/documents/invites/$(code)).data.usedBy == request.auth.uid` to `isValidJoin()` and `&& request.auth.uid in getAfter(/databases/$(database)/documents/profiles/$(resource.data.profileId)).data.memberUids` to `invites/{code}` `allow update`.

#### [P1-2] Missing Schema & Size Validation on `profiles` (`lastInteraction`, `signalUpdatedAt`, `customStickers`, `create`) and `days` Arrays
- **Location:** `firestore.rules:34-46,80-106,136-142`
- **Root Cause:** `validProfileFields()` omits validation for `lastInteraction` and `signalUpdatedAt`, checks `customStickers` only for `size() <= 50` (no element bounds), omits `keys().hasOnly(...)` on `profiles` `allow create`, and checks only array lengths (not element allowlists) on `days/{date}` `symptoms`, `moods`, and `selfCareCompleted`.
- **Failure Scenario:** A compromised partner can stuff ~950 KB into `lastInteraction`/`customStickers`, hitting Firestore's 1 MiB limit and blocking owner writes (including `removePartner`), or spoof `lastInteraction` content.
- **Concrete Fix:** Remove dead `lastInteraction` writes (see P1-6) or strictly validate its keys/sizes; validate `signalUpdatedAt == request.time`; enforce `keys().hasOnly(...)` on `profiles` `create`; enforce `hasOnly([...])` enum allowlists on `days` arrays and `selectedMascot`/`partnerAvatar`.

#### [P1-3] Unscoped Multi-Tenant OTA Host Allowlist & Missing APK Package/Certificate Verification
- **Location:** `lib/data/app_updater_service.dart:19-28,61-69,222-273`, `scripts/update_version_config.mjs:6-14`
- **Root Cause:** `kAllowedOtaHosts` allows any path on `github.com`, `objects.githubusercontent.com`, `firebasestorage.googleapis.com`, and `storage.googleapis.com`; both `downloadUrl` and `sha256` come from the same mutable Firestore document; `ota_update` launches `ACTION_INSTALL_PACKAGE` without checking downloaded APK `packageName == com.menza.siklus` or signing certificate match.
- **Failure Scenario:** Compromise of Firestore write credentials lets an attacker host a spoofed APK with a different `applicationId` on any public GitHub repo/GCS bucket and push it to all users with `forceUpdate: true`.
- **Concrete Fix:** Pin `isTrustedOtaUrl` to exact repository/bucket path prefixes (e.g. `https://github.com/m3n54/CycleApps/releases/download/` and `https://cycleapps-nata.web.app/releases/`), and verify downloaded APK `packageName` + signing certificate before installation.

#### [P1-4] Cold-Start Race & Stale `selfCareCompleted` Overwrite in `DayLogScreen`
- **Location:** `lib/features/log/day_log_screen.dart:33-54,117-156,178-182`, `lib/data/day_repository.dart:41-52`
- **Root Cause:** `_hydrateFromEntries` aborts permanently if `_hasUserEdited == true` before `dayEntriesProvider` finishes loading; `_selfCareCompleted` is snapshotted once and overwritten on `_save()` via full-document `ref.set(...)`.
- **Failure Scenario:** Tapping a chip before cold-start hydration completes—or opening `DayLogScreen` right after toggling a self-care mission on `HomeScreen`—silently wipes prior logs or erases completed self-care missions.
- **Concrete Fix:** Gate editing/save while `!_hydrated && entriesAsync.isLoading`, read the latest `selfCareCompleted` from `dayEntriesByDateProvider` in `_save()`, and preserve `selfCareCompleted` via merge semantics when clearing log details.

#### [P1-5] Transient `activeProfileProvider` Error Strands Existing Users in `OnboardingScreen` (Profile Orphaning)
- **Location:** `lib/features/auth/auth_gate.dart:33-39`
- **Root Cause:** `profileAsync.when(..., error: (_, _) => const OnboardingScreen())` routes *every* error (including transient `unavailable`/`deadline-exceeded`) to `OnboardingScreen`, not only `permission-denied`.
- **Failure Scenario:** A transient network error drops an existing user onto `OnboardingScreen`; tapping `"Buat Profil & Mulai"` overwrites `users/{uid}.activeProfileId`, permanently orphaning all prior cycle history.
- **Concrete Fix:** Route to `OnboardingScreen` only when `error is FirebaseException && error.code == 'permission-denied'` (with a brief explanatory banner); render `_Error` with a `"Coba Lagi"` retry button for all other errors.

#### [P1-6] Dead `lastInteraction` Writes Double Firestore Cost, Break Offline Replies, & Cascade-Rebuild All 4 Tabs
- **Location:** `lib/data/profile_repository.dart:262-277,293-315`, `lib/domain/cycle_profile.dart:20,36,154`
- **Root Cause:** `CycleProfile.lastInteraction` has **0 readers in `lib/`**, yet every `sendInteraction` updates `profiles/{id}` and every `replyInteraction` runs an online-only `runTransaction` reading+writing `profiles/{id}`, emitting a new `CycleProfile` (`mapEquals` in `==`) that rebuilds all 4 `IndexedStack` tabs.
- **Failure Scenario:** 2x Firestore writes per message, extra read+write per reply, offline replies fail immediately, and every chat event triggers full cross-tab rebuilds.
- **Concrete Fix:** Remove `lastInteraction` writes from `sendInteraction`/`replyInteraction`, switch `replyInteraction` to a direct `interactionRef.update(...)`, and remove the unused field from `CycleProfile`.

#### [P1-7] Cycle Predictor & Home Empty-State Contradictions + Unbounded Late-Period Drift + Ongoing-Period Average Skew
- **Location:** `lib/domain/cycle_predictor.dart:64-92,152-194`, `lib/features/home/home_screen.dart:154-169`, `lib/features/home/widgets/cycle_dial.dart:49-72`
- **Root Cause:** (1) `HomeScreen` calls `prediction.currentPhase(today)` which falls back to `CyclePhase.luteal` when `periods.isEmpty`, contradicting `CycleDial`'s `"Siap Dicatat / Belum ada catatan haid"`. (2) Severely overdue cycles (e.g. screenshot's `"Hari ke-55 / Haid terlambat 26 hari"`) remain stuck in `luteal` indefinitely with no late-period prompt. (3) Ongoing periods (`daysBetween(periods.last.end, today) == 0`) are averaged as completed in `avgPeriodLength` (only a 1-day first period is excluded).
- **Failure Scenario:** Brand-new users immediately see `"Mode Manja"` Luteal guidance with 0 logs; missed cycles freeze predictions in the past; logging Day 1 of period #2 cuts average period length in half.
- **Concrete Fix:** Use `currentPhaseOrNull(today)` in `HomeScreen` with a dedicated empty-state greeting/card; show a helpful late-period guidance prompt when overdue >14 days; exclude ongoing periods (`daysBetween(p.end, today) == 0`) from `_avgLast` period-length averaging.

#### [P1-8] OTA Update Silent Failure Swallowing, Stale Offline Cache, Conflated Shorebird State, & Force-Update Bypass
- **Location:** `lib/data/app_updater_service.dart:167-281`, `lib/state/update_controller.dart:47-61,148-248`, `lib/features/home/widgets/in_app_update_dialog.dart:35-38`, `lib/features/home/widgets/update_banner_card.dart:35-40`, `lib/features/settings/settings_screen.dart:24-40,138-140`
- **Root Cause:** `checkForUpdate()` swallows Firestore errors and returns `UpdateStatus.upToDate` (and reads local cache without `Source.server`); `downloadAndApplyPatch()` error sets `AppUpdatePhase.error` which hides `shouldShowBanner` even when `forceUpdate: true` after `InAppUpdateDialog` already popped; `"Auto-Update Aktif"` displays even though `shorebird.yaml` does not exist; tapping `"Pasang Sekarang"` / Settings tile on `restartRequired` re-downloads the entire APK.
- **Failure Scenario:** Offline users checking updates are falsely told they are up to date; `forceUpdate: true` is bypassed by triggering a download failure; APK users are told to restart the app (which does not install an APK).
- **Concrete Fix:** Use `GetOptions(source: Source.server)` in `checkForUpdate()`, propagate errors on manual check, remove unused `shorebird_code_push` (or separate APK vs Shorebird phases & copy cleanly), keep `forceUpdate` banner/dialog visible with retry on `AppUpdatePhase.error`, and show accurate version subtitle (`Versi 1.0.5 • Cek Update In-App`).

#### [P1-9] Dark Mode WCAG Contrast Failures (`2.64:1`) Across 18 Widgets + Guaranteed Horizontal Overflows on Narrow Screens
- **Location:**
  - Contrast: `lib/features/home/home_shell.dart:30-79`, `mascot_companion_card.dart:201-227`, `body_explainer_card.dart:68,108`, `couple_care_card.dart:152,226`, `self_care_checklist_card.dart:80`, `today_summary_card.dart:81,145`, `love_header_badge.dart:239`, `settings_screen.dart:196`, + 10 other widgets hardcoding `CycleColors.primary` (`#BE185D`) / `CycleColors.accent` (`#7C3AED`) instead of `Theme.of(context).colorScheme.primary` (`#F472B6` in dark mode).
  - Overflow: `lib/features/settings/settings_screen.dart:224-275` (unconstrained partner name `Column`s in `Row`), `love_header_badge.dart:111-174` (292dp row on 300–320dp screens), `add_custom_sticker_dialog.dart:226-252` (`Row` of `ChoiceChip`s), `couple_profile_edit_dialog.dart:118-142` (unconstrained label `Row`).
- **Failure Scenario:** Dark magenta/purple text on `#24182B` dark plum cards is hard to read (visible in user screenshot #2); normal full names overflow in `SettingsScreen`.
- **Concrete Fix:** Migrate hardcoded foreground `CycleColors.primary` → `Theme.of(context).colorScheme.primary` and add `CycleColors.accentDark` (`#C4B5FD`); wrap constrained rows with `Expanded`/`Flexible`/`Wrap` + `TextOverflow.ellipsis`.

#### [P1-10] Couple Care Streak Silently Truncated by 50-Interaction Limit & Offline Write Freezes in Couple Space
- **Location:** `lib/data/profile_repository.dart:207-218`, `lib/features/couple/widgets/love_header_badge.dart:86-89`, `lib/features/couple/couple_space_screen.dart:33-64`, `care_sticker_tray.dart:58-163`, `couple_profile_edit_dialog.dart:54-97`, `add_custom_sticker_dialog.dart:50-87`
- **Root Cause:** Care streak is computed from only the last 50 interactions; Firestore offline writes never resolve `await batch.commit()`/`update()`, freezing `_isSending`/`_isSaving` dialogs and stalling `_isMarkingRead`.
- **Failure Scenario:** Active couples (>50 messages across several days) lose their streak; sending stickers or editing names offline freezes dialogs indefinitely with `"Batal"` disabled.
- **Concrete Fix:** Persist lightweight `streakCount`/`lastStreakDateKey` on `profiles/{id}` (or query by date range); add timeout/optimistic completion on offline-tolerant writes; drop the global `_isMarkingRead` gate in favor of `_markedIds` deduplication.

#### [P1-11] Un-selected Riverpod Watches & Full 550-Doc Re-Parse Across Permanently-Mounted `IndexedStack` Tabs
- **Location:** `lib/features/home/home_screen.dart:144-150`, `lib/features/settings/settings_screen.dart:119-120`, `lib/features/auth/auth_gate.dart:33`, `lib/data/day_repository.dart:15-33,51-83`, `lib/domain/day_entry.dart:13-112`
- **Root Cause:** `DayEntry` lacks `==`/`hashCode`; `HomeScreen`/`SettingsScreen`/`AuthGate` watch whole providers without `.select(...)`; `DayRepository.watchAll` re-parses all ~550 docs on every single-day edit; `toggleSelfCareMission` uses unthrottled `runTransaction` (fails offline and contends on rapid taps).
- **Failure Scenario:** Every chat message or single-day edit rebuilds all 4 tabs and re-runs `CyclePredictor.predict` across 550 entries; rapidly tapping 3 self-care missions contends on `days/{today}` and fails offline.
- **Concrete Fix:** Add `==`/`hashCode` to `DayEntry`, use `.select(...)` across `HomeScreen`/`SettingsScreen`/`AuthGate`/`providers.dart`, apply `docChanges` incremental caching in `watchAll`, and derive a period-dates-only provider for `predictionProvider`.

#### [P1-12] Invite Creation Fails Under Any Forward Client Clock Skew
- **Location:** `lib/data/profile_repository.dart:24,59-88`, `firestore.rules:191-199`
- **Root Cause:** Client sets `expiresAt = DateTime.now() + 24h` while `firestore.rules:198` enforces `expiresAt <= request.time + 24h` with zero skew tolerance.
- **Failure Scenario:** Any phone whose clock is ≥1 second ahead of Google server time gets `permission-denied` on `createInvite`, retries 5 times, and cannot pair with partner.
- **Concrete Fix:** Allow 10 minutes skew in `firestore.rules` (`+ duration.value(24, 'h') + duration.value(10, 'm')`) or use `Duration(hours: 23, minutes: 55)` on client.

---

### P2 — Medium (UX Polish, Architecture & Integrity)

| ID | Location | Root Cause & Concrete Fix |
| :--- | :--- | :--- |
| **P2-1** | `lib/features/home/home_shell.dart:58-85`, `lib/theme/cycle_theme.dart` | **Bottom Nav `"Ruang Pasangan"` wrap & misalignment:** Shorten label to `'Pasangan'` (`tooltip: 'Ruang Pasangan'`) and configure `NavigationBarThemeData` in `CycleTheme` (`labelTextStyle` centered + `overflow: ellipsis`, adaptive `colorScheme.primary`). |
| **P2-2** | `lib/features/home/widgets/mascot_companion_card.dart:187-232`, `lib/domain/cycle_mascot.dart:107-123` | **Header pill truncation (`"Mode Manja & Peng..."`):** Shorten `MascotMoodState.statusLabel` to concise pills (`Mode Istirahat`, `Mode Ceria`, `Mode Berbinar`, `Mode Manja`) or allow 2-line wrap cleanly. |
| **P2-3** | `assets/avatars/female/*.webp`, `test/domain/avatar_assets_integrity_test.dart` | **7 duplicate temporary female mood WebP assets:** Replace the 7 placeholder copies once image-generator quota resets so all 4 presets have 4 distinct mood renders, and add per-character SHA-256 uniqueness test. |
| **P2-4** | `lib/features/settings/settings_screen.dart:164-173,227-269,487` | **Missing 3D avatar in Settings + unconfirmed Sign Out:** Render `Avatar3DView` for profile & partner summary in `SettingsScreen`, and add confirmation `AlertDialog` before `signOut()`. |
| **P2-5** | `lib/features/home/home_screen.dart:38-48,277,335`, `home_shell.dart:18` | **Duplicate `CoupleSpaceScreen` route push:** Switch `HomeShell` tab to index `2` via callback/provider instead of `Navigator.push(CoupleSpaceScreen())`. |
| **P2-6** | `lib/features/calendar/calendar_screen.dart:118-135` | **Calendar tap bypasses detail card + invisible selected cell + missing Insights link:** Select date on first tap (open `DayLogScreen` on second tap or `"Catat / Edit"` button), pass `isSelected` styling to `DayCell`, add Insights AppBar icon. |
| **P2-7** | `lib/domain/app_error.dart:3-5`, `lib/domain/labels.dart` vs `day_log_screen.dart:58-97` | **Layer cycle (`domain/`→`data/`) & drifted labels (`Bercak`/`Spotting`, `Berat`/`Deras`, `Folikular`/`Folikuler`):** Move Firebase error mapping to `data/`, source `DayLogScreen` labels from `labels.dart`, standardize phase spelling. |
| **P2-8** | `firestore.rules:176-196`, `lib/data/profile_repository.dart:231-292`, `home_screen.dart:210-211` | **Client-controlled interaction timestamps & ~48h "baru saja" window:** Stamp `FieldValue.serverTimestamp()` (`== request.time` in rules), disallow reply overwrites/`isRead: false` flips, compute `isRecent` strictly against `now`. |
| **P2-9** | `lib/domain/cycle_profile.dart:78-137`, `couple_invite_dialogs.dart:11-106`, `love_timeline_card.dart:49-80`, `login_screen.dart:46-59` | **Missing 24h `activeSignal` expiry & missing double-tap guards:** Parse `signalUpdatedAt` to expire signals >24h; guard `showCreateInviteCodeDialog`, `LoveTimelineCard._handleReply`, and `LoginScreen._resetPassword` against concurrent taps. |
| **P2-10** | `lib/state/providers.dart:38`, `onboarding_screen.dart:155`, `couple_profile_edit_dialog.dart:145,179,210`, `add_custom_sticker_dialog.dart:50-77` | **Stale `todayProvider` past midnight & missing input limits:** Refresh `todayProvider` on `AppLifecycleState.resumed`, add `maxLength: 80` on name inputs, check 50-sticker limit before saving, add clear-anniversary button. |
| **P2-11** | `lib/features/home/widgets/mascot_companion_card.dart:236`, `love_header_badge.dart:37`, `avatar_3d_view.dart:28` | **Animation & cache polish:** Cache `Listenable.merge` in `initState`, honor `MediaQuery.disableAnimationsOf(context)`, unify `Avatar3DView` cache key + `precacheImage` for smooth mood transitions, clear Firestore persistence cache on sign-out. |
| **P2-12** | `lib/app.dart:29`, `couple_interaction.dart:72-83`, `profile_repository.dart:351,409`, `date_key.dart:25`, `cycle_profile.dart:44`, `assets/images/app_icon*.png` | **Dead code & redundant `ResponsiveBounds` wrappers:** Remove unused aliases/methods (`CycleApp`, incompatible `CoupleInteraction.toMap`, unused `updatePartnerAvatar`/`markInteractionsAsRead`/`parseDateKey`) and 4 duplicate screen-level `ResponsiveBounds` wrappers. |

---

## 4. Recommended Remediation Order (To Ship Clean v1.0.5+6)

1. **Batch 1 — Immediate User-Reported UI & Update Reliability Fixes (Ready to Ship v1.0.5+6):**
   - Fix bottom nav `"Ruang Pasangan"` → `"Pasangan"` + `NavigationBarThemeData` (`P2-1`).
   - Fix Dark Mode contrast across 18 widgets (`P1-9`), `MascotCompanionCard` pill truncation (`P2-2`), `SettingsScreen` 3D avatar + horizontal overflow (`P1-9`, `P2-4`), and duplicate `CoupleSpaceScreen` push (`P2-5`).
   - Fix `DayLogScreen` >550-day overwrite & cold-start race (`P0-1`, `P1-4`), `AuthGate` transient error orphaning (`P1-5`), `HomeScreen` empty-state Luteal bug (`P1-7`), and `createInvite` clock skew (`P1-12`).
   - Fix `app_updater_service.dart` / `update_controller.dart` (`P0-2`, `P1-8`: sync version `1.0.5+6`, `Source.server`, error retry + forceUpdate gate, clean copy without misleading Shorebird status, repo-pinned OTA URL prefix).
2. **Batch 2 — Security Rules & Performance Hardening:**
   - Harden `firestore.rules` (`P1-1` `getAfter` single-use invite, `P1-2` schema/array allowlists, `P2-8` server timestamps) & deploy rules.
   - Remove dead `lastInteraction` writes (`P1-6`), add `DayEntry.==` + `.select(...)` + offline-safe `CareStickerTray`/`CoupleSpaceScreen` (`P1-10`, `P1-11`).
3. **Batch 3 — Complete 7 Remaining Mood WebP Renders & Release v1.0.5+6:**
   - (Optional/when quota resets) Generate the remaining 7 female mood expressions (`P2-3`).
   - Push `main` to GitHub, build signed `v1.0.5+6` APK, publish GitHub Release `v1.0.5`, and run `node scripts/update_version_config.mjs` to update Firestore `app_config/version` so phones immediately detect and install v1.0.5!
