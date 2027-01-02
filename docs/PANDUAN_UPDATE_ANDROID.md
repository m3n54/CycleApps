# Panduan Distribusi & In-App OTA Update Android (GitHub Release + SHA-256)

Dokumen ini menjelaskan cara mem-build aplikasi **Siklus** untuk Android dengan **Keystore tetap**, mempublikasikan rilis APK secara aman melalui **GitHub Releases**, dan memicu pembaruan otomatis (*In-App OTA*) via Firestore (`app_config/version`) tanpa harus *uninstall* aplikasi.

---

## 1. Mengapa Update APK Tidak Perlu Uninstall?

Android mengizinkan update menimpa aplikasi lama secara mulus selama dua syarat terpenuhi:
1. **Keystore Tanda Tangan Sama:** File `android/app/siklus-release-key.jks` dan `android/key.properties` terhubung di [`android/app/build.gradle.kts`](../android/app/build.gradle.kts) (terlindungi di `.gitignore`, jangan pernah di-commit ke Git).
2. **`versionCode` Lebih Besar:** Angka build (`+N`) di `pubspec.yaml` lebih tinggi daripada versi yang sudah terpasang di HP.

---

## 2. Alur Rilis Versi Baru

### Langkah 1 — Naikkan Versi & Samakan Konstanta Fallback
1. Perbarui `version:` di [`pubspec.yaml`](../pubspec.yaml), misalnya `1.2.0+10`.
2. Samakan `kAppVersion` (`APP_VERSION`) dan `kAppVersionCode` (`APP_VERSION_CODE`) di [`lib/data/app_updater_service.dart`](../lib/data/app_updater_service.dart) sebagai fallback konsisten (di runtime versi asli tetap dibaca otomatis dari `package_info_plus`).

### Langkah 2 — Build APK Rilis (Disarankan Split-Per-ABI)
```bash
# APK khusus arm64-v8a (~20-25 MB, cocok untuk mayoritas HP Android modern)
flutter build apk --release --split-per-abi

# Atau APK universal bila perlu kompatibilitas semua arsitektur
flutter build apk --release
```
Hasil build tersedia di `build/app/outputs/flutter-apk/`.

### Langkah 3 — Hitung Checksum SHA-256 (Wajib)
```bash
# Linux / macOS
sha256sum build/app/outputs/flutter-apk/app-arm64-v8a-release.apk

# Windows PowerShell
Get-FileHash build\app\outputs\flutter-apk\app-arm64-v8a-release.apk -Algorithm SHA256
```

### Langkah 4 — Unggah APK ke GitHub Releases
Buat tag & release baru di repositori `m3n54/CycleApps` (contoh tag `v1.2.0`) lalu unggah file `.apk`:
```bash
gh release create v1.2.0 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk \
  --title "Siklus v1.2.0" \
  --notes "Pembaruan keamanan, performa, dan UI Siklus."
```
URL unduhan yang diizinkan oleh [`AppUpdaterService`](../lib/data/app_updater_service.dart) harus mengikuti pola kanonis:
```text
https://github.com/m3n54/CycleApps/releases/download/<tag>/<nama-file>.apk
```

### Langkah 5 — Publikasikan Metadata Rilis ke Firestore (`app_config/version`)
Gunakan skrip tervalidasi [`scripts/update_version_config.mjs`](../scripts/update_version_config.mjs) (memeriksa kecocokan versi `pubspec.yaml` & Dart, allowlist URL ketat, dan format SHA-256 64-hex):

```bash
export FIREBASE_ACCESS_TOKEN="$(gcloud auth print-access-token)" # atau login via `firebase login`

node scripts/update_version_config.mjs \
  --versionCode 10 \
  --versionName 1.2.0 \
  --downloadUrl "https://github.com/m3n54/CycleApps/releases/download/v1.2.0/app-arm64-v8a-release.apk" \
  --sha256 "<64-karakter-hex-sha256>" \
  --notes "Perbaikan keamanan, mode pasangan read-only, dan peningkatan aksesibilitas."
```
Tambahkan `--force` jika pembaruan wajib dipasang sebelum aplikasi bisa digunakan kembali (*Force Update Barrier*).

---

## 3. Cara Kerja di HP Pengguna
1. Saat aplikasi dibuka (atau pengguna mengetuk **Cek Pembaruan Aplikasi** di **Pengaturan**), [`AppUpdateController`](../lib/state/update_controller.dart) membandingkan `buildNumber` terpasang dengan `app_config/version`.
2. Jika versi baru tersedia, banner/dialog pembaruan tampil (`InAppUpdateDialog`), atau layar kunci wajib (`ForceUpdateBarrier`) jika `forceUpdate: true`.
3. `ota_update` mengunduh `.apk`, memverifikasi SHA-256 secara otomatis sebelum memicu installer Android (`minSdk 24+` via `FileProvider`), dan sisa file `.apk` di direktori internal otomatis dibersihkan saat startup berikutnya melalui `MethodChannel("com.menza.siklus/security")`.
