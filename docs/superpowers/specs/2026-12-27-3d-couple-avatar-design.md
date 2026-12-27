# Spec Desain: Sistem Avatar 3D Soft Clay-Pixar (Maskot Beranda & Avatar Profil Pasangan)

**Tanggal:** 2026-12-27  
**Proyek:** CycleApps (`siklus`)  
**Pendekatan:** Pendekatan 1 — Bundled Local WebP Assets (`512×512`) + `Avatar3DView` 2.5D Reusable + Backward-Compatible Firestore Schema

---

## 1. Tujuan & Visi Produk

Menggantikan maskot 2D berbasis `CustomPainter` (`_MascotVectorPainter`) di Beranda serta lingkaran inisial huruf di Ruang Pasangan dengan **sistem Avatar 3D bergaya Soft Clay-Pixar** yang lebih terlihat, ekspresif, dan menggemaskan—sambil menjaga ukuran APK tetap kecil (~1 MB tambahan), 60 FPS mulus di Android & Web, dan 100% kompatibel dengan Shorebird Code Push (tanpa plugin native/WebView tambahan).

**Prinsip Utama:**
- **Satu identitas visual terpadu untuk Cewek:** Karakter Avatar Cewek 3D yang dipilih berfungsi sekaligus sebagai **Maskot Pendamping di Beranda** (dengan 4 ekspresi wajah 3D yang berubah otomatis mengikuti fase siklus/mood harian) dan sebagai **Avatar Profil Cewek** di Ruang Pasangan (`LoveHeaderBadge`).
- **Avatar Pasangan Cowok 3D:** Pasangan memiliki 4 preset Avatar Cowok 3D tersendiri yang tampil di `LoveHeaderBadge` Ruang Pasangan dan dapat dipilih dari dialog profil pasangan.
- **Migrasi tanpa kerusakan data (*zero-breakage*):** Profil Firestore yang sebelumnya menyimpan nama maskot hewan lama (`mochiKitten`, `fluffyBunny`, `babyDino`, `chibiGirl`) otomatis dipetakan ke 4 preset Cewek 3D baru tanpa error.

---

## 2. Katalog Karakter 3D (Paket B — Soft Clay-Pixar)

Seluruh aset menggunakan gaya **Soft Clay-Pixar** seragam: pencahayaan studio hangat dan lembut, permukaan *matte-clay* halus dengan detail tekstur sweater & rambut ringan, proporsi kepala imut sehingga tetap jelas pada ukuran profil `54×54` px maupun ukuran Beranda `96×96` px, dengan *framing* setengah badan (*bust*) identik dan latar belakang transparan.

### A. 4 Preset Avatar Cewek (`MascotCharacter`)

| Enum Value | Nama Tampilan | Deskripsi Visual (Soft Clay-Pixar) | Legacy Mapping |
| :--- | :--- | :--- | :--- |
| `peachBob` | **Mika** | Rambut bob pendek mengembang oranye-peach, sweater rajut ungu/lilac lembut | `mochiKitten` |
| `lilacWave` | **Luna** | Rambut sebahu bergelombang ungu pastel, sweater kuning hangat | `fluffyBunny` |
| `sunnyBlonde` | **Chloe** | Rambut panjang pirang lembut tergerai, atasan cream minimalis | `babyDino` |
| `twinBraids` | **Sora** | Rambut hitam dikepang dua manis, sweater pink rose | `chibiGirl` |

Setiap preset Cewek memiliki **4 variasi ekspresi 3D** sesuai `MascotMoodState`:
1. `sparklingHappy` — Senyum cerah & mata berbinar (*default* untuk Avatar Profil di `LoveHeaderBadge` & preview di pemilih karakter).
2. `comfyRest` — Mata terpejam nyaman & senyum hangat menenangkan (fase Menstruasi / kram / sakit punggung / energi rendah).
3. `glowingLove` — Pipi merona hangat penuh cinta & senyum manis berbinar (fase Ovulasi).
4. `cravingPouty` — Pipi gembul sedikit cemberut manja menggemaskan (fase Luteal / mood sensitif, cemas, mudah kesal, atau sedih).

### B. 4 Preset Avatar Cowok (`PartnerAvatar`)

| Enum Value | Nama Tampilan | Deskripsi Visual (Soft Clay-Pixar) |
| :--- | :--- | :--- |
| `skyBangs` | **Leo** | Rambut poni rapi gelap/biru-abu lembut, sweater biru pastel hangat |
| `mochaCurly` | **Kai** | Rambut agak ikal cokelat hangat santai, sweater mint/sage lembut |
| `glassesNeat` | **Raka** | Rambut pendek rapi cokelat gelap berkacamata bulat tipis, sweater cream/karamel |
| `beanieChill` | **Bima** | Rambut santai dengan beanie pastel/navy, sweater abu-biru hangat |

---

## 3. Struktur Aset & Optimasi Performa

- **Direktori Aset:**
  - `assets/avatars/female/<characterName>_<moodName>.webp` — 16 file (4 karakter × 4 mood).
  - `assets/avatars/male/<partnerAvatarName>.webp` — 4 file (4 karakter × 1 ekspresi senyum hangat).
- **Deklarasi `pubspec.yaml`:** Menambahkan direktori `assets/avatars/female/` dan `assets/avatars/male/` di bagian `flutter: assets:`.
- **Spesifikasi File:**
  - Resolusi: `512×512` px, *alpha channel* transparan.
  - Format: **WebP** (*lossy* kualitas ~85–90 dengan alpha lossless/tinggi) dengan target ~35–55 KB/file (total ~0.8–1.2 MB untuk 20 aset).
- **Optimasi Runtime Flutter:**
  - `Image.asset` memakai `cacheWidth` & `cacheHeight` dihitung dari `(size * devicePixelRatio).round()` agar dekode bitmap di memori minimal.
  - `gaplessPlayback: true` mencegah kedipan putih saat `MascotMoodState` atau karakter berganti.
  - Animasi melayang (*floating*) dan *tap-bounce* dibungkus `RepaintBoundary` terpisah dan dinonaktifkan otomatis di lingkungan `TestWidgetsFlutterBinding`.

---

## 4. Arsitektur Domain, Data, & Keamanan Firestore

### A. Domain (`lib/domain/cycle_mascot.dart` & `lib/domain/cycle_profile.dart`)
- **`MascotCharacter`:**
  - Memperbarui nilai enum menjadi `peachBob`, `lilacWave`, `sunnyBlonde`, `twinBraids`.
  - Menambahkan properti `accentColorValue` (`int` ARGB agar layer domain tetap murni tanpa bergantung pada `dart:ui`), `emoji` (fallback), `displayName`, dan `tagline`.
  - Menambahkan helper murni:
    - `String assetPath(MascotMoodState mood)` → `'assets/avatars/female/${name}_${mood.name}.webp'`
    - `String get profileAssetPath` → `assetPath(MascotMoodState.sparklingHappy)`
    - `static MascotCharacter fromStorageKey(String? raw)` → memetakan nilai baru maupun legacy (`mochiKitten` → `peachBob`, `fluffyBunny` → `lilacWave`, `babyDino` → `sunnyBlonde`, `chibiGirl` → `twinBraids`), dengan fallback default `MascotCharacter.peachBob`.
- **`PartnerAvatar`:**
  - Enum baru: `skyBangs`, `mochaCurly`, `glassesNeat`, `beanieChill`.
  - Properti: `emoji` (fallback), `displayName`, `tagline`, `String get assetPath => 'assets/avatars/male/$name.webp'`.
  - `static PartnerAvatar fromStorageKey(String? raw)` → fallback default `PartnerAvatar.skyBangs`.
- **`CycleProfile`:**
  - `selectedMascot` ber-default `MascotCharacter.peachBob`, di-parse lewat `MascotCharacter.fromStorageKey(map['selectedMascot'])`.
  - Menambahkan field `partnerAvatar` bertipe `PartnerAvatar` dengan default `PartnerAvatar.skyBangs`, di-parse lewat `PartnerAvatar.fromStorageKey(map['partnerAvatar'])`.
  - Memperbarui `copyWith`, `operator ==`, dan `hashCode`.

### B. Repository (`lib/data/profile_repository.dart`)
- Menambah `updatePartnerAvatar({required String profileId, required PartnerAvatar avatar})` yang memperbarui field `partnerAvatar`.
- Memperluas `updateCoupleMetadata(...)` dengan parameter opsional `MascotCharacter? selectedMascot` dan `PartnerAvatar? partnerAvatar` agar perubahan dari `CoupleProfileEditDialog` tersimpan dalam satu panggilan `update()` atomik.

### C. Keamanan Firestore (`firestore.rules`)
- Pada `validProfileFields(data)` di `match /profiles/{profileId}`:
  - Menambahkan: `&& (!('partnerAvatar' in data) || (data.partnerAvatar is string && data.partnerAvatar.size() <= 40))`
- Pada `allow update` daftar `affectedKeys().hasOnly([...])`:
  - Menambahkan `'partnerAvatar'`.

---

## 5. Desain Komponen UI & Interaksi

### A. Widget Reusable: `Avatar3DView` (`lib/features/common/widgets/avatar_3d_view.dart`)
Kontrak antarmuka tunggal yang dapat digunakan ulang di Beranda, Grid Picker, `LoveHeaderBadge`, dan `CoupleProfileEditDialog`:
- Parameter: `assetPath`, `fallbackEmoji`, `accentColor`, `size`, `isCircular` (default `true`), `showRing` (default `true`), `badgeEmoji` (opsional), `semanticsLabel`.
- **Visual:**
  - Latar belakang panggung gradien pastel radial lembut yang menyesuaikan tema Light/Dark.
  - Bingkai lembut (*ring*) dengan `BoxShadow` halus pada mode profil, atau panggung lingkaran dengan bayangan oval di bawah pada mode maskot Beranda.
  - `errorBuilder` menampilkan lingkaran pastel berisi `fallbackEmoji` agar tidak pernah crash bila aset gagal dimuat.

### B. Maskot Beranda (`lib/features/home/widgets/mascot_companion_card.dart`)
- Menghapus `_MascotVectorPainter` 2D.
- Menampilkan `Avatar3DView` berukuran **`96×96` px** dengan `isCircular: false` agar siluet 3D kepala/rambut/bahu terlihat leluasa, dilengkapi badge mood kecil di pojok kanan bawah.
- **Animasi 2.5D Ringan:**
  - *Floating* naik-turun lembut ±4px (durasi 2000ms, `Curves.easeInOut`, di dalam `RepaintBoundary`).
  - *Tap-bounce* (skala memantul singkat saat diketuk bersamaan dengan pergantian kutipan sapaan).
  - `AnimatedSwitcher` (`duration: 300ms`, kombinasi fade + subtle scale) ketika ekspresi `MascotMoodState` atau karakter `MascotCharacter` berubah.
- **Bottom Sheet Pemilih Karakter (`_openMascotPicker`):**
  - Mengganti daftar `ListTile` emoji menjadi **Grid 2×2 kartu visual** yang menampilkan preview `Avatar3DView` (ukuran `72×72` px), nama karakter, tagline singkat, dan border/ikon centang aktif.
  - Mempertahankan key `Key('mascot_option_${item.name}')` dan `Key('changeMascotButton')` untuk keterujian.

### C. Ruang Pasangan (`LoveHeaderBadge` & `CoupleProfileEditDialog`)
- **`LoveHeaderBadge` (`lib/features/couple/widgets/love_header_badge.dart`):**
  - Menggantikan `CircleAvatar` huruf inisial dengan `Avatar3DView` bulat berukuran **`54×54` px** + ring warna primer (Cewek) / sekunder (Cowok).
  - Sisi Cewek selalu menampilkan `profile.selectedMascot.profileAssetPath`, sisi Cowok selalu menampilkan `profile.partnerAvatar.assetPath`.
  - Penempatan kiri ("Kamu") dan kanan ("Pasangan") otomatis menyesuaikan `profile.isOwner(user?.uid)`.
  - Mengetuk salah satu avatar membuka `CoupleProfileEditDialog` untuk mengubah avatar/nama/tanggal jadian.
- **`CoupleProfileEditDialog` (`lib/features/couple/widgets/couple_profile_edit_dialog.dart`):**
  - Menambahkan baris pemilih visual 4 thumbnail bulat 3D (`44×44` px) untuk **Avatar Cewek** (di bawah field nama pemilik siklus) dan **Avatar Cowok** (di bawah field nama pasangan).
  - Setiap thumbnail diberi `Key('female_avatar_option_${item.name}')` dan `Key('male_avatar_option_${item.name}')` dengan highlight ring aktif.
  - Tombol **Simpan** mengirim `name`, `partnerName`, `anniversaryDate`, `selectedMascot`, dan `partnerAvatar` sekaligus ke `ProfileRepository.updateCoupleMetadata(...)`.

---

## 6. Penanganan Error & Edge Cases

- **Aset gagal dimuat / test environment:** `Avatar3DView` menyediakan `errorBuilder` fallback ke emoji & lingkaran pastel sehingga UI tetap utuh tanpa exception.
- **Data Firestore lama:** `selectedMascot` bernilai `'mochiKitten'`, `'fluffyBunny'`, `'babyDino'`, `'chibiGirl'`, `null`, atau string tak dikenal semuanya dipetakan dengan aman melalui `MascotCharacter.fromStorageKey`; `partnerAvatar` yang `null`/tidak ada otomatis memakai `PartnerAvatar.skyBangs`.
- **Gagal simpan ke Firestore:** Tetap ditangani dengan pesan error `SnackBar` (pola `appErrorMessage` yang sudah ada) tanpa mengunci state loading.
- **Layar sempit / Dark Mode:** Grid pemilih 2×2 dibungkus `SingleChildScrollView`, `LoveHeaderBadge` menjaga batas lebar label nama (`maxWidth: 86`), dan panggung halo avatar memakai kontras lembut khusus Dark Mode.

---

## 7. Strategi Verifikasi & Pengujian

1. **Verifikasi Aset:** Semua 20 file WebP ada di `assets/avatars/female/` dan `assets/avatars/male/`, ukuran per file wajar, dimensi `512×512`, dan lolos `flutter analyze`.
2. **Unit Test (`test/domain/` & `test/data/`):**
   - `MascotCharacter.fromStorageKey` memetakan semua key baru, 4 legacy key hewan lama, `null`, dan string tak dikenal dengan benar.
   - `PartnerAvatar.fromStorageKey` memetakan semua key baru dan fallback dengan benar.
   - Verifikasi format `assetPath` dan `profileAssetPath` untuk seluruh kombinasi.
   - `CycleProfile.fromMap`, `copyWith`, `==`, `hashCode` mencakup `partnerAvatar`.
   - `ProfileRepository.updatePartnerAvatar` dan `updateCoupleMetadata` dengan avatar menulis nilai yang tepat ke FakeFirestore.
3. **Widget Test (`test/features/`):**
   - `mascot_companion_card_test.dart`: render `Avatar3DView`, tap mengganti quote, ganti karakter lewat grid picker memanggil `onSelectMascot`.
   - `couple_space_screen_test.dart`: `LoveHeaderBadge` merender avatar 3D Cewek & Cowok sesuai `isOwner`, serta `CoupleProfileEditDialog` memilih & menyimpan avatar Cewek/Cowok baru.
   - `home_screen_test.dart`: seluruh test integrasi Beranda tetap hijau.
4. **Firestore Rules Test (`firestore-tests/`):**
   - Memverifikasi update `partnerAvatar` yang valid diizinkan untuk anggota profil, sementara tipe non-string atau panjang > 40 karakter ditolak.
