# PlantPedia UAS · 2.3.1

Aplikasi Flutter untuk mengenal tanaman dan mengatur perawatan. Katalog awal
memuat **12 tanaman dalam 5 kategori**, dilengkapi foto lokal beratribusi.
Versi dasar UTS tetap dapat dijalankan dengan `flutter run --dart-define=EDISI=UTS`.

## Koleksi pribadi di versi 2.3.1

Dari Beranda, ketuk **Koleksi pribadi**. Tab **Tanaman** hanya menampilkan
tanaman yang ditambahkan oleh akun aktif. Angka nol pada akun baru normal:
12 tanaman bawaan tetap tersedia pada katalog di Beranda.

- **Tanaman → Tambah tanaman:** isi nama, nama ilmiah, dan deskripsi. Gunakan
  kategori bawaan atau ketuk **Buat kategori baru** tanpa meninggalkan formulir.
  Nama yang berhasil disimpan langsung terpilih. Foto, famili, dan perawatan
  bersifat opsional.
- **Kategori → Tambah kategori:** buat kelompok sendiri, lalu ketuk namanya
  untuk melihat anggotanya. Menambah tanaman dari sini otomatis memilih kategori
  tersebut. Gunakan tanda silang pada filter untuk melihat semua tanaman lagi.
- Jika daftar berisi data, ikon pencarian menyaring tanaman atau kategori pribadi.
  Ketuk tanaman untuk mengubahnya. Pesan penyimpanan muncul di dalam halaman.
- Jika formulir berubah, tombol kembali menawarkan **Lanjut mengisi** atau
  **Buang perubahan**. Jika penyimpanan gagal, isi formulir tetap ada saat mencoba lagi.

Lihat [pratinjau koleksi pribadi](docs/Pratinjau_Koleksi_2_3_1.jpg).

## Tampilan versi 2.3

- Beranda memakai hijau zamrud, aksen limau dan emas, serta sorotan tanaman dengan foto.
- Lima kategori bawaan punya warna berbeda. Foto pada kartu katalog lebih besar, dan
  filter kategori, urutan, serta favorit berada di bawah pencarian.
- Tema terang dan gelap memakai palet baru. Halaman masuk, jadwal, dan Jelajah GBIF
  memakai gaya visual yang sama.

Lihat [arsip pratinjau versi 2.3.0](docs/Pratinjau_UI_2_3.jpg).

## Jalankan pada perangkat

Ekstrak ZIP. Buka folder `plantpedia` yang memuat `pubspec.yaml`, lalu jalankan:

```powershell
flutter pub get
flutter devices
flutter run
```

Pilih HP atau emulator Android agar fitur penyimpanan dan notifikasi Android
bisa dicoba. Build web mendukung profil, foto iNaturalist, dan katalog lokal.
Pengingat di web tersedia dalam sesi, tanpa notifikasi sistem Android.

## Alur demo

1. Pilih **Belum punya akun? Daftar**. Buat akun lokal dengan email dan kata sandi
   khusus PlantPedia minimal 8 karakter. Tidak perlu email aktif atau verifikasi.
2. Buka **Koleksi pribadi → Kategori → Tambah kategori**, lalu buat kategori pribadi.
3. Buka kategori tadi dan pilih **Tambah tanaman**. Isi nama umum dan ilmiah serta deskripsi.
   **Cari foto di iNaturalist** bersifat opsional; periksa foto sebelum menyimpan.
4. Cari tanaman tadi di Beranda. Gunakan **Filter kategori** dan **Urutkan tanaman**.
   Pilih **Nama A–Z**, **Nama Z–A**, **Nama ilmiah A–Z**, atau **Terbaru ditambahkan**.
5. Buka **Detail Tanaman** dan ketuk ikon hati. Filter **Favorit** di Beranda
   menampilkan koleksi favorit akun aktif.
6. Keluar, masuk kembali, lalu periksa apakah tanaman, kategori, dan favorit tersimpan.

## Data dan sumber

- Empat tanaman baru: mint spearmint, rosemary, sirih gading, dan lavender Inggris.
  **Herbal** menjadi kategori bawaan tambahan.
- Katalog dan 12 foto awal tersedia tanpa internet. Sumber profil dan perawatan
  dicantumkan pada Detail. Lihat [atribusi semua foto](docs/ATRIBUSI_FOTO.md).
- **GBIF** tetap dipakai untuk klasifikasi dan Jelajah GBIF pada edisi UAS Android.
- **iNaturalist** melengkapi GBIF dengan pencarian foto berdasarkan nama ilmiah.
  Tanaman harus cocok persis; aplikasi hanya menerima foto CC0, CC BY, dan
  CC BY-SA dengan atribusi. Jika pencarian atau pemuatan foto gagal, tanaman bisa
  disimpan tanpa foto dan aplikasi menampilkan ilustrasi sebagai cadangan.
- Foto yang dicari untuk catatan pribadi disimpan sebagai tautan; koneksi internet
  diperlukan untuk memuatnya. Atribusi dan tautan sumber tersedia pada Detail.

## Penyimpanan dan pengujian

Login adalah akun lokal tanpa server, pemulihan sandi, atau sinkronisasi perangkat.
Kata sandi disimpan sebagai hash PBKDF2 dengan salt acak. Profil tersimpan di
penyimpanan privat aplikasi Android atau data situs pada browser; menghapus data
aplikasi atau penyimpanan situs akan menghapus akun lokal. Jalankan web dari
alamat/port yang sama untuk menggunakan profil browser yang sama.
Pengingat baru dipisahkan per akun. Pengingat yang dibuat sebelum fitur login
tersedia bagi akun pertama. Android dapat menunda pengiriman pengingat.

```powershell
flutter analyze --no-fatal-infos
flutter test
```

Pada versi 2.3.1, **29 pengujian Flutter lulus**. Alur koleksi diuji pada lebar
320, 336, dan 900 dp, termasuk mode gelap dengan huruf 180%, tombol simpan di
atas papan ketik, percobaan ulang setelah penyimpanan gagal, dan konfirmasi saat
keluar dari formulir. Pratinjau berasal dari renderer Flutter; data contohnya
tidak disertakan di akun baru. Build APK dan pengujian pada HP Android fisik
belum dilakukan untuk revisi ini.
