# Siklus (`CycleApps`) 🌸

Aplikasi pelacak siklus menstruasi dan ruang perhatian pasangan yang berfokus pada privasi dan *offline-first*, dibangun dengan Flutter & Firebase.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-v3.47+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Spark_Tier-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)

---

## ✨ Fitur Utama

- 🏠 **Beranda Adaptif (Pemilik & Pasangan):** Cycle dial interaktif, maskot pendamping 2.5D dengan 4 ekspresi fase otomatis, panduan harian *Personal Care* (sudut pandang orang pertama untuk Pemilik & sudut pandang pasangan untuk Mode Pasangan), *Self-Care Checklist* 3 misi per fase yang aman *offline*, serta sinyal cepat (*Couple Care*) antar pasangan.
- 🎨 **Modular 2.5D Soft-Clay Avatar Studio:** Mesin render *CustomPainter* murni bebas `MaskFilter.blur` (aman di Impeller Android) untuk mengkustomisasi avatar wanita & pria (preset, kulit, 12 gaya rambut, pakaian, detail wajah, 7 aksesoris, tema latar medali, *Couple Twinning*, serta nama panggilan & 3 gaya sapaan maskot) dengan tata letak responsif potret/lanskap & dukungan Undo.
- 📅 **Kalender Siklus & Prediksi:** Deteksi otomatis periode haid, prediksi siklus berikutnya, ovulasi, dan masa subur dengan pencatatan harian lengkap (aliran darah, energi, suasana hati, gejala fisik, cairan serviks, aktivitas seksual, catatan 2.000 karakter) — *read-only* terproteksi untuk Mode Pasangan.
- 📊 **Analisis & Insight:** Statistik durasi siklus, frekuensi gejala & mood termemoisasi, serta panduan lengkap 4 fase siklus.
- 💑 **Ruang Pasangan (*Couple Space*):** Tautan pasangan melalui kode undangan sekali pakai 8–12 karakter (berlaku 24 jam & otomatis dicabut saat pasangan bergabung/diputus), stiker perhatian & balasan cepat (termasuk stiker kustom), *streak* perhatian harian, dan penghitung hari bersama.
- 🔄 **Pembaruan In-App OTA:** Pengecekan versi melalui Firestore (`app_config/version`) menggunakan versi paket runtime (`package_info_plus`), validasi URL HTTPS kanonis berbasis regex, verifikasi checksum SHA-256 64-hex, *Force Update Barrier* saat `forceUpdate: true`, serta pembersihan APK sementara otomatis saat startup.
- 🔒 **Privasi & Keamanan:** Zero third-party trackers, aturan akses RBAC ketat di [`firestore.rules`](firestore.rules) & [`storage.rules`](storage.rules), penonaktifan cache IndexedDB plaintext di Web (`Persistence.SESSION`), pembersihan cache lokal Firestore di perangkat mobile saat keluar akun, serta blokir cloud backup & Android 12+ D2D transfer.

---

## 🏗️ Arsitektur & Stack

- **Framework:** Flutter (`^3.13.5` Dart SDK), Material 3 (Light & Dark Mode WCAG AA + Android Edge-to-Edge).
- **Backend:** Firebase Authentication (Email/Password) & Cloud Firestore (`asia-southeast2`, *offline persistence* 50 MB di mobile).
- **State Management:** Riverpod (`flutter_riverpod`) + persistensi tema lokal (`shared_preferences`).
- **Testing & CI:** `flutter_test`, `fake_cloud_firestore`, `firebase_auth_mocks`, `@firebase/rules-unit-testing`, dan GitHub Actions CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)).

---

## 🚀 Menjalankan Proyek

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run
```

Untuk verifikasi aturan Firestore lokal (memerlukan JDK 21+ & Firebase CLI):
```bash
npm --prefix firestore-tests ci
npx --yes firebase-tools emulators:exec --project demo-siklus --only firestore "npm --prefix firestore-tests test"
```

---

## 📖 Spesifikasi & Dokumentasi

- [Modular 2.5D Soft-Clay Avatar Studio Spec](docs/superpowers/specs/2026-12-28-modular-avatar-studio-design.md)
- [Siklus Design Spec](docs/superpowers/specs/2026-10-15-siklus-design.md)
- [Panduan Update Android](docs/PANDUAN_UPDATE_ANDROID.md)
- [Panduan Uji Manual](docs/manual-test.md)
- [Ultra Audit Report](ULTRA_AUDIT_REPORT.md)

---

## 📄 Lisensi

Proyek ini dirilis di bawah [MIT License](LICENSE).
