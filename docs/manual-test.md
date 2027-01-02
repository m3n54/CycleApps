# Panduan Uji Manual End-to-End Siklus

Panduan pengujian end-to-end pada 2 perangkat Android (**HP A — Pemilik Siklus** & **HP B — Pasangan**):

| # | Skenario | Langkah | Hasil yang Diharapkan | Status |
|---|---|---|---|---|
| 1 | Daftar & buat profil | HP A: Daftar akun baru (password min. 8 karakter) → Buat profil "Sari" | Masuk ke Beranda, kartu fase menampilkan ajakan mencatat haid pertama (bukan fase Luteal) | Siap Diuji |
| 2 | Catat haid | HP A: Ketuk "Catat Hari Ini" → Aliran "Sedang" → Simpan | Tanggal ditandai merah di kalender, ringkasan menampilkan perkiraan haid berikutnya & fase aktif | Siap Diuji |
| 3 | Undang pasangan | HP A: Tab Pengaturan / Ruang Pasangan → "Undang pasangan" | Muncul dialog kode undangan 8 karakter sekali pakai (berlaku 24 jam) dan tombol "Salin" | Siap Diuji |
| 4 | Gabung profil | HP B: Daftar akun baru → di layar Mulai masukkan kode undangan → Ketuk "Gabung" | HP B langsung masuk ke Beranda Mode Pasangan; HP A menampilkan "2 anggota" dan kode lama otomatis tercabut | Siap Diuji |
| 5 | Batas akses Pasangan (RBAC) | HP B: Buka tanggal di Kalender / Catatan Harian & Pengaturan Profil | HP B hanya bisa **melihat** catatan siklus (banner read-only, tanpa tombol Simpan), dan hanya bisa mengubah nama panggilannya sendiri (bukan nama Pemilik Siklus) | Siap Diuji |
| 6 | Interaksi Ruang Pasangan | HP B kirim stiker perhatian; HP A buka Ruang Pasangan & balas cepat | Pesan muncul real-time dengan stempel waktu server, badge unread bertambah lalu otomatis terbaca saat tab dibuka | Siap Diuji |
| 7 | Operasi offline & misi mandiri | HP A aktifkan mode pesawat → centang misi perawatan diri & simpan catatan → online kembali | Misi dan catatan tersimpan di cache lokal (mobile) dan otomatis tersinkronisasi ke Firestore saat online tanpa error transaksi | Siap Diuji |
| 8 | Putuskan & gabung ulang | HP A putuskan akses pasangan → buat kode baru → HP B gabung ulang | HP B langsung keluar ke layar Mulai (tanpa terjebak) dan bisa bergabung kembali menggunakan kode baru tanpa harus restart aplikasi | Siap Diuji |
| 9 | Ganti tema & Avatar Studio | Ubah tema Terang/Gelap di Pengaturan, restart aplikasi; buka Studio Avatar & uji Undo Acak/Reset | Pilihan tema tetap tersimpan setelah restart; Studio Avatar berjalan mulus tanpa freeze, tombol Undo memulihkan perubahan | Siap Diuji |
| 10 | Kode kedaluwarsa / tidak valid | Masukkan kode acak atau yang sudah melewati 24 jam / dicabut | Muncul pesan ramah "Kode undangan tidak ditemukan" atau "Kode undangan sudah kedaluwarsa." | Siap Diuji |
| 11 | Pembaruan In-App OTA | Publikasikan versi uji di `app_config/version` (normal & `forceUpdate: true`) | Versi normal menampilkan dialog pembaruan; `forceUpdate: true` menampilkan penghalang wajib yang tidak dapat ditutup dengan tombol Back | Siap Diuji |
