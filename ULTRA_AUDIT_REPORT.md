# Ultra Review Audit Report — Siklus (`CycleApps`)

**Date:** 2026-12-23 (Remediated & Re-verified: 2026-12-24)  
**Scope:** Entire application repository (`lib/`, `firestore.rules`, `firestore.indexes.json`, `firebase.json`, `firestore-tests/`, `android/`, `web/`, `scripts/`, `pubspec.yaml`, `analysis_options.yaml`)  
**Lenses:** Correctness & Edge Cases · Architecture & Maintainability · Security & Data Integrity · Performance & Resource Lifecycle (4 isolated passes, verified against live source & tooling)

---

## 1. Verdict & Coverage Ledger

### Verdict: **GO** *(upgraded from NO-GO after remediation on 2026-12-24)*

All **2 P0 blockers**, **14 P1 high-severity defects**, and **9 P2 code-level maintainability/UX findings** from the initial audit have been remediated and verified locally (`flutter analyze`: 0 issues; `flutter test`: 148/148 passed; Firestore Emulator security rules suite: 12/12 passed; Node/Python script syntax checks: passed).

> **Operational / Infrastructure Follow-Up (Outside Local Repo):**
> 1. Deploy the hardened `firestore.rules` to Firebase production (`firebase deploy --only firestore:rules`) before shipping the updated client.
> 2. Enable Firebase App Check (Play Integrity / reCAPTCHA Enterprise) in Firebase Console and provision a least-privilege service account if running `scripts/update_version_config.mjs` from CI.

### Verification Proof (Post-Remediation — 2026-12-24)

| Check | Command | Exit Code | Result |
| :--- | :--- | :---: | :--- |
| Static Analysis | `flutter analyze --no-pub` | `0` | **No issues found!** |
| Unit & Widget Tests | `flutter test --no-pub --reporter compact` | `0` | **148 / 148 passed** (up from 135; includes new OTA security/lifecycle, `HomeShell` anti-auto-read, `DayRepository.toggleSelfCareMission`, `CyclePredictor` edge-case, `AuthGate` recovery, and `OnboardingScreen` sign-out regression tests) |
| Firestore Rules Tests | `$env:JAVA_HOME='C:\Program Files\Java\jdk-25'; firebase emulators:exec --only firestore "npm --prefix firestore-tests test"` | `0` | **12 / 12 passed** against Cloud Firestore Emulator `v1.22.0` (covers `users`, `profiles`, `days`, `interactions`, `invites`, `app_config`, single-use 8+ char invites, 2-member cap, duplicate-padding rejection, partner leave/remove, owner delete) |
| Script Syntax Checks | `node --check scripts/update_version_config.mjs`, `node --check firestore-tests/rules.test.mjs`, `python -m py_compile scripts/generate_app_icons.py` | `0` | **All passed** |

*(Initial Baseline on 2026-12-23 prior to remediation: `flutter analyze` exit `1` with 2 issues; `flutter test` 135/135 passed with 0 OTA updater tests; Firestore rules emulator blocked on default PATH JDK 17.)*

### File Coverage Ledger (**70 / 70 files `checked`**)

Every in-scope file was read in full across all four isolated lenses before verification:

| # | File | Status | # | File | Status |
| :---: | :--- | :---: | :---: | :--- | :---: |
| 1 | `lib/main.dart` | `checked` | 36 | `lib/features/couple/widgets/love_timeline_card.dart` | `checked` |
| 2 | `lib/app.dart` | `checked` | 37 | `lib/features/home/home_screen.dart` | `checked` |
| 3 | `lib/firebase_options.dart` | `checked` | 38 | `lib/features/home/home_shell.dart` | `checked` |
| 4 | `lib/theme/cycle_theme.dart` | `checked` | 39 | `lib/features/home/widgets/body_explainer_card.dart` | `checked` |
| 5 | `lib/state/providers.dart` | `checked` | 40 | `lib/features/home/widgets/couple_care_card.dart` | `checked` |
| 6 | `lib/state/update_controller.dart` | `checked` | 41 | `lib/features/home/widgets/cycle_dial.dart` | `checked` |
| 7 | `lib/data/app_updater_service.dart` | `checked` | 42 | `lib/features/home/widgets/in_app_update_dialog.dart` | `checked` |
| 8 | `lib/data/auth_repository.dart` | `checked` | 43 | `lib/features/home/widgets/mascot_companion_card.dart` | `checked` |
| 9 | `lib/data/day_repository.dart` | `checked` | 44 | `lib/features/home/widgets/phase_card.dart` | `checked` |
| 10 | `lib/data/invite_code.dart` | `checked` | 45 | `lib/features/home/widgets/self_care_checklist_card.dart` | `checked` |
| 11 | `lib/data/profile_repository.dart` | `checked` | 46 | `lib/features/home/widgets/today_summary_card.dart` | `checked` |
| 12 | `lib/domain/couple_care.dart` | `checked` | 47 | `lib/features/home/widgets/update_banner_card.dart` | `checked` |
| 13 | `lib/domain/couple_interaction.dart` | `checked` | 48 | `lib/features/insights/insights_screen.dart` | `checked` |
| 14 | `lib/domain/couple_streak_calculator.dart` | `checked` | 49 | `lib/features/insights/widgets/cycle_stats_card.dart` | `checked` |
| 15 | `lib/domain/cycle_mascot.dart` | `checked` | 50 | `lib/features/insights/widgets/phase_guide_sheet.dart` | `checked` |
| 16 | `lib/domain/cycle_phase.dart` | `checked` | 51 | `lib/features/insights/widgets/symptoms_frequency_card.dart` | `checked` |
| 17 | `lib/domain/cycle_phase_info.dart` | `checked` | 52 | `lib/features/log/day_log_screen.dart` | `checked` |
| 18 | `lib/domain/cycle_predictor.dart` | `checked` | 53 | `lib/features/log/widgets/category_section.dart` | `checked` |
| 19 | `lib/domain/cycle_profile.dart` | `checked` | 54 | `lib/features/log/widgets/selectable_tile.dart` | `checked` |
| 20 | `lib/domain/date_key.dart` | `checked` | 55 | `lib/features/onboarding/onboarding_screen.dart` | `checked` |
| 21 | `lib/domain/day_entry.dart` | `checked` | 56 | `lib/features/settings/settings_screen.dart` | `checked` |
| 22 | `lib/domain/labels.dart` | `checked` | 57 | `firestore.rules` | `checked` |
| 23 | `lib/domain/personal_care_advisor.dart` | `checked` | 58 | `firestore.indexes.json` | `checked` |
| 24 | `lib/features/auth/auth_gate.dart` | `checked` | 59 | `firebase.json` | `checked` |
| 25 | `lib/features/auth/login_screen.dart` | `checked` | 60 | `firestore-tests/rules.test.mjs` | `checked` |
| 26 | `lib/features/calendar/calendar_screen.dart` | `checked` | 61 | `pubspec.yaml` | `checked` |
| 27 | `lib/features/calendar/day_marker.dart` | `checked` | 62 | `analysis_options.yaml` | `checked` |
| 28 | `lib/features/calendar/prediction_summary.dart` | `checked` | 63 | `android/app/build.gradle.kts` | `checked` |
| 29 | `lib/features/common/widgets/cycle_logo.dart` | `checked` | 64 | `android/app/src/main/AndroidManifest.xml` | `checked` |
| 30 | `lib/features/common/widgets/responsive_bounds.dart` | `checked` | 65 | `android/app/src/main/res/xml/filepaths.xml` | `checked` |
| 31 | `lib/features/couple/couple_space_screen.dart` | `checked` | 66 | `android/app/src/main/kotlin/com/menza/siklus/MainActivity.kt` | `checked` |
| 32 | `lib/features/couple/widgets/add_custom_sticker_dialog.dart` | `checked` | 67 | `web/index.html` | `checked` |
| 33 | `lib/features/couple/widgets/care_sticker_tray.dart` | `checked` | 68 | `web/manifest.json` | `checked` |
| 34 | `lib/features/couple/widgets/couple_profile_edit_dialog.dart` | `checked` | 69 | `scripts/update_version_config.mjs` | `checked` |
| 35 | `lib/features/couple/widgets/love_header_badge.dart` | `checked` | 70 | `scripts/generate_app_icons.py` | `checked` |

*(Excluded per protocol: `build/`, `.dart_tool/`, `firestore-tests/node_modules/`, lockfiles, binary mipmaps/icons, generated `GeneratedPluginRegistrant.java`.)*

---

## 2. Findings by Severity

### P0 — Blockers (Exploitable Security / Data Integrity)

---

#### [P0-1] Unverified In-App APK OTA Download & Install (No HTTPS/Host Allowlist, No SHA-256 Checksum, Cleartext Allowed on API 23–27)

- **Locations:** `lib/data/app_updater_service.dart:129-136,157-189`, `android/app/src/main/AndroidManifest.xml:3,5-9`, `android/app/build.gradle.kts:32`, `scripts/update_version_config.mjs:23-25,81-89`
- **Root Cause (Call Path):**
  1. `AppUpdateController._initialize()` (`lib/state/update_controller.dart:101,128`) -> `CombinedAppUpdaterService.checkForUpdate()` reads `app_config/version` (`firestore.rules:91-93`, publicly readable).
  2. Any non-empty `downloadUrl` with `versionCode > kAppVersionCode` is accepted verbatim (`app_updater_service.dart:132`).
  3. On user tap (`HomeScreen` / `InAppUpdateDialog` / `SettingsScreen`), `downloadUpdate()` passes `_latestReleaseInfo!.downloadUrl` directly to `OtaUpdate().execute(...)` (`app_updater_service.dart:160-164`) without verifying `https://`, without restricting to a trusted release host, and without passing `sha256checksum`.
  4. `AndroidManifest.xml:3` holds `REQUEST_INSTALL_PACKAGES`, while `minSdk` is `23` (`build.gradle.kts:32`) and `AndroidManifest.xml:5-9` omits `android:usesCleartextTraffic="false"` and `android:networkSecurityConfig` — permitting cleartext HTTP downloads/redirects on Android 6.0–8.1 (API 23–27).
- **Failure Scenario:** A network MITM on API 23–27 (or a compromised download host / misconfigured `app_config/version`) can serve an arbitrary malicious APK — including one with a different package ID that bypasses Android's same-signature upgrade check — directly through Siklus's trusted update prompt.
- **Concrete Fix:**
  1. Validate URL scheme (`https`), allowed host/path prefix, and mandatory 64-hex `sha256` checksum before accepting an update:
  ```dart
  // lib/data/app_updater_service.dart
  static const _allowedHosts = {'github.com', 'objects.githubusercontent.com'};
  static final _sha256Pattern = RegExp(r'^[a-fA-F0-9]{64}$');

  bool _isTrustedRelease(AppReleaseInfo release) {
    final uri = Uri.tryParse(release.downloadUrl);
    return uri != null &&
        uri.scheme == 'https' &&
        _allowedHosts.contains(uri.host) &&
        _sha256Pattern.hasMatch(release.sha256);
  }
  // Pass sha256checksum: _latestReleaseInfo!.sha256 to OtaUpdate().execute(...)
  ```
  2. Disable cleartext traffic in `android/app/src/main/AndroidManifest.xml`:
  ```xml
  <application
      android:label="Siklus"
      android:usesCleartextTraffic="false"
      android:allowBackup="false"
      ...>
  ```
  3. Update `scripts/update_version_config.mjs` to require and validate `--downloadUrl` (`https://` + allowed host) and `--sha256`.

---

#### [P0-2] Broken Invite & Profile Membership Authorization: Reusable Codes, Non-Owner Backdoor Minting, Code Enumeration, `removeAll` Duplicate Padding, and Irrevocable Access

- **Locations:** `firestore.rules:18-52,83-89`, `lib/data/profile_repository.dart:52-83`, `lib/data/invite_code.dart:4-9`
- **Root Cause (Call Path):**
  1. **Multi-use unrevoked invites & 5-member cap:** `ProfileRepository.joinWithCode()` (`profile_repository.dart:63-83`) never deletes or marks the invite used (and `firestore.rules:88` forbids non-creators from deleting it). `isValidJoin()` (`firestore.rules:25`) allows `memberUids.size() <= 5` on a 2-person couple app.
  2. **Non-owner backdoor invite creation:** `firestore.rules:85-87` lets *any* `isMember(profileId)` create `invites/{code}` with zero validation on `expiresAt` (can set year 2099), `code` length/charset (can mint a 1-char code `invites/A`), or allowed keys.
  3. **Unthrottled enumeration & expired-invite metadata leak:** `firestore.rules:84` grants `allow get: if signedIn()` without checking `expiresAt > request.time`. With open Email/Password registration (`auth_repository.dart:14-15`) and no Firebase App Check, any signed-in attacker can brute-force 6-char codes (`32^6`) and inspect `{profileId, createdBy, expiresAt}`.
  4. **Duplicate-padding flaw in `removeAll`:** `request.resource.data.memberUids.removeAll(resource.data.memberUids) == [request.auth.uid]` (`firestore.rules:23`) removes *all* copies of existing UIDs, so a joining attacker can submit `['alice','alice','alice','alice','bob']` to fill all 5 slots.
  5. **Irrevocable access:** `profiles/{profileId}` has no `allow delete`, and `update` forbids removing any UID (`firestore.rules:24,38-50`). Once a partner or intruder joins, the owner can never revoke their read/write access to `/days/*` (menstrual logs, sexual activity, personal notes) or `/interactions/*`.
- **Failure Scenario:** An ex-partner or attacker who intercepts one invite code gains permanent, irrevocable access to all reproductive health logs and can mint a 1-character invite expiring in 2099 to admit 3 more accounts without the owner's consent.
- **Concrete Fix:**
  ```javascript
  // firestore.rules
  function isOwner(profileId) {
    return signedIn()
      && get(/databases/$(database)/documents/profiles/$(profileId)).data.ownerUid == request.auth.uid;
  }

  match /profiles/{profileId} {
    function isValidJoin() {
      let code = request.resource.data.joinedWithCode;
      let invite = get(/databases/$(database)/documents/invites/$(code)).data;
      return request.resource.data.diff(resource.data).affectedKeys().hasOnly(['memberUids', 'joinedWithCode'])
        && request.resource.data.memberUids.size() == resource.data.memberUids.size() + 1
        && request.resource.data.memberUids.size() <= 2
        && request.resource.data.memberUids.removeAll(resource.data.memberUids) == [request.auth.uid]
        && resource.data.memberUids.removeAll(request.resource.data.memberUids).size() == 0
        && invite.profileId == profileId
        && invite.expiresAt > request.time
        && invite.usedBy == null;
    }

    function isOwnerRemovingPartner() {
      return request.auth.uid == resource.data.ownerUid
        && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['memberUids'])
        && request.resource.data.memberUids == [resource.data.ownerUid];
    }

    function isPartnerLeaving() {
      return request.auth.uid in resource.data.memberUids
        && request.auth.uid != resource.data.ownerUid
        && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['memberUids'])
        && resource.data.memberUids.removeAll(request.resource.data.memberUids) == [request.auth.uid]
        && request.resource.data.memberUids.removeAll(resource.data.memberUids).size() == 0;
    }

    allow delete: if signedIn() && resource.data.ownerUid == request.auth.uid;
    allow update: if signedIn() && (
      /* existing field updates */ || isValidJoin() || isOwnerRemovingPartner() || isPartnerLeaving()
    );
  }

  match /invites/{code} {
    allow get: if signedIn() && resource.data.expiresAt > request.time && resource.data.usedBy == null;
    allow create: if signedIn()
      && code.matches('^[A-HJ-NP-Z2-9]{8,12}$')
      && request.resource.data.keys().hasOnly(['profileId', 'createdBy', 'expiresAt', 'usedBy'])
      && request.resource.data.createdBy == request.auth.uid
      && request.resource.data.usedBy == null
      && request.resource.data.expiresAt > request.time
      && request.resource.data.expiresAt <= request.time + duration.value(24, 'h')
      && isOwner(request.resource.data.profileId);
    allow update: if signedIn()
      && resource.data.usedBy == null
      && resource.data.expiresAt > request.time
      && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['usedBy'])
      && request.resource.data.usedBy == request.auth.uid;
    allow delete: if signedIn() && resource.data.createdBy == request.auth.uid;
  }
  ```
  Upgrade `generateInviteCode` (`lib/data/invite_code.dart`) to 8+ characters, consume `usedBy` inside the `joinWithCode` `WriteBatch`, and add an "Unlink / Keluar dari Pasangan" UI action in Settings.

---

### P1 — High (Real Edge-Case Bugs, Security/Integrity Gaps, Resource Leaks, Hot-Path Bottlenecks)

---

#### [P1-1] Hidden-Tab Auto-Read Bug (`IndexedStack` + `CoupleSpaceScreen.build`), Unmounted `ref.read`, and Unchunked `WriteBatch` (>500 Limit)

- **Locations:** `lib/features/home/home_shell.dart:37-45`, `lib/features/couple/couple_space_screen.dart:365-374`, `lib/data/profile_repository.dart:245-268`
- **Root Cause (Call Path):**
  1. `HomeShell` mounts all 4 tabs permanently inside `IndexedStack` (`home_shell.dart:37-45`).
  2. Whenever `coupleInteractionsProvider` emits an unread partner message, the hidden `CoupleSpaceScreen._buildConnectedView` rebuilds and schedules `addPostFrameCallback((_) => ref.read(profileRepositoryProvider).markInteractionsAsRead(...))` (`couple_space_screen.dart:367-374`) with **no visibility check**, **no in-flight guard**, **no `context.mounted` check**, and **no `.catchError(...)`**.
  3. `ProfileRepository.markInteractionsAsRead()` (`profile_repository.dart:249-266`) queries `.where('isRead', isEqualTo: false).get()` with no `.limit()` and puts all partner docs into a single Firestore `WriteBatch` (hard-limited to 500 ops).
- **Failure Scenario:** While the user is on Beranda (`_index == 0`), incoming partner stickers are silently marked `isRead: true` before the user ever opens Tab 2 — instantly clearing the bottom-nav `Badge` and sending false `"Dibaca"` receipts. Rapid rebuilds trigger duplicate Firestore read/write storms; unmounting throws `StateError: Cannot use "ref" after the widget was disposed`; >500 unread messages permanently fail `batch.commit()` with `invalid-argument`.
- **Concrete Fix:** Pass `bool isVisible` from `HomeShell` (or trigger marking in `HomeShell.onDestinationSelected` when switching to index `2` and in standalone route `CoupleSpaceScreen` `initState`/listener), guard with an in-flight flag + `mounted` check + `.catchError`, and pass already-streamed unread incoming IDs into chunked batches (`<= 450` per `WriteBatch`):
  ```dart
  Future<int> markInteractionsAsReadByIds({
    required String profileId,
    required List<String> interactionIds,
  }) async {
    if (interactionIds.isEmpty) return 0;
    const chunkSize = 450;
    for (var i = 0; i < interactionIds.length; i += chunkSize) {
      final chunk = interactionIds.sublist(
        i,
        (i + chunkSize > interactionIds.length) ? interactionIds.length : i + chunkSize,
      );
      final batch = _db.batch();
      for (final id in chunk) {
        batch.update(
          _db.collection('profiles').doc(profileId).collection('interactions').doc(id),
          {'isRead': true},
        );
      }
      await batch.commit();
    }
    return interactionIds.length;
  }
  ```

---

#### [P1-2] `CombinedAppUpdaterService.downloadUpdate` Leaks `StreamSubscription`, Can Hang Forever, Swallows Shorebird Failures, and Retains Stale `_latestReleaseInfo`

- **Locations:** `lib/data/app_updater_service.dart:115-202`, `lib/state/update_controller.dart:204-242`
- **Root Cause (Call Path):**
  1. `downloadUpdate()` (`app_updater_service.dart:160-188`) calls `OtaUpdate().execute(...).listen(...)` without storing or cancelling the `StreamSubscription`. It omits `onDone` and ignores `OtaStatus.CANCELED`, `OtaStatus.CHECKSUM_ERROR`, `OtaStatus.INSTALLATION_ERROR`, and `OtaStatus.INSTALLATION_DONE`.
  2. Shorebird fallback (`lines 197-201`) wraps `await _updater.update()` in `try { ... } catch (_) {}`, swallowing every failure.
  3. `checkForUpdate()` (`lines 115-150`) never resets `_latestReleaseInfo = null` before checking, so a stale Firestore release persists if a subsequent check falls through to Shorebird.
- **Failure Scenario:** If a download is cancelled or the platform stream closes without one of the 5 handled statuses, `await completer.future` hangs indefinitely — locking `AppUpdateController` in `AppUpdatePhase.downloading` (`isBusy == true`) until the app is killed. On Shorebird update failure, `AppUpdateController` falsely displays `'Pembaruan selesai diunduh!'`.
- **Concrete Fix:**
  ```dart
  // At start of checkForUpdate():
  _latestReleaseInfo = null;

  // In downloadUpdate():
  StreamSubscription<OtaEvent>? sub;
  try {
    sub = OtaUpdate()
        .execute(_latestReleaseInfo!.downloadUrl,
            destinationFilename: 'siklus-release.apk',
            sha256checksum: _latestReleaseInfo!.sha256)
        .listen(
          (event) {
            switch (event.status) {
              case OtaStatus.DOWNLOADING:
                onProgress?.call(int.tryParse(event.value ?? '0') ?? 0);
              case OtaStatus.INSTALLING || OtaStatus.INSTALLATION_DONE:
                onProgress?.call(100);
                if (!completer.isCompleted) completer.complete();
              default:
                if (!completer.isCompleted) {
                  completer.completeError(
                    Exception('OTA gagal (${event.status}): ${event.value}'),
                  );
                }
            }
          },
          onError: (Object err) {
            if (!completer.isCompleted) completer.completeError(err);
          },
          onDone: () {
            if (!completer.isCompleted) {
              completer.completeError(Exception('Stream pembaruan terputus.'));
            }
          },
          cancelOnError: true,
        );
    await completer.future;
  } finally {
    await sub?.cancel();
  }
  // In Shorebird fallback: remove empty catch (_) {} and let exceptions propagate.
  ```

---

#### [P1-3] Cold-Start Daily Log Overwrite, Stale-Snapshot Read-Modify-Write Races, and Silent Write Error Swallowing

- **Locations:** `lib/features/home/home_screen.dart:57-86,143-157,464-478`, `lib/features/log/day_log_screen.dart:80-134`, `lib/data/day_repository.dart:19-27`, `lib/data/profile_repository.dart:177-189,200-212`
- **Root Cause (Call Path):**
  1. `HomeScreen` defaults `entries` to `const []` while `dayEntriesProvider` is `AsyncLoading` (`home_screen.dart:143`), leaving `todayEntry == null` while `SelfCareChecklistCard` is enabled (`lines 465-476`). Tapping a mission constructs a blank `DayEntry(date: todayKey)` and calls `DayRepository.saveDay()`, which performs a full-document `ref.set(...)` (`day_repository.dart:22`). Rapidly toggling 2 missions also overwrites the first toggle using the stale `todayEntry` captured in `build()`.
  2. `DayLogScreen.initState` (`day_log_screen.dart:83`) reads `dayEntriesProvider.valueOrNull` once. Opening before initial stream load starts all fields empty; saving overwrites/deletes Firestore data. `unawaited(saveDay(...).catchError((e) => debugPrint(...)))` (`lines 121-133`) silently drops write failures.
  3. `ProfileRepository.deleteCustomSticker()` (`profile_repository.dart:200-212`) and `replyInteraction()` (`lines 177-189`) perform non-atomic `get()` -> `update()` without a Firestore transaction.
- **Failure Scenario:** Tapping a self-care mission during cold start permanently erases today's logged flow, symptoms, moods, sexual activity, and journal note. Concurrent sticker/reply edits silently drop partner updates, and Firestore permission/validation errors fail invisibly.
- **Concrete Fix:**
  - Disable `SelfCareChecklistCard` while `dayEntriesProvider.isLoading`, and update `selfCareCompleted` using a dedicated `DayRepository.toggleSelfCareMission(...)` transaction (or `FieldValue.arrayUnion`/`arrayRemove` with `SetOptions(merge: true)`).
  - Hydrate `DayLogScreen` when `dayEntriesProvider` transitions from loading to data (if user hasn't edited yet), and surface `saveDay` errors via a global `ScaffoldMessengerKey` SnackBar.
  - Wrap `deleteCustomSticker` (or switch to `FieldValue.arrayRemove([sticker.toMap()])`) and `replyInteraction`'s `lastInteraction` sync inside `FirebaseFirestore.runTransaction(...)`.

---

#### [P1-4] Unvalidated Firestore Schemas (`interactions`, `days`, `profiles`, `users`) Allow Partner Impersonation, History Tampering, and Poison-Pill Client Crashes

- **Locations:** `firestore.rules:14-16,32-52,54-80`, `lib/domain/date_key.dart:9-12`, `lib/domain/cycle_profile.dart:71-115`, `lib/domain/couple_interaction.dart:99-113`, `lib/domain/day_entry.dart:89-100`, `lib/features/couple/widgets/care_sticker_tray.dart:353-400`
- **Root Cause (Call Path):**
  1. `interactions/{interactionId}` (`firestore.rules:78-80`) grants `allow read, write: if isMember(profileId);` with zero validation of `senderUid`, keys, types, lengths, or immutability; `quickLoveNoteInput` (`care_sticker_tray.dart:353`) also lacks `maxLength`.
  2. `days/{date}` (`firestore.rules:70-75`) checks `date == date` but not `date.matches('^[0-9]{4}-[0-9]{2}-[0-9]{2}$')`, leaves `symptoms`/`moods`/`selfCareCompleted` sizes unbounded, and skips enum allowlists. Writing `days/invalid` with `flow: 'medium'` passes rules and crashes `parseDateKey()` (`date_key.dart:9-12`) via `RangeError`/`FormatException` inside `predictionProvider`.
  3. `profiles/{profileId}` (`firestore.rules:32-50`) and `users/{uid}` (`lines 14-16`) perform zero field-type/range/size checks, while `CycleProfile.fromMap` (`cycle_profile.dart:101-106`), `CoupleInteraction.fromMap` (`couple_interaction.dart:102-111`), `DayEntry.fromMap` (`day_entry.dart:90,98-99`), and `watchActiveProfileId` (`profile_repository.dart:30`) use hard `as String`/`as num`/`as bool` casts.
- **Failure Scenario:** A single malformed or maliciously crafted doc (e.g., `days/bad`, `defaultCycleLength: "x"`, or spoofed `senderUid` / `createdAt: "9999-..."` on an interaction) crashes the stream providers for all members, locking them out of Home, Calendar, Insights, and Couple Space, or allows impersonating/deleting the partner's timeline history.
- **Concrete Fix:**
  - Split `interactions` rules into `create` (enforce `senderUid == request.auth.uid`, allowed keys, `isRead == false`, `reply* == null`, string length caps, `createdAt == request.time`), `update` (only non-sender updating `['isRead','replyEmoji','replyText','repliedAt']`), and disallow arbitrary deletes.
  - In `days/{date}`, enforce `date.matches('^[0-9]{4}-[0-9]{2}-[0-9]{2}$')`, `updatedAt == request.time`, list size caps (`<= 10` / `<= 20`), and enum allowlists.
  - In `profiles/{profileId}` and `users/{uid}`, enforce types, string lengths (`<= 80`), numeric ranges (`15..60`, `1..15`), and `customStickers.size() <= 50`.
  - Harden `parseDateKey` (add `tryParseDateKey`), `CycleProfile.fromMap`, `DayEntry.fromMap`, and `CoupleInteraction.fromMap` against unexpected field types instead of crashing the entire stream.

---

#### [P1-5] Silent Fallback to Debug Signing Key in Android Release Builds & Missing R8 Minification

- **Locations:** `android/app/build.gradle.kts:38-62`
- **Root Cause (Call Path):** `buildTypes.release` checks `if (releaseConfig.storeFile?.exists() == true)` and otherwise silently falls back to `signingConfigs.getByName("debug")` (`lines 56-60`). Neither `isMinifyEnabled` nor `isShrinkResources` is enabled.
- **Failure Scenario:** Running `flutter build apk --release` on any CI runner or machine missing `android/key.properties` or `siklus-release-key.jks` silently succeeds with a debug-signed APK, breaking Android signing trust and OTA upgrade continuity against production installs while shipping unminified code.
- **Concrete Fix:**
  ```kotlin
  // android/app/build.gradle.kts
  buildTypes {
      release {
          val releaseConfig = signingConfigs.getByName("release")
          val isReleaseTask = gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
          if (isReleaseTask && releaseConfig.storeFile?.exists() != true) {
              throw GradleException("Missing valid release keystore in android/key.properties")
          }
          signingConfig = releaseConfig
          isMinifyEnabled = true
          isShrinkResources = true
          proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
      }
  }
  ```

---

#### [P1-6] Sensitive Reproductive Health Data Exposed via Android Auto Backup & Unbounded Offline Cache Never Cleared on Sign-Out

- **Locations:** `android/app/src/main/AndroidManifest.xml:5-9`, `lib/main.dart:13-16`, `lib/data/auth_repository.dart:19`, `lib/features/settings/settings_screen.dart:533`
- **Root Cause (Call Path):**
  1. `AndroidManifest.xml` omits `android:allowBackup="false"`, enabling Android Auto Backup of private app databases by default.
  2. `lib/main.dart:13-16` sets `cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED`, disabling Firestore's LRU garbage collection.
  3. `AuthRepository.signOut()` (`auth_repository.dart:19`) only signs out Firebase Auth without clearing Firestore's persistent disk cache.
- **Failure Scenario:** Intimate menstrual, sexual activity, and journal records are backed up outside user control, accumulate unboundedly on disk/IndexedDB, and remain on local storage after signing out on a shared device.
- **Concrete Fix:** Set `android:allowBackup="false"` (and `dataExtractionRules`/`fullBackupContent` exclusions) in `AndroidManifest.xml`; bound `cacheSizeBytes` (e.g., `50 * 1024 * 1024`); and clear user-scoped Firestore cache cleanly on sign-out (or isolate cache reset before re-login).

---

#### [P1-7] `CoupleProfileEditDialog` Crashes (`AssertionError`) in `showDatePicker` When `anniversaryDate` Is Out of `[1970, today]` + Missing `mounted` Check

- **Locations:** `lib/features/couple/widgets/couple_profile_edit_dialog.dart:181-191`
- **Root Cause (Call Path):** Opened from `LoveHeaderBadge` (`love_header_badge.dart:52`) and `SettingsScreen` (`settings_screen.dart:300`). Tapping `pickAnniversaryDateBtn` calls `showDatePicker(initialDate: _selectedDate ?? today, firstDate: DateTime(1970), lastDate: today)` without clamping `initialDate` into `[firstDate, lastDate]`, and calls `setState` after `await` without checking `if (!mounted) return;`.
- **Failure Scenario:** If a partner in WIT (UTC+9) sets today's anniversary date and the user in WIB (UTC+7) opens the picker before local midnight — or if `todayProvider` (frozen at app startup per `providers.dart:37`) lags past midnight — `_selectedDate.isAfter(today)` triggers Flutter's `AssertionError` crash.
- **Concrete Fix:**
  ```dart
  final firstDate = DateTime(1970);
  final rawInitial = _selectedDate ?? today;
  final initialDate = rawInitial.isBefore(firstDate)
      ? firstDate
      : (rawInitial.isAfter(today) ? today : rawInitial);
  final picked = await showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: today,
  );
  if (!mounted || picked == null) return;
  setState(() => _selectedDate = picked);
  ```

---

#### [P1-8] Unmounted `setDialogState` Calls After Async Gaps in Both `_joinWithCode` Dialogs & Undisposed `TextEditingController` Leak in `SettingsScreen`

- **Locations:** `lib/features/settings/settings_screen.dart:97-238` (`lines 100,212-222`), `lib/features/couple/couple_space_screen.dart:101-230` (`lines 203-208,227-229`)
- **Root Cause (Call Path):** Both `_joinWithCode` dialogs use `showDialog` (`barrierDismissible: true`) with `StatefulBuilder`:
  1. `settings_screen.dart:100` allocates `TextEditingController()` and **never calls `dispose()`**.
  2. In both `couple_space_screen.dart:204` and `settings_screen.dart:213,218`, `catch` branches call `setDialogState(...)` after `await joinWithCode(...)` without verifying `dialogContext.mounted` / `ctx.mounted`.
  3. In `couple_space_screen.dart:227-229`, `finally { textController.dispose(); }` fires when the barrier is dismissed while `joinWithCode` may still be in flight.
- **Failure Scenario:** Every open/close of Settings' join dialog leaks a `TextEditingController`. Dismissing either dialog while `joinWithCode` is pending (e.g., slow/offline network) causes `FlutterError: setState() called after dispose()` when the Future rejects.
- **Concrete Fix:** Extract a single shared `JoinWithCodeDialog extends ConsumerStatefulWidget` (used by both `SettingsScreen` and `CoupleSpaceScreen`) that disposes `_controller` in `State.dispose()`, disables dismiss while `_isSubmitting`, and guards all post-`await` `setState` calls with `if (!mounted) return;`.

---

#### [P1-9] `ProfileRepository.joinWithCode` Rejects Existing Members with `permission-denied` (Shown as "No Internet") & Orphans Previous Profile

- **Locations:** `lib/data/profile_repository.dart:63-83`, `firestore.rules:19-52`, `lib/features/settings/settings_screen.dart:217-221`, `lib/features/onboarding/onboarding_screen.dart:56-57`
- **Root Cause (Call Path):**
  1. `joinWithCode()` always writes `{'memberUids': FieldValue.arrayUnion([uid]), 'joinedWithCode': code}`. In `firestore.rules`, existing-member updates (`lines 37-50`) reject `'joinedWithCode'`, while `isValidJoin()` (`line 23`) requires `removeAll(...) == [request.auth.uid]` (which evaluates to `[]` if `uid` is already a member). Both rule branches reject with `permission-denied`, which `SettingsScreen` and `OnboardingScreen` catch as `'Gagal terhubung. Pastikan internet aktif.'`.
  2. `joinWithCode()` (`lines 70,75`) performs unchecked casts `(data['expiresAt'] as Timestamp)` and `data['profileId'] as String`.
  3. Overwriting `users/{uid}.activeProfileId` (`line 81`) discards any existing profile ID the user owned with no confirmation or way to switch back.
- **Failure Scenario:** A user testing their own invite code or attempting to re-join a profile gets a false "no internet" error; a user who already logged months of cycles and taps "Gabung dengan kode" permanently orphans access to their previous profile.
- **Concrete Fix:** Safely type-check `expiresAt`/`profileId`, detect `FirebaseException(code: 'permission-denied')` -> throw an explicit `JoinException` (and check if already on that `profileId` before writing), warn before overwriting an existing profile with logged data, and store a `profileIds` history or support switching back to owned profiles.

---

#### [P1-10] Local (Non-UTC) ISO-8601 Timestamps Break Cross-Timezone Timeline & Streak Ordering, and Streak/Unread Counts Are Silently Capped at 50 Interactions

- **Locations:** `lib/data/profile_repository.dart:97-108,124,164`, `lib/domain/couple_interaction.dart:94-95,143-163`, `lib/domain/couple_streak_calculator.dart:26-28`, `lib/features/couple/widgets/love_timeline_card.dart:19-34`, `lib/state/providers.dart:78-89`, `lib/features/couple/widgets/love_header_badge.dart:58,88-91`
- **Root Cause (Call Path):**
  1. `sendInteraction()` and `replyInteraction()` store `(now ?? DateTime.now()).toIso8601String()` (local wall-clock time without timezone offset; 6 fractional digits on VM vs 3 on Web), and `watchInteractions()` orders lexicographically on that string (`orderBy('createdAt', descending: true)`). `CoupleStreakCalculator` calls `dateKey(item.createdAt)` without `.toLocal()`.
  2. `coupleInteractionsProvider` uses `watchInteractions(id, limit: 50)`. Both `CoupleStreakCalculator.calculateStreak` and `unreadCoupleInteractionsCountProvider` operate only on this 50-item window.
- **Failure Scenario:** A couple split across WIB (UTC+7) and WITA (UTC+8) sees messages sorted out of chronological order and `'Baru saja'` displayed for an entire hour on newer-offset messages. An active couple sending 10 stickers/day silently caps their streak at 5 days regardless of actual consecutive days.
- **Concrete Fix:** Store `createdAt` / `repliedAt` as Firestore `Timestamp` (`FieldValue.serverTimestamp()` / `Timestamp.fromDate(dt.toUtc())`), convert `.toLocal()` on read, clamp negative durations in `_formatTime`, and persist/update streak metadata (`currentStreak`, `lastInteractionDateKey`) on `profiles/{profileId}` (or query streak separately from the 50-item feed).

---

#### [P1-11] `CyclePrediction.currentPhase` Falsely Reports `luteal` With Zero Data, Future Flow Entries Corrupt Predictions, and Single-Day Ongoing Period Shrinks `avgPeriodLength` to 1

- **Locations:** `lib/domain/cycle_predictor.dart:50-69,78-91,113`, `lib/features/calendar/calendar_screen.dart:117,131-137`, `lib/features/home/home_screen.dart:159-176`, `lib/features/home/widgets/cycle_dial.dart:72-75`
- **Root Cause (Call Path):**
  1. `CyclePrediction.currentPhase(today)` (`cycle_predictor.dart:56-69`) unconditionally returns `CyclePhase.luteal` when `periods.isEmpty`.
  2. `CalendarScreen` allows logging flow up to `today.year + 2`, and `CyclePredictor.detectPeriods` (`lines 78-91`) includes future period dates.
  3. `CyclePredictor.predict` (`line 113`) computes `avgPeriod = _avgLast(periods.map((p) => p.length).toList())` even when only a single 1-day ongoing period exists, immediately dropping `avgPeriodLength` from `defaultPeriodLength` (5) to `1`.
- **Failure Scenario:** Brand-new users with zero logs see `"Luteal"` and PMS guidance on `HomeScreen`. Logging flow on a future date breaks `cycleDayNumber(today)` (`null`) and shifts predicted ovulation/next period. Logging Day 1 of a first period collapses predicted next period duration to 1 day.
- **Concrete Fix:** Return nullable `CyclePhase?` when `periods.isEmpty` and show an onboarding/empty guidance state; exclude `day.isAfter(dateOnly(today))` in `detectPeriods` (or disallow flow on future dates in `DayLogScreen`); and exclude an in-progress period ending on `today` (or require >=1 completed period) when overriding `defaultPeriodLength`.

---

#### [P1-12] Unpaused Offscreen Infinite Animations in `IndexedStack` + Missing `RepaintBoundary` + Broad Riverpod Watches Causing Full-Tree Rebuild Cascades

- **Locations:** `lib/features/home/home_shell.dart:37-45`, `lib/features/home/widgets/mascot_companion_card.dart:38-45,223-242`, `lib/features/couple/widgets/love_header_badge.dart:30-42,142-156`, `lib/features/home/widgets/cycle_dial.dart:97-106,215-221`, `lib/state/providers.dart:67-76`, `lib/domain/cycle_profile.dart:5-119`, `lib/domain/cycle_predictor.dart:12-70`, `lib/features/home/home_screen.dart:178`, `lib/features/settings/settings_screen.dart:246`
- **Root Cause (Call Path):**
  1. `HomeShell`'s `IndexedStack` keeps all 4 tabs ticking without `TickerMode(enabled: _index == i)`, so `MascotCompanionCard._floatController` and `LoveHeaderBadge._pulseController` run at 60–120fps even when on Calendar or Settings. Neither animation nor `CycleDial` (which draws `MaskFilter.blur` at `cycle_dial.dart:220`) is isolated in a `RepaintBoundary`.
  2. `predictionProvider` (`providers.dart:69`) watches the full `activeProfileProvider` (which lacks `==`/`hashCode`) instead of selecting `(defaultCycleLength, defaultPeriodLength)`, re-running `CyclePredictor.predict()` on every sticker/signal/mascot update and notifying all tabs because `CyclePrediction` also lacks `==`/`hashCode`.
  3. `HomeScreen` (`home_screen.dart:178`) and `SettingsScreen` (`settings_screen.dart:246`) watch the entire `appUpdateControllerProvider` at the root of `build()`, triggering 100+ full-screen rebuilds across two tabs during OTA download progress ticks (`0..100`).
- **Failure Scenario:** Continuous battery drain on idle tabs, per-frame blur re-rasterization on `HomeScreen`, and jank during OTA downloads or couple interactions.
- **Concrete Fix:** Wrap each `IndexedStack` child in `TickerMode(enabled: _index == i, child: ...)`; wrap `MascotCompanionCard`'s `AnimatedBuilder`, `LoveHeaderBadge`'s `ScaleTransition`, and `CycleDial`'s `CustomPaint` in `RepaintBoundary`; use `.select(...)` in `predictionProvider` and `SettingsScreen`; implement `==`/`hashCode` on `CycleProfile`, `Period`, and `CyclePrediction`; and make `UpdateBannerCard` watch `appUpdateControllerProvider` internally.

---

#### [P1-13] Unbounded Real-Time Watch on `profiles/{profileId}/days` Re-Deserializes Full History on Every Write

- **Locations:** `lib/data/day_repository.dart:12-14`, `lib/state/providers.dart:61-65`
- **Root Cause (Call Path):** `DayRepository.watchAll(profileId)` attaches a live `.snapshots()` stream to the entire `days` subcollection with no date-range bound or limit, re-mapping all documents on every snapshot emission (including every self-care mission checkbox toggle on `HomeScreen`).
- **Failure Scenario:** For multi-year users (365–1,800+ logged days), cold-start Firestore read billing, memory footprint, and per-write CPU recomputation (`predictionProvider`, `CalendarScreen` map rebuild, `SymptomsFrequencyCard`) grow linearly without bound (`O(N)` per write).
- **Concrete Fix:** Bound the live stream to a rolling window (e.g., last 18 months via `.where('date', isGreaterThanOrEqualTo: cutoffKey)`) for active predictions/home/insights, and fetch older months on demand when the user navigates the calendar into earlier years.

---

#### [P1-14] Hardcoded App Version Constants, Drifting Release Script, Ignored `forceUpdate` Flag, & Broken Update State Transitions

- **Locations:** `lib/data/app_updater_service.dart:9-10,19,26,34`, `scripts/update_version_config.mjs:7-12,15-51,81-89`, `lib/state/update_controller.dart:131-148,204-213`, `lib/features/home/widgets/in_app_update_dialog.dart:29-43,126-129`, `lib/features/home/widgets/update_banner_card.dart:36-39,110-116,162-170`, `lib/features/settings/settings_screen.dart:16-27`
- **Root Cause (Call Path):**
  1. `kAppVersion = '1.0.3'` and `kAppVersionCode = 4` (`app_updater_service.dart:9-10`) are manually duplicated from `pubspec.yaml:19`, while `scripts/update_version_config.mjs:7-11` already drifted (`versionCode: 2`, `versionName: '1.0.1'`, `downloadUrl: ''`) and lacks CLI argument validation (missing flag value or non-integer `--versionCode` patches `"NaN"` / `""` directly into production `app_config/version`).
  2. `AppReleaseInfo.forceUpdate` is parsed (`line 34`) but has **0 readers**: `InAppUpdateDialog` (`line 31,126`) and `UpdateBannerCard` (`line 110`) always allow dismissal.
  3. `AppUpdateController.checkForUpdates()` and `downloadAndApplyPatch()` lack `if (state.isBusy) return state;` re-entrancy guards.
  4. In `restartRequired`, `UpdateBannerCard` wires `'Pasang Sekarang'` to `downloadAndApplyPatch()` (re-downloading from 0%), while `SettingsScreen._handleUpdateAction` (`line 25`) falls into `else` and calls `checkForUpdates()`, resetting `restartRequired` back to `updateAvailable`.
- **Failure Scenario:** Forgetting to bump `kAppVersionCode` causes an infinite self-update loop; running `update_version_config.mjs` without `--downloadUrl` breaks updates for all users; mandatory security updates (`forceUpdate: true`) can be dismissed with one tap; tapping `"Pasang Sekarang"` re-downloads the whole APK.
- **Concrete Fix:** Source version/build dynamically via `package_info_plus` (or build-time `--dart-define` read from `pubspec.yaml`); fail fast on missing/invalid CLI flags in `update_version_config.mjs`; add `if (state.isBusy) return state;` guards; enforce `forceUpdate` with `barrierDismissible: false`, `PopScope(canPop: false)`, and hidden dismiss buttons; and handle `restartRequired` distinctly from `updateAvailable`.

---

### P2 — Medium (Maintainability, UX Edge Cases, Static Analysis, Bundle Hygiene)

---

#### [P2-1] Failing `flutter analyze` Lint Diagnostics (`prefer_interpolation_to_compose_strings`)

- **Locations:** `lib/features/settings/settings_screen.dart:342,360`
- **Root Cause:** String concatenation with `+` (`'🌸 ' + (...)` and `'💙 ' + (...)`) violates `flutter_lints` (`prefer_interpolation_to_compose_strings`), causing `flutter analyze` to exit with code `1`.
- **Failure Scenario:** CI/pre-commit static analysis gates fail on clean checkouts.
- **Concrete Fix:** Replace with `'🌸 ${profile.name.isNotEmpty ? profile.name : '-'}'` and `'💙 ${profile.partnerName.isNotEmpty ? profile.partnerName : 'Belum diatur'}'`.

---

#### [P2-2] Blank Summary Card When Only `selfCareCompleted` Is Logged & No Deletion UI for Custom Reply Stickers

- **Locations:** `lib/domain/day_entry.dart:41-49`, `lib/features/home/widgets/today_summary_card.dart:22,60-121`, `lib/features/calendar/calendar_screen.dart:179-258`, `lib/features/couple/widgets/add_custom_sticker_dialog.dart:239-247`, `lib/features/couple/widgets/care_sticker_tray.dart:231-232`, `lib/features/couple/widgets/love_timeline_card.dart:312-333`
- **Root Cause:** (1) `DayEntry.isEmpty` returns `false` when `selfCareCompleted.isNotEmpty`, so `TodaySummaryCard` and `CalendarScreen` skip their empty placeholder and render an empty `Wrap` with no self-care chip. (2) `AddCustomStickerDialog` lets users create `isReply: true` stickers, but `CareStickerTray` only lists `!s.isReply` and `LoveTimelineCard` renders reply stickers as plain `ActionChip`s with no delete button.
- **Failure Scenario:** Checking a single self-care mission produces a blank summary box on Home and Calendar; custom reply stickers can never be deleted once created.
- **Concrete Fix:** Render a `'${entry.selfCareCompleted.length} misi self-care'` chip in both summary views, and expose a delete/manage action for custom reply stickers in `CareStickerTray` or `LoveTimelineCard`.

---

#### [P2-3] Missing Sign-Out on `OnboardingScreen`, Stale-Profile Trap in `AuthGate`, & Unmounted `WidgetRef` After `showModalBottomSheet`

- **Locations:** `lib/features/onboarding/onboarding_screen.dart:71-329`, `lib/features/auth/auth_gate.dart:20-25`, `lib/features/home/widgets/mascot_companion_card.dart:60-127`, `lib/features/home/home_screen.dart:331-335`
- **Root Cause:** (1) `OnboardingScreen` has no sign-out button. (2) `AuthGate` routes to `HomeShell` whenever `activeProfileIdProvider != null`, even if `activeProfileProvider` resolves to `null` or `permission-denied`. (3) `_MascotCompanionCardState._openMascotPicker` calls `widget.onSelectMascot(chosen)` after `await showModalBottomSheet(...)` without checking `if (!mounted) return;`, invoking `ref.read` in `HomeScreen._updateMascot`.
- **Failure Scenario:** A user who signs into the wrong account before onboarding cannot log out; a deleted/unreadable `activeProfileId` leaves the user stuck in a broken `HomeShell`; unmounting while the mascot sheet is open throws `StateError: Cannot use "ref" after the widget was disposed`.
- **Concrete Fix:** Add a `"Keluar"` button to `OnboardingScreen`, handle `activeProfileProvider == null`/error recovery in `AuthGate`, and add `if (!mounted) return;` after `await showModalBottomSheet(...)` in `MascotCompanionCard`.

---

#### [P2-4] UTF-16 Surrogate-Pair Splitting on Emoji Strings

- **Locations:** `lib/features/couple/widgets/care_sticker_tray.dart:51-53`, `lib/features/couple/widgets/love_header_badge.dart:69-82`, `lib/features/couple/widgets/love_timeline_card.dart:115`
- **Root Cause:** `sticker.text.substring(0, 14)` and `name[0]` index UTF-16 code units instead of Unicode grapheme clusters (`Characters`).
- **Failure Scenario:** A custom sticker with an emoji at code unit 14, or a display name starting with an emoji, splits a surrogate pair and renders a corrupted replacement character (`\uFFFD`).
- **Concrete Fix:** Use `sticker.text.characters.take(14)` and `name.characters.first.toUpperCase()`.

---

#### [P2-5] Duplicated Boundary Code, Divergent Domain Labels, Circular Domain Import, & Incomplete Rebrand (`CycleApp` vs `Siklus`)

- **Locations:**
  - Duplicated invite/join dialogs: `lib/features/settings/settings_screen.dart:36-238` vs `lib/features/couple/couple_space_screen.dart:15-230`
  - Divergent labels: `lib/features/log/day_log_screen.dart:34-78` vs `lib/domain/labels.dart:3-51` (`'Spotting'` vs `'Bercak'`, `'Deras'` vs `'Berat'`, `'Folikular'` vs `'Folikuler'`)
  - Circular import: `lib/domain/couple_care.dart:1` <-> `lib/domain/couple_interaction.dart:1`
  - Incomplete rebrand: `lib/app.dart:9,16,29`, `lib/features/auth/login_screen.dart:85`, `lib/features/onboarding/onboarding_screen.dart:82`, `web/index.html:21,26,32`, `web/manifest.json:2-8`, `pubspec.yaml:2`
  - Cross-feature coupling & duplicated helpers: `SettingsScreen:9` importing `../calendar/prediction_summary.dart`, `TodaySummaryCard:6` navigating directly to `InsightsScreen`, `CareStickerTray:32-55` switching on hardcoded sticker IDs, `DayLogScreen:160` missing locale fallback present in `HomeScreen`/`CalendarScreen`/`CycleStatsCard`, `CycleProfile` + `DayEntry` duplicating `_enumOrNull`
- **Failure Scenario:** Edits to one copy drift from the other (already evidenced by the `SettingsScreen` controller leak, divergent labels, and contradictory app branding `"Siklus"` vs `"CycleApp"`).
- **Concrete Fix:** Extract shared `InviteCodeDialog`/`JoinWithCodeDialog`, consolidate all labels into `lib/domain/labels.dart`, remove the circular `export` in `couple_interaction.dart`, finish renaming `CycleApp` -> `Siklus` (including web title/manifest/theme colors), and split `ProfileRepository` by responsibility (`ProfileRepository`, `InviteRepository`, `CoupleInteractionRepository`).

---

#### [P2-6] Raw Exception Leakage in UI, Missing Firebase App Check, & Over-Privileged Local CLI Token in Release Script

- **Locations:** `lib/features/auth/auth_gate.dart:17,23,43`, `lib/features/couple/couple_space_screen.dart:206,254`, `lib/features/couple/widgets/add_custom_sticker_dialog.dart:83`, `lib/features/couple/widgets/care_sticker_tray.dart:100,154,207`, `lib/features/couple/widgets/couple_profile_edit_dialog.dart:85`, `lib/features/couple/widgets/love_timeline_card.dart:62`, `scripts/update_version_config.mjs:55-79`
- **Root Cause:** Six UI surfaces interpolate raw `'$e'` / `'$err'` directly into `Text`/`SnackBar`; `firebase_app_check` is not integrated; `scripts/update_version_config.mjs` extracts the developer's full-project Firebase CLI OAuth token from `~/.config/configstore/firebase-tools.json` and silently ignores refresh failures (`catch (_)`).
- **Failure Scenario:** Internal Firestore paths/SDK errors leak to users; unattested scripts can call Firebase Auth/Firestore directly; developer CLI tokens are over-privileged for updating a single config doc.
- **Concrete Fix:** Route all caught errors through a centralized `appErrorMessage(Object error)` sanitizer; integrate `firebase_app_check` (Play Integrity + reCAPTCHA Enterprise); authenticate `update_version_config.mjs` via a least-privilege service account scoped to `app_config/version`.

---

#### [P2-7] Non-Virtualized Timeline `ListView`, Redundant `ResponsiveBounds` Nesting, Per-Build `O(N)` Scans / `DateFormat` Churn, & Slow Icon Script

- **Locations:** `lib/features/couple/couple_space_screen.dart:376,443-449`, `lib/features/couple/widgets/love_timeline_card.dart:72-82`, `lib/features/calendar/calendar_screen.dart:35,47,58`, `lib/features/home/home_screen.dart:35,149-157,227`, `lib/features/insights/insights_screen.dart:24`, `lib/features/settings/settings_screen.dart:273`, `lib/features/insights/widgets/cycle_stats_card.dart:19,129`, `lib/features/insights/widgets/symptoms_frequency_card.dart:26-51`, `lib/features/couple/widgets/care_sticker_tray.dart:228`, `lib/features/couple/widgets/add_custom_sticker_dialog.dart:206,213-215`, `lib/theme/cycle_theme.dart:28,61`, `scripts/generate_app_icons.py:20-42`
- **Root Cause:** Eager `ListView(children: [...interactions.map(...)])` mounts all 50 cards with per-card `authStateProvider` watches and reply-sticker filtering; `ResponsiveBounds` is already applied globally in `lib/app.dart:21` yet duplicated in 4 screens; `byDate` maps, symptom tallies, and `DateFormat` instances are rebuilt on every `build()`; `AddCustomStickerDialog` calls `setState` on every keystroke solely for `counterText`; `CareStickerTray:228` discards `ref.watch(authStateProvider)`; `CycleTheme` getters recreate `ThemeData` on every `CycleApp.build()`; `generate_app_icons.py` runs ~8.4M `putpixel` calls.
- **Failure Scenario:** Avoidable frame drops/GC pressure on scroll, typing, and month swipes; ~20–40s offline icon generation.
- **Concrete Fix:** Use `CustomScrollView` + `SliverList.builder` in `CoupleSpaceScreen` (hoisting `currentUid` and `allReplyStickers`); remove the 4 duplicate `ResponsiveBounds` wrappers and unused `ref.watch`; add a derived `dayEntriesByDateProvider` and cached `DateFormat` helper; omit manual `counterText` in `AddCustomStickerDialog`; change `CycleTheme.lightTheme`/`darkTheme` to `static final`; vectorize `generate_app_icons.py` with `bytearray` + `Image.frombytes`.

---

#### [P2-8] Verified Dead Code, Unused `cupertino_icons`, Unread `lastInteraction` Cache Writes, & ~700 KB Unused Bundled Assets

- **Locations:**
  - 0-caller dead code (verified across `lib/` and `test/`): `lib/domain/cycle_profile.dart:117-118` (`CycleProfile.fromDoc`), `lib/data/app_updater_service.dart:38-44` (`AppReleaseInfo.toMap`), `lib/domain/couple_interaction.dart:30-41,115-141` (`copyWith` on both classes), `lib/state/update_controller.dart:65,67` (`clearCurrentPatch`, `clearNextPatch`), `lib/features/couple/widgets/love_header_badge.dart:285` (unused `isLeft` param), `scripts/generate_app_icons.py:9,70-71` (unused PIL canvases)
  - Unused runtime assets & dependency: `pubspec.yaml:36` (`cupertino_icons`, 0 imports) and `pubspec.yaml:70-71` (`assets/images/` bundles `app_icon.png` + `app_icon_round.png` = ~699 KB with 0 `Image.asset`/`AssetImage` references)
  - Unread Firestore cache writes: `lib/data/profile_repository.dart:137-151,177-189` writes & re-reads `profiles/{id}.lastInteraction` on every interaction/reply despite 0 readers anywhere in `lib/`
- **Failure Scenario:** ~700 KB permanent APK/web bundle bloat, extra Firestore read/write cost per reply, and maintenance clutter.
- **Concrete Fix:** Delete confirmed 0-caller methods/params, remove `cupertino_icons` and `- assets/images/` from `pubspec.yaml` (move generated master PNGs under `tool/assets/`), and either consume `profile.lastInteraction` or remove its write/read sync in `ProfileRepository`.

---

#### [P2-9] Testability Anti-Patterns & Security/Updater Test Coverage Gaps

- **Locations:** `lib/features/couple/widgets/love_header_badge.dart:39-42`, `lib/features/home/widgets/mascot_companion_card.dart:42-45`, `lib/features/home/home_screen.dart:210`, `lib/features/couple/widgets/love_timeline_card.dart:20`, `lib/data/app_updater_service.dart:68-203`, `firestore-tests/rules.test.mjs:1-140`
- **Root Cause:** Production widgets check `WidgetsBinding.instance.runtimeType.toString().contains('Test')` to disable animations; `DateTime.now()` is called directly instead of an injectable clock provider; `CombinedAppUpdaterService` has **0 unit tests**; `firestore-tests/rules.test.mjs` has **0 tests** for `interactions`, `app_config`, `selfCareCompleted`, or couple metadata profile updates, and cannot execute locally until JDK 21+ is installed.
- **Failure Scenario:** Regressions in OTA update logic and newer Firestore security rules go undetected; animation test-detection breaks if binding class names change.
- **Concrete Fix:** Respect `MediaQuery.disableAnimationsOf(context)` instead of inspecting binding class names; inject a `clockProvider`; add unit tests for `CombinedAppUpdaterService` (injecting a mock `OtaDownloader` & `FakeFirebaseFirestore`); upgrade local/CI JDK to 21+ and expand `firestore-tests/rules.test.mjs` to cover every collection and rule branch.

---

## 3. Recommended Remediation Order

1. **Blockers First (P0):** Harden OTA updater (HTTPS + host allowlist + mandatory SHA-256 + `usesCleartextTraffic="false"`) and lock down `firestore.rules` (owner-only invites with 8+ char codes, 24h max TTL, single-use `usedBy`, `memberUids.size() <= 2` without duplicate padding, owner remove/delete & partner leave).
2. **High-Impact Fixes (P1):** Fix `IndexedStack` auto-read + `TickerMode`/`RepaintBoundary`; fix OTA stream leak/hang & `forceUpdate`/version-source drift; eliminate cold-start `saveDay` overwrites & RMW races; harden Firestore schema rules & defensive `fromMap`/`parseDateKey`; remove silent Android debug-signing fallback; disable Android Auto Backup & bound Firestore cache; fix `CoupleProfileEditDialog` date clamping, `_joinWithCode` controller leak/unmounted `setDialogState`, UTC interaction timestamps, and `CyclePredictor` empty/future edge cases.
3. **Polish & Cleanup (P2):** Fix the 2 `flutter analyze` warnings, remove ~700 KB dead assets & dead code, unify dialogs/labels/error mapper, finish `CycleApp` -> `Siklus` rebrand, upgrade to JDK 21+ and expand `firestore-tests/rules.test.mjs`.

---

## 4. Remediation Summary (Completed 2026-12-23 – 2026-12-24)

| ID | Status | Key Files Updated |
| :--- | :---: | :--- |
| **P0-1** | **Fixed** | `lib/data/app_updater_service.dart`, `android/app/src/main/AndroidManifest.xml`, `scripts/update_version_config.mjs`, `test/data/app_updater_service_test.dart` |
| **P0-2** | **Fixed** | `firestore.rules`, `firestore-tests/rules.test.mjs`, `lib/data/invite_code.dart`, `lib/data/profile_repository.dart`, `lib/features/settings/settings_screen.dart`, `test/data/invite_code_test.dart`, `test/data/profile_repository_test.dart` |
| **P1-1** | **Fixed** | `lib/features/home/home_shell.dart`, `lib/features/couple/couple_space_screen.dart`, `lib/data/profile_repository.dart`, `test/features/home_shell_test.dart` |
| **P1-2** | **Fixed** | `lib/data/app_updater_service.dart`, `lib/state/update_controller.dart`, `test/data/app_updater_service_test.dart` |
| **P1-3** | **Fixed** | `lib/data/day_repository.dart`, `lib/data/profile_repository.dart`, `lib/features/home/home_screen.dart`, `lib/features/home/widgets/self_care_checklist_card.dart`, `lib/features/log/day_log_screen.dart`, `test/data/day_repository_test.dart` |
| **P1-4** | **Fixed** | `firestore.rules`, `firestore-tests/rules.test.mjs`, `lib/domain/date_key.dart`, `lib/domain/cycle_profile.dart`, `lib/domain/day_entry.dart`, `lib/domain/couple_interaction.dart`, `lib/features/couple/widgets/care_sticker_tray.dart` |
| **P1-5** | **Fixed** | `android/app/build.gradle.kts`, `android/app/proguard-rules.pro` |
| **P1-6** | **Fixed** | `android/app/src/main/AndroidManifest.xml`, `lib/main.dart`, `lib/data/auth_repository.dart` |
| **P1-7** | **Fixed** | `lib/features/couple/widgets/couple_profile_edit_dialog.dart` |
| **P1-8** | **Fixed** | `lib/features/couple/widgets/couple_invite_dialogs.dart`, `lib/features/couple/couple_space_screen.dart`, `lib/features/settings/settings_screen.dart` |
| **P1-9** | **Fixed** | `lib/data/profile_repository.dart`, `firestore.rules`, `lib/features/couple/widgets/couple_invite_dialogs.dart` |
| **P1-10** | **Fixed** | `lib/data/profile_repository.dart`, `lib/domain/couple_interaction.dart`, `lib/features/couple/widgets/love_timeline_card.dart`, `lib/state/providers.dart` |
| **P1-11** | **Fixed** | `lib/domain/cycle_predictor.dart`, `lib/features/home/home_screen.dart`, `lib/features/calendar/calendar_screen.dart`, `lib/features/home/widgets/cycle_dial.dart`, `test/domain/cycle_predictor_test.dart` |
| **P1-12** | **Fixed** | `lib/features/home/home_shell.dart`, `lib/features/home/widgets/mascot_companion_card.dart`, `lib/features/couple/widgets/love_header_badge.dart`, `lib/features/home/widgets/cycle_dial.dart`, `lib/state/providers.dart`, `lib/domain/cycle_profile.dart`, `lib/domain/cycle_predictor.dart`, `lib/features/home/widgets/update_banner_card.dart` |
| **P1-13** | **Fixed** | `lib/data/day_repository.dart`, `lib/state/providers.dart`, `test/data/day_repository_test.dart` |
| **P1-14** | **Fixed** | `lib/data/app_updater_service.dart`, `lib/state/update_controller.dart`, `lib/features/home/widgets/in_app_update_dialog.dart`, `lib/features/home/widgets/update_banner_card.dart`, `lib/features/settings/settings_screen.dart`, `scripts/update_version_config.mjs` |
| **P2-1..P2-9** | **Fixed** *(except external Firebase App Check Console setup)* | `lib/domain/app_error.dart`, `lib/domain/date_formatters.dart`, `lib/theme/cycle_theme.dart`, `lib/app.dart`, `lib/features/auth/auth_gate.dart`, `lib/features/auth/login_screen.dart`, `lib/features/onboarding/onboarding_screen.dart`, `lib/features/home/widgets/today_summary_card.dart`, `lib/features/calendar/calendar_screen.dart`, `lib/features/couple/couple_space_screen.dart`, `lib/features/couple/widgets/add_custom_sticker_dialog.dart`, `lib/features/couple/widgets/care_sticker_tray.dart`, `lib/features/couple/widgets/love_timeline_card.dart`, `lib/features/insights/insights_screen.dart`, `lib/features/insights/widgets/cycle_stats_card.dart`, `lib/features/insights/widgets/phase_guide_sheet.dart`, `lib/features/common/widgets/cycle_logo.dart`, `lib/features/common/widgets/responsive_bounds.dart`, `web/index.html`, `web/manifest.json`, `pubspec.yaml`, `scripts/generate_app_icons.py`, `test/features/auth_flow_test.dart`, `test/features/onboarding_screen_test.dart`, `test/domain/couple_interaction_test.dart` |
