# Paving Joss Shop

Aplikasi Flutter pelanggan Paving Joss untuk Android. Panduan produk dan UI ada di [PRD.md](PRD.md) dan [DESIGN.md](DESIGN.md).

Status pekerjaan ini adalah **klien Android untuk validasi internal**. Katalog dan transaksi pelanggan memerlukan origin HTTPS ERP. Kemampuan transaksi dan akun diaktifkan oleh ERP setelah backend terkait siap. Aplikasi mengikuti hasil transaksi, ketersediaan, perhitungan, dan status yang dikembalikan ERP.

## Menjalankan aplikasi

Gunakan Flutter 3.50 atau versi yang kompatibel dengan Dart 3.13+, Android SDK yang dipilih Flutter, dan JDK yang sesuai dengan Gradle wrapper.

```sh
flutter pub get
flutter run --dart-define=ERP_ORIGIN=https://erp-staging.example.com
```

Origin default adalah `https://pavingjoss.onrender.com`. Ganti domain contoh dengan origin staging yang disetujui. SQLite dan secure storage menggunakan namespace per origin.

Untuk uji Google Android, kirim client ID publik server melalui `--dart-define=SHOP_GOOGLE_SERVER_CLIENT_ID=...`. ERP staging harus mengaktifkan `SHOP_GOOGLE_ID_TOKEN_ENABLED` setelah audience Supabase, paket `id.pavingjoss.shop`, dan sidik jari penandatanganan Android didaftarkan. Shopfront Mobile hanya menyediakan login Google. Tanpa client ID, pengunjung tetap dapat mencoba katalog, wishlist dan keranjang lokal. Gradle membaca penandatanganan release melalui `SHOP_ANDROID_KEYSTORE`, `SHOP_ANDROID_STORE_PASSWORD`, `SHOP_ANDROID_KEY_ALIAS`, dan `SHOP_ANDROID_KEY_PASSWORD`.

## Beranda, katalog, dan ulasan

- Geser vertikal untuk berpindah produk, ke kiri untuk menyimpan ke wishlist, atau ke kanan untuk menambahkan jumlah minimum ke keranjang. Produk pesanan khusus membuka permintaan penawaran. Ketuk produk untuk detail dan penyesuaian jumlah.
- Ikon hati di header membuka wishlist. Hati pada produk menambah atau menghapus favorit. SQLite menyimpan daftar per perangkat, origin dan akun. Favorit tamu digabung satu kali saat login.
- Di editor CMS Shop, aktifkan promo lalu isi kolom **Shopfront Mobile banner** dengan URL gambar HTTPS atau path situs. Rasio yang disarankan 1300 × 500. Tanpa gambar, aplikasi memakai judul promo dan ilustrasi merek. Tarik katalog ke bawah untuk memuat ulang.
- Deploy ERP-WEBSITE yang memuat migrasi tabel shop_product_reviews sebelum menguji ulasan. GET dan POST di `/api/shop/products/:id/reviews` membaca dan menyimpan ulasan. Sesi pelanggan wajib untuk menulis. Satu akun dapat memperbarui satu penilaian 1–5 bintang dan komentar maksimal 500 karakter per produk. Komentar dapat dibaca publik tanpa nama atau ID akun. Pembelian sebelumnya tidak disyaratkan.
- Uji APK yang menyertakan OAuth dengan akun pelanggan, periksa ulasan di perangkat kedua, lalu perbarui rating dan pastikan jumlah ulasan tidak bertambah.

## Pemeriksaan

```sh
flutter analyze
flutter test
flutter test -d ANDROID_DEVICE_ID integration_test/android_offline_test.dart
flutter drive --profile -d ANDROID_DEVICE_ID \
  --driver=integration_test/profile_driver.dart \
  --target=integration_test/android_offline_test.dart
```

Pengujian SQLite di Linux memakai pustaka sistem `libsqlite3.so`. Integrasi Android memakai SQLite native dan memeriksa pembukaan ulang draf tamu serta keamanan alur checkout ketika katalog tak dapat diverifikasi. Driver profile mencatat waktu frame dalam skenario luring itu. Uji target p95 katalog tetap memerlukan ERP staging, katalog uji, perangkat Android yang disepakati, dan kondisi jaringan sesuai PRD.

- [Kontrak pilot ERP](docs/erp-contract.md)
- [Pemetaan acceptance Android](docs/acceptance.md)
