# Validasi P0 Android

Pengujian host memakai fixture hanya di paket test. Uji transaksi perangkat memakai data staging yang dapat direkonsiliasi ke website dan ERP.

| PRD | Cakupan dan bukti yang dibutuhkan |
| --- | --- |
| AT01 | Uji widget membuktikan jeda 300 ms dan pengabaian respons lama. Filter dan navigasi katalog tersedia. Verifikasi SKU nyata, jaringan lambat, dan posisi gulir di staging. |
| AT02 | Uji unit min 10 dan stok 12 meliputi 9, 10, 11, 12, 13, jumlah pecahan, promo, status publikasi, dan ketersediaan hilang. Verifikasi aturan server terhadap SKU uji yang sama. |
| AT03 | Uji SQLite WAL, restart, penggabungan 4 dan 7 sekali dan isolasi akun. Verifikasi sesi nyata kadaluarsa dan login lintas akun. |
| AT04 | Tinjau selisih harga di klien. ERP staging harus membuktikan konflik harga dan dua pelanggan berebut stok terakhir. |
| AT05 | Jalankan pickup, alamat sah, dan kode pos di luar wilayah dengan konfigurasi staging. |
| AT06 | Uji fixture pengiriman paralel, timeout, rekonsiliasi setelah restart database, pengecekan fingerprint, dan penghapusan baris yang belum diedit. Buktikan satu reservasi dan nomor yang sama di ERP serta website. |
| AT07 | Uji persistensi referensi privat sampai konfirmasi. Buktikan upload, kehilangan respons, verifikasi Finance, dan tampilan hasil di perangkat. |
| AT08 | Uji RFQ SKU tanpa harga dan paket CMS dengan draf Sales serta nomor yang sama. |
| AT09 | Uji unit prioritas status terminal dan bukti ditinjau. Bandingkan timeline, kanal penerimaan dan penawaran beli lagi dengan data ERP staging. |
| AT10 | Uji isolasi draf dan referensi di SQLite. Verifikasi otorisasi endpoint pada dua sesi staging, penautan, keluar, dan privasi. |
| AT11 | Uji widget 320 dp/200%, 360 dp/150%, 412 dp, 768 dp dan landscape. Verifikasi TalkBack, tema sistem, pemilih foto, dan papan ketik secara manual di perangkat. |
| AT12 | Uji perangkat membuka ulang SQLite dan menampilkan draf saat ERP tidak dapat diakses. Uji pemulihan CMS dan jaringan saat staging tersedia. |
| AT13 | Uji Google Credential Manager dan kedua kanal OTP pada staging dengan build bertanda tangan pilot. Uji widget mencakup tiga tombol di layar masuk dan daftar. |
| AT14 | Uji akun OTP website dengan email Google terverifikasi yang sama, login paralel, serta pemulihan akun lama dengan ID dan riwayat yang sama. |
| AT15 | Uji penolakan server terhadap bukti yang tidak sah, pembatasan callback, perilaku restart, revokasi dan penghapusan akun ERP. |
| AT16 | Uji widget ukuran, keterjangkauan dan perpindahan mode mencakup lima konfigurasi layar. Perbandingan visual referensi, aset resmi provider, golden lengkap serta TalkBack masih diperlukan. |

Target p95 PRD mengukur waktu katalog dapat disentuh dalam profile/release pada perangkat dan jaringan yang disepakati, dengan katalog staging tersedia. Profil draf luring mengukur frame UI skenario terpisah dan dicatat secara terpisah dari target tersebut.


## Hasil putaran validasi

- `flutter analyze` selesai tanpa temuan. `flutter test` lulus 16 pengujian unit dan widget.
- Build profile ARM64 selesai dari salinan terisolasi dengan kode aplikasi yang sama. Salinan build melepas dependensi dev `integration_test` karena artefak AndroidX Test dan Guava yang diminta SDK Flutter belum tersedia dalam cache offline. Test dan driver tetap ada di workspace.
- Perangkat 24117RN76O terdeteksi dengan Android 16. Pemasangan APK diblokir oleh perangkat dengan `INSTALL_FAILED_USER_RESTRICTED: Install canceled by user`. Bukti smoke test dan pengukuran frame menunggu pemasangan yang diizinkan.
- Build tersebut memakai keadaan tanpa origin ERP. Pengujian kontrak staging, OAuth nyata, regresi website, dan pengukuran p95 katalog belum memiliki bukti kelulusan.

Hasil pengujian snapshot dan status staging ada di [matriks penyelarasan](../../MATRIKS_KESESUAIAN_MOBILE_ERP.md).
