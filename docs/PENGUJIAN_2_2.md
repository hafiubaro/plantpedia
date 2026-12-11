# Pengujian PlantPedia 2.2.0

- **20 dari 20 tes Flutter lulus**. Cakupan: katalog dan foto bawaan, navigasi
  UTS/UAS, pencarian, filter dan urutan, akun serta data lokal, alur daftar dan
  favorit, pembuatan kategori/tanaman dari UI, respons iNaturalist,
  pemisahan jadwal antar akun, dan tampilan terang/gelap.
- **Analisis Dart:** tidak ada error atau warning. SDK pengujian masih memberi
  catatan informasi mengenai impor Material.
- **Uji API langsung:** pencarian foto berlisensi dengan nama ilmiah
  `Monstera deliciosa` dan `Mentha spicata` menghasilkan foto.
- **Kompilasi Java:** MainActivity, ReminderAlarms, dan ReminderReceiver berhasil
  dikompilasi terhadap API Android dan Flutter embedding.
- **Belum diuji di perangkat pada versi ini:** instalasi APK, persistensi
  melalui kanal Android setelah restart, dan pengiriman notifikasi di emulator
  atau HP. Untuk demo, jalankan di Pixel 6, buat akun, simpan tanaman/favorit,
  tutup aplikasi dan masuk kembali. Buat satu pengingat dan cek panel notifikasi.
