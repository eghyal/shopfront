# Paving Joss Shop

**PRD aplikasi belanja pelanggan · Versi 1.1 · 21 Desember 2026**  
**Urutan rilis** Android pilot → stabilisasi → iOS dari basis kode Flutter yang sama  
**Status** Usulan produk dan spesifikasi implementasi. Panduan visual tersedia di [DESIGN.md](DESIGN.md).

> Pelanggan yang kembali membuka aplikasi harus langsung bisa melanjutkan transaksi terakhir, mengecek pengiriman, atau membeli lagi dengan harga hari ini. Pelanggan baru bisa melihat produk, satuan jual dan ketersediaan sebelum diminta masuk.

## 1. Tujuan dan batas produk

Paving Joss Shop adalah nama kerja untuk aplikasi pelanggan yang melengkapi [toko web FHTBS-ERP](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/features/public/pages/StorefrontPage.tsx) di `/shop`. Pelanggan membeli material siap stok atau meminta penawaran untuk kebutuhan proyek. Tim Sales, Finance, Produksi, dan Pengiriman tetap bekerja di ERP. Satu pesanan mempunyai satu nomor yang sama di aplikasi, website, dan ERP.

| Pengguna | Kebutuhan sehari-hari | Hasil yang harus terlihat |
|---|---|---|
| Pemilik rumah | Memilih jenis, ukuran, jumlah dan metode pengiriman | Harga per satuan, minimum pembelian, ongkir, dan total sebelum memesan |
| Pelaksana proyek atau pembeli toko | Memesan ulang material tanpa mengetik kode dan jumlah satu per satu | Daftar perubahan harga atau stok sebelum dimasukkan ke keranjang |
| Kontraktor atau PIC pengadaan | Meminta harga untuk volume besar atau produk khusus | Nomor penawaran yang dapat dirujuk Sales dan ringkasan kebutuhan |
| Pelanggan dengan pesanan aktif | Melihat apakah bukti diterima, barang diproduksi, atau sudah dikirim | Status terbaru dari ERP, waktu pembaruan dan satu langkah berikutnya |

**Keputusan produk yang diusulkan.** Aplikasi Flutter/Dart mandiri dengan identitas instalasi, sesi dan penyimpanan terpisah dari aplikasi karyawan. Gunakan Bahasa Indonesia, IDR dan satuan jual ERP. Tamu boleh menjelajah dan menyusun keranjang. Wajib memiliki sesi pelanggan ERP sebelum mengirim pesanan, permintaan penawaran, atau melihat data pribadi. Pelanggan dapat memakai Google atau OTP melalui WhatsApp dan email. Nama final, cakupan pengiriman, metode pembayaran aktif, dan ambang stabilitas perlu disepakati pemilik produk sebelum peluncuran.

### Prioritas

| Tahap | Hasil |
|---|---|
| P0 · pilot Android | Katalog, detail, pencarian, masuk dan daftar dengan Google atau OTP WhatsApp dan email, pemulihan akun lama, keranjang, ambil di pabrik, pengiriman di wilayah tervalidasi, transfer manual penuh, bukti bayar, permintaan penawaran (RFQ), pelacakan, beli lagi, bantuan, privasi |
| P1 · setelah alur inti stabil | QRIS, DP dan pelunasan, COD sesuai kelayakan, notifikasi perubahan status, riwayat RFQ lintas perangkat, alamat tersimpan, keranjang dua arah berversi |
| P2 · setelah evaluasi penggunaan | Favorit lintas perangkat, kalkulator luas berbasis konversi resmi SKU, pengiriman bertahap, permintaan retur atau pembatalan mandiri |
| Di luar aplikasi pelanggan | Persetujuan internal, pembuatan SPK, alokasi stok manual, penerbitan faktur, penilaian prospek, HRIS, dan terminal karyawan |

P0 adalah batas kelulusan Android. P1 dapat berjalan setelah evaluasi dan tidak menghalangi replikasi P0 ke iOS. Fitur bersyarat disembunyikan bila kontrak server atau operasi pendukungnya belum siap. Jika pengiriman belum siap, uji internal boleh berjalan dengan pengambilan di pabrik saja. Kelulusan P0 masih memerlukan pengujian pengiriman.

## 2. Alur pelanggan dan navigasi

Empat tab tetap **Beranda · Katalog · Pesanan · Akun**. Keranjang tersedia melalui ikon berlabel aksesibel di pojok kanan atas Beranda, Katalog dan Detail. Tab mempertahankan posisi gulir, kueri dan filter. Detail produk, checkout, pembayaran dan RFQ memakai layar turunan. Sign In dan Sign Up memakai layar penuh yang terpisah dari tab utama. Setelah autentikasi dan penyelesaian profil yang diperlukan, pulihkan niat pengguna tanpa mengirim transaksi otomatis.

| Alur | Jalur utama | Titik selesai |
|---|---|---|
| Autentikasi pelanggan | Akun atau aksi privat → Masuk atau Daftar → Google atau OTP WhatsApp/email → ERP mengesahkan identitas dan profil kanonis → kembali ke tujuan | Sesi pelanggan ERP sah dan akun tunggal yang konsisten lintas platform |
| Belanja siap stok | Cari → detail → atur jumlah → keranjang → masuk bila perlu → pilih pengiriman → tinjau → buat pesanan | Nomor pesanan dan instruksi pembayaran resmi |
| Kebutuhan proyek | Detail atau paket CMS → minta penawaran → masuk → lengkapi volume dan lokasi → kirim | Nomor penawaran ERP dan opsi hubungi Sales |
| Lanjutkan transaksi | Beranda → pesanan aktif → instruksi → unggah bukti → cek hasil | Bukti diterima untuk diperiksa, lalu status berubah sesuai Finance |
| Beli lagi | Pesanan selesai → beli lagi → periksa perubahan → tambahkan yang tersedia | Keranjang baru atau gabungan yang disetujui pelanggan |
| Cek pengiriman | Pesanan → detail → status pengiriman | Nomor pengiriman bila tersedia, waktu pembaruan dan bantuan |

Contoh penggunaan harian — seorang mandor membeli 120 m² paving pekan lalu. Hari ini tersedia 80 m². **Beli lagi** menampilkan selisih 40 m² dan harga terbaru. Ia dapat mengubah jumlah menjadi 80 m² atau meminta penawaran untuk 120 m². Aplikasi tidak memecah pesanan atau membuat transaksi tanpa persetujuannya.

## 3. Persyaratan fungsional P0

### F01 · Beranda dan katalog

- Tampilkan pencarian nama, kode atau spesifikasi. Saat ada transaksi aktif, prioritaskan pesanan yang menunggu tindakan pelanggan, lalu pesanan paling baru. Tampilkan **Lihat semua** bila lebih dari satu.
- Ambil kategori dari respons katalog. Petakan urutan `popular` menjadi **Unggulan**, lalu `price_asc`, `price_desc`, `name_asc`. Urutan bawaan saat ini mendahulukan produk yang ditandai unggulan. Jangan mengklaim data penjualan terlaris.
- Tampilkan maksimal satu kampanye CMS yang relevan. Paket proyek mengarah ke RFQ dan tidak diperlakukan sebagai SKU stok. Kegagalan CMS tidak boleh menghentikan katalog.
- Gunakan pencarian dengan jeda 300 ms. Abaikan respons kueri lama. Simpan produk terakhir dilihat di perangkat dan hapus item yang sudah tidak dipublikasikan saat penyegaran.
- **Diterima bila** pelanggan tanpa akun dapat menemukan produk lewat kode, membuka detail dan kembali ke posisi daftar semula. Hasil kosong menawarkan hapus filter atau ajukan kebutuhan proyek.

### F02 · Detail dan aturan pembelian

Galeri, nama, kode, dimensi, mutu, spesifikasi teknis, harga per `uom`, minimum pembelian (`moq`), ketersediaan, estimasi waktu dan berat bila valid. Gunakan `available_qty` untuk ketersediaan jual. Jangan menampilkan `physical_qty` sebagai stok siap jual. Data hilang tidak boleh berubah menjadi stok atau harga nol yang terlihat sah.

| Kondisi, dievaluasi dari atas | Keputusan pelanggan |
|---|---|
| Produk tidak aktif, tidak dipublikasikan, atau telah dihapus | Hentikan pembelian dan tawarkan kembali ke katalog |
| `MAKE_TO_ORDER` atau `unit_price <= 0` | Tampilkan **Dibuat sesuai pesanan** dan **Minta penawaran**. Jangan tampilkan Rp0 atau harga final |
| Stok belum diketahui atau data kedaluwarsa | Izinkan draf lokal, minta penyegaran sebelum checkout |
| `AUTO` atau `READY_STOCK` dengan harga positif, stok di bawah minimum | Tawarkan RFQ, jelaskan mengapa pembelian langsung belum tersedia |
| Jumlah di atas stok, stok masih memenuhi minimum | Tawarkan koreksi jumlah atau RFQ untuk keseluruhan kebutuhan |
| Stok cukup dan jumlah valid | Tampilkan harga per satuan, subtotal perkiraan dan **Tambah ke keranjang** |

Jumlah awal mengikuti minimum positif, standar 1 jika minimum tidak diatur. Minimum adalah batas bawah. Kelipatan hanya berlaku bila ERP mendefinisikannya. Checkout saat ini menggunakan jumlah bulat. Tolak pecahan dengan penjelasan, tanpa membulatkan pesanan pelanggan. Tampilkan promo hanya jika `0 < promo_price < unit_price`. Server harus menyamakan aturan harga katalog dan checkout sebelum pilot. Satuan seperti m² dan buah tidak boleh dijumlahkan atau dikonversi tanpa faktor resmi.

**Diterima bila** semua pintu masuk, termasuk rekomendasi, tautan langsung, dan beli lagi, memakai keputusan yang sama. Stok kurang tidak otomatis mengaktifkan `allow_mto_fallback`.

### F03 · Sign In, Sign Up, identitas dan privasi

#### F03.1 · Layar masuk dan daftar

Kedua layar menampilkan **Lanjutkan dengan Google**, **OTP WhatsApp**, dan **OTP email** dalam urutan tersebut. OTP membuka formulir sesuai kanal dan kebutuhan daftar atau masuk. Gunakan status pengiriman, tujuan tersamarkan, kode enam digit, jeda kirim ulang, serta pembatalan. Sediakan OTP saat Google dibatalkan, ERP belum mengaktifkan ID token, atau layanan Google gagal.

#### F03.2 · Identitas dan sesi pelanggan ERP

1. Android mengambil ID token melalui Credential Manager. Klien mengirim ID token dan nonce mentah ke ERP. ERP memverifikasi melalui Supabase dan menerbitkan cookie pelanggan. Aktifkan setelah pengujian public client ID, audience dan paket serta tanda tangan Android.
2. ERP menggunakan ID akun kanonis. Identitas Google dengan email terverifikasi dapat menaut ke akun OTP dengan email ternormalisasi yang sama, dengan nomor WhatsApp, perusahaan, relasi ERP, dan riwayat tetap melekat. Akun Google baru dapat masuk sebelum melengkapi profil.
3. Gunakan OTP ERP untuk mendaftar, masuk, dan pemulihan resmi. Penanda Apple historis tidak muncul sebagai badge. Pemulihan akun lama memerlukan bukti kepemilikan dan mempertahankan ID serta relasinya.
4. Simpan cookie HttpOnly per origin dalam secure storage. Pulihkan sesi melalui ERP saat aplikasi dibuka kembali. Keluar mencabut sesi. Draf tetap terikat ke akun ERP. Penghapusan akun membersihkan partisi akun setelah konfirmasi ERP.
5. Sediakan **Edit profil** dan petunjuk melengkapi WhatsApp. Ikuti konflik nomor dan aturan checkout ERP. Privasi memakai persetujuan dari profil ERP. Penghapusan di aplikasi menunggu kontrak autentikasi ulang yang diuji.


### F04 · Keranjang dan beli lagi

- Keranjang tamu bertahan saat aplikasi ditutup. Saat masuk, gabungkan SKU identik dengan `max(qty_tamu, qty_akun)` sekali, mengikuti pola web. Tunjukkan hasil dan sediakan koreksi. Simpan hasil sebelum menghapus draf tamu.
- Tinjau setiap baris dengan harga kini, satuan, minimum, jumlah, subtotal dan alasan bila tidak dapat dibeli. Tampilkan jumlah jenis produk pada lencana. Aksi hapus dapat diurungkan sebelum checkout.
- Untuk P0, perlakukan `cart_snapshot` sebagai saran pemulihan. Tawarkan pemulihan hanya setelah validasi katalog. Jika ada perbedaan antarperangkat, minta pelanggan memilih isi yang hendak digunakan. Jangan menimpa keranjang web secara diam-diam. Tunda sinkronisasi otomatis dua arah sampai revisi server tersedia.
- Beli lagi memuat ulang setiap SKU dari pesanan selesai. Kelompokkan menjadi tersedia, berubah, hanya RFQ, dan tidak dijual. Tampilkan jumlah serta harga lama dan baru. Minta persetujuan sebelum menambahkan. Jika SKU sudah ada, tampilkan jumlah gabungan untuk ditinjau.

**Diterima bila** percobaan login berulang tidak menaikkan jumlah, item bermasalah tetap terlihat sampai diselesaikan, dan hanya baris yang benar-benar dipesan dihapus setelah server mengonfirmasi transaksi.

### F05 · Checkout dan pengiriman

**Tahap 1 — Penerimaan.** Isi kontak dari sesi. Untuk `PICKUP`, tampilkan lokasi resmi, petunjuk pengambilan dan ongkir Rp0. Untuk `DELIVERY`, minta alamat lengkap, kode pos lima digit, kota terverifikasi dan catatan opsional. Jika lokasi di luar jangkauan, tawarkan pengambilan atau RFQ. Jangan mewajibkan izin lokasi.

**Tahap 2 — Tinjauan.** Server mengembalikan perhitungan valid yang mencakup baris, satuan, jumlah, diskon, subtotal, rincian pajak, ongkir, total, metode bayar dan masa berlaku. Tunjukkan ongkir yang belum diketahui sebagai **Belum dihitung**. Perubahan alamat, produk, jumlah atau metode membatalkan perhitungan lama. Tunjukkan selisih dan minta persetujuan ulang sebelum mengirim.

**Tahap 3 — Kirim.** Kunci tombol setelah satu ketukan. Server memvalidasi ulang kepemilikan sesi, publikasi, MOQ, stok, harga dan total dalam transaksi. Simpan nomor pesanan dari hasil server. Jika koneksi putus setelah pengiriman, tampilkan **Memeriksa pesanan** dan lakukan rekonsiliasi sebelum menawarkan percobaan lain.

**Contoh uji fiktif.** Sebanyak 60 m² × Rp105.000 menghasilkan subtotal Rp6.300.000. Bila ongkir resmi Rp120.000 dan pajak sudah termasuk, total Rp6.420.000. Pengambilan dengan harga yang sama menghasilkan Rp6.300.000. Tampilkan rincian pajak dari server tanpa menambahkannya untuk kedua kali.

### F06 · Pembayaran

- P0 memakai transfer manual penuh setelah nomor pesanan terbit. Ambil instruksi rekening, pemilik, nominal, dan kontak bantuan dari konfigurasi resmi server. Jika instruksi belum tersedia, sediakan muat ulang dan bantuan. Jangan menanam nomor rekening di aplikasi.
- Pelanggan memilih foto bukti, melihat pratinjau, mengganti atau menghapusnya, lalu mengirim satu kali. Usulan batas pilot adalah JPEG, PNG atau WebP sampai 5 MB setelah optimasi. Server memeriksa berkas dan mengikatnya ke pesanan serta pemilik. Jika pemilih dibatalkan, pertahankan halaman.
- Bedakan berkas terunggah, konfirmasi diterima, dan pembayaran terverifikasi. Jika unggah sukses tetapi konfirmasi gagal, gunakan kembali referensi privat setelah pengecekan status. Jangan mengunggah ulang otomatis atau meminta transfer kedua.
- P1 mengaktifkan QRIS hanya dengan sumber QR dan status transaksi resmi. DP memerlukan jumlah jatuh tempo dan saldo dari server. COD memerlukan kelayakan wilayah serta metode penerimaan. COD tidak menawarkan DP atau bukti transfer.

**Diterima bila** satu bukti terkait satu pesanan, Finance dapat meninjaunya, dan aplikasi tidak memberi label **Lunas** hanya karena unggah berhasil.

### F07 · Penawaran proyek

Gunakan identitas pelanggan yang sudah masuk. Isi produk, satuan dan jumlah secara otomatis dari halaman asal. Minta lokasi proyek dan jumlah secara eksplisit. Untuk kebutuhan umum atau paket, sediakan nama kebutuhan, satuan dan catatan spesifikasi. Tampilkan ringkasan sebelum mengirim. Pilot mengirim satu produk atau satu paket per RFQ sesuai bentuk kontrak web.

Sukses memerlukan `quotation_number`. Tampilkan nomor yang bisa disalin, volume, lokasi, dan **Hubungi Sales** melalui kanal resmi. Jika WhatsApp tidak tersedia, tawarkan salin pesan. Simpan referensi lokal milik akun dengan penanda **Di perangkat ini**. Status terkini lintas perangkat masuk P1. Nilai estimasi dari rute publik dapat memakai harga cadangan sehingga disembunyikan sampai Sales menetapkan harga.

**Diterima bila** satu pengajuan menghasilkan satu draf penawaran Sales yang dapat ditemukan dengan nomor yang sama, tanpa reservasi stok, tagihan, atau pesanan otomatis.

### F08 · Pesanan, pelacakan dan bantuan

Pisahkan **Aktif** dan **Riwayat**. Cari nomor dalam data milik pelanggan. Detail berisi nomor, waktu, barang, rincian biaya, jenis penerimaan, status bayar, pemenuhan, nomor pelacakan bila ada, dan bantuan. Urutkan berdasarkan waktu server. Segarkan saat membuka halaman, kembali ke aplikasi dan tarik untuk memuat ulang.

| Data ERP | Tampilan dan tindakan |
|---|---|
| `PENDING_PAYMENT` dan tagihan belum dibayar | Menunggu pembayaran · Lihat cara bayar |
| `PAYMENT_SUBMITTED` atau `AWAITING_VERIFICATION` | Bukti sedang diperiksa · Lihat detail |
| `PENDING_VERIFICATION` dengan COD | Menunggu konfirmasi toko · Lihat detail |
| `PAID` atau `VERIFIED` pada pembayaran | Pembayaran diterima. Gunakan **Lunas** hanya untuk pembayaran penuh terkonfirmasi |
| `PROCESSING`, produksi `PENDING_SPK` atau `IN_PRODUCTION` | Sedang diproses atau Sedang diproduksi sesuai data. Hindari kode internal dan perkiraan buatan |
| `READY_TO_SHIP` | Siap dikirim atau Siap diambil sesuai metode dan konfirmasi toko |
| `DISPATCHED` | Dalam pengiriman · Tampilkan pelacakan resmi bila ada |
| `COMPLETED` atau `CANCELLED` | Selesai atau Dibatalkan · Tutup aksi bayar. Beli lagi hanya pada pesanan selesai |
| Status tidak dikenal atau bertentangan | Status perlu diperbarui · Segarkan atau hubungi bantuan |

Status terminal mengalahkan ajakan bayar. Status pembayaran dan pemenuhan ditampilkan terpisah. Lewati tahap produksi untuk stok siap jual. Pesanan lama `MTO` atau `HYBRID` tetap dapat dibaca walau pilot mengarahkan pembelian khusus baru ke RFQ. Jangan menampilkan persentase produksi atau jadwal kirim tanpa data pelanggan yang disahkan.

**Diterima bila** perubahan status ERP terlihat setelah penyegaran tanpa membuat pesanan baru, dan tautan ke pesanan meminta validasi sesi serta kepemilikan sebelum menampilkan data.

## 4. Integrasi dengan FHTBS-ERP

### 4.1 Kontrak yang ditemukan di kode

Rute di bawah berasal dari tinjauan statis. Ketersediaan rute belum membuktikan konfigurasi produksi atau keberhasilan transaksi nyata. Semua jalur dimulai dari origin ERP yang dikonfigurasi per lingkungan.

| Tujuan | Metode dan rute | Catatan integrasi |
|---|---|---|
| Etalase | `GET /api/cms/shop`, `GET /api/shop/products`, `GET /api/shop/products/:id` | Daftar mendukung `q`, `category`, `sort`, `featured` serta hasil `data` dan `categories`. Gunakan `gallery_urls` |
| Daftar OTP existing | `POST /api/shop/auth/register/request-otp` dan `/api/shop/auth/register/verify-otp` | `customer_name, phone, email, company, channel, consents`, lalu `challenge_id, otp_code` |
| Masuk OTP existing | `POST /api/shop/auth/login/request-otp` dan `/api/shop/auth/login/verify-otp` | `identifier` dan `channel` bernilai `WHATSAPP` atau `EMAIL`. Verifikasi mengatur cookie `shop_customer_token` |
| Sesi | `GET /api/shop/customer-session`, `POST /api/shop/auth/logout` | Verifikasi mengirim data pelanggan dan `session_expires_at`. Jangan mengharapkan token di JSON. Untuk mutasi berbasis cookie dari klien tanpa Origin, sertakan `X-Requested-With` sesuai middleware |
| Keranjang | `POST /api/shop/customer-cart-sync` | `cart_items` berisi produk dan jumlah. Rute menulis snapshot prospek CRM. Sesi dapat memuat `cart_snapshot` |
| RFQ | `POST /api/public/rfq` | Kontak, perusahaan, `project_location`, `item_id` bila ada, nama, kode, `uom`, `qty`, `notes`, `source_module`. Hasil mencakup `quotation_number` |
| Pesan | `POST /api/shop/checkout` | Nama, telepon, email, alamat, kota, metode kirim dan bayar, catatan, `items[{item_id,qty}]`. Hasil memuat `order_number`, `total_amount`, status dan `payment_instructions` |
| Riwayat | `GET /api/shop/customer-orders`, `GET /api/shop/orders/:orderNumber` | Daftar berisi item dan instruksi. Selaraskan pemeriksaan kepemilikan untuk daftar dan detail sebelum pilot |
| Konfirmasi | `POST /api/shop/orders/:orderNumber/confirm-payment` | Rute saat ini menerima `payment_ref`, `sender_name`, `payment_proof_url`. Perlu pengikatan bukti privat dan aturan transisi |
| Privasi | `POST /api/auth/consent`, `POST /api/auth/erasure-request` | `marketing` dan `profiling` terpisah. Rute penghapusan dapat langsung menyelesaikan permintaan dan mencabut sesi |

Pelanggan memakai sesi toko. Jangan memakai kredensial staf, `/api/mobile/*` internal, atau akses langsung ke SQLite/Supabase ERP. Jalur `/api/erp/shop-management/*` tetap milik ERP. Toko mengirim pesanan atau RFQ, lalu ERP menangani reservasi, verifikasi Finance, SPK bila diperlukan, surat jalan dan faktur. Aplikasi membaca bagian yang sudah disetujui untuk pelanggan.

### 4.2 Pekerjaan backend sebelum pilot transaksi

Kode **B01–B08** adalah usulan perubahan. Nama rute tambahan di bawah adalah rancangan kontrak yang perlu disepakati. Pertahankan kompatibilitas toko web dan gunakan layanan bisnis yang sama di kedua kanal.

| ID | Temuan pada versi yang ditinjau | Syarat lulus |
|---|---|---|
| B01 · Identitas | Gateway mengizinkan prefix toko. Detail dan konfirmasi belum memperlihatkan pemeriksaan pemilik langsung. Daftar juga mengaitkan data lewat kontak dan relasi CRM | Server mewajibkan sesi untuk transaksi aplikasi, memeriksa pemilik pada setiap akses dan membatasi kolom respons. Tautkan transaksi lama melalui verifikasi yang jelas. Bila web mempertahankan akses tamu, gunakan akses terbatas yang diverifikasi terpisah |
| B02 · Katalog | Pencarian daftar, detail dan checkout belum seragam dalam pemeriksaan publikasi, minimum dan promo | Satukan aturan SKU terbit, harga yang sah, MOQ, bilangan bulat per satuan dan stok tersedia. Uji dua perangkat berebut stok terakhir. Pesanan yang batal atau kedaluwarsa melepas reservasi tepat sekali sesuai kebijakan ERP |
| B03 · Biaya | Checkout kini menerima jarak dari klien dan menghitung ongkir dari jarak tersebut. UI web menghitung DP sendiri | Tambahkan perhitungan di server sebelum checkout, validasi alamat dan cakupan, serta kunci perhitungan ke pelanggan dan isinya. Server menghitung kembali saat kirim dan meminta persetujuan bila berubah |
| B04 · Pengiriman ulang | Middleware saat ini menyimpan respons kunci eksplisit di memori selama 60 detik | Simpan identitas operasi, pemilik, ringkasan isi dan hasil transaksi secara tahan restart. Satu operasi tidak boleh menghasilkan dua pesanan, dua draf RFQ atau dua konfirmasi |
| B05 · Bukti | UI web memakai `/api/upload/base64`. Jalur itu tidak tercantum sebagai jalur pelanggan publik di gateway | Sediakan unggah privat khusus pesanan dengan otorisasi pemilik, pemeriksaan berkas, pembatasan ukuran, akses Finance dan referensi terikat. Cegah status selesai, batal atau lunas mundur ketika konfirmasi diulang |
| B06 · OTP dan konfigurasi | Tersedia mode sandbox OTP dan instruksi pembayaran statis pada rute toko | Nonaktifkan sandbox dan pratinjau kode di produksi. Uji gateway aktual, penerima dana, lokasi pengambilan, kontak resmi serta batas wilayah dengan penanggung jawab bisnis |
| B07 · RFQ dan privasi | Rute publik membuat draf dengan nilai cadangan dan snapshot keranjang terhubung ke prospek | Kaitkan nomor penawaran dengan akun terverifikasi, pisahkan estimasi internal dari harga disetujui, cegah nilai cadangan menjadi penawaran final dan hormati pilihan penggunaan data |
| B08 · Google dan OTP | ERP menukar token Google terverifikasi menjadi sesi pelanggan. OTP memakai rute daftar dan masuk berdasarkan kanal. | Uji audience Google, penggabungan akun, sesi, perubahan profil, dua kanal OTP, dan pemulihan akun lama. |

**Contoh kontrak tambahan yang diusulkan**

| Operasi | Permintaan | Hasil yang diperlukan |
|---|---|---|
| `POST /api/shop/checkout/preview` | Daftar item dan jumlah, metode penerimaan, alamat dan kode pos bila dikirim, metode bayar | `preview_id`, `expires_at`, harga dan ketersediaan per baris, ongkir, rincian pajak termasuk atau di luar subtotal, total, metode yang diizinkan |
| `POST /api/shop/checkout` diperluas | Isi tervalidasi, `preview_id`, header `Idempotency-Key` unik per niat | Hasil lama ditambah referensi operasi. Jika berubah, kembalikan konflik terstruktur dan rincian yang harus ditinjau |
| `GET /api/shop/operations/:operationId` | ID operasi yang dibuat klien sebelum mengirim, sama dengan kunci idempotensi, beserta sesi | `processing`, `succeeded` beserta nomor hasil, `failed` atau `not_found`. Periksa pemilik sebelum mengembalikan data |
| `POST /api/shop/orders/:orderNumber/proofs` | Berkas privat untuk pesanan aktif | `proof_id` yang diterima rute konfirmasi, tanpa URL publik. Verifikasi keterkaitan di server |

Gunakan identitas operasi yang sama untuk percobaan ulang dengan isi identik. Tolak kunci yang dipakai dengan isi berbeda. Saat respons hilang, periksa hasil terlebih dahulu. Jika status masih diproses, tunggu. Jika belum ditemukan, tawarkan ulang dengan kunci yang sama selama jaminan idempotensi berlaku. Bila hasil tak dapat dipastikan, sediakan bantuan dan hentikan pengiriman baru sampai rekonsiliasi selesai.

## 5. Panduan rekayasa Flutter

- **Struktur.** Pisahkan HTTP, sesi, penyimpanan, tema dan format ke `lib/core`. Gunakan fitur autentikasi, akun, katalog, checkout, pembayaran, pesanan dan RFQ pada `lib/features`. Hubungkan Credential Manager di Android melalui adapter platform. Gunakan OTP dan profil melalui klien ERP yang sama.
- **Data lokal.** Gunakan SQLite dengan WAL, migrasi teruji, transaksi dan indeks pemilik serta ID item untuk draf, daftar terakhir dilihat dan referensi operasi. Patuhi kebijakan cache server. Rute produk mengirim `no-store`. P0 tidak menyimpan salinan respons katalog sebagai katalog offline. Simpan draf pilihan pengguna seminimal mungkin dan muat ulang detail saat daring.
- **Koneksi terputus.** Izinkan revisi draf lokal. Tampilkan kapan informasi terakhir divalidasi jika tersedia. Sign In, Sign Up, penautan provider, OTP verifikasi, checkout, RFQ, konfirmasi pembayaran dan penghapusan akun memerlukan koneksi serta aksi sadar. Jangan memutar ulang transaksi tersebut melalui antrean otomatis. Sinkronisasi draf yang diizinkan dapat memakai antrean persisten dengan jeda ulang bertahap.
- **Pembaruan.** P0 memakai REST saat halaman dibuka, aplikasi aktif kembali dan pengguna menyegarkan. Gunakan jeda minimal 30 detik untuk penyegaran otomatis halaman pesanan aktif saat terlihat. Hentikan di latar belakang. Event `shop:catalog_updated` ada di web, tetapi kanal Socket.IO saat ini meminta autentikasi ERP. Tunda langganan hingga kanal pelanggan tersedia.
- **Data pribadi.** Pisahkan data tamu dan akun. Simpan sesi dalam penyimpanan aman perangkat. Keluarkan token, authorization code, tiket onboarding, alamat, kontak, isi dokumen, kode OTP, foto dan nomor rekening dari log. Bersihkan berkas sementara setelah selesai atau dibatalkan. Jangan tampilkan atribut penilaian CRM, catatan internal armada atau detail staf.
- **Pemulihan.** Pada 401, kembali ke Sign In dengan konteks tersimpan. OTP hanya diperlukan saat verifikasi kontak atau penautan. Pada akses ditolak, tutup detail dan kembali ke daftar. Pada konflik, baca kode bisnis dan tinjau ulang. Pada pembatasan permintaan, hormati waktu tunggu. Pada gangguan server, pertahankan isian dan bedakan kegagalan pasti dari hasil yang belum diketahui.

## 6. Pengujian penerimaan

Gunakan data uji dan lingkungan staging terpisah. Hasil di bawah adalah target verifikasi. Tidak ada transaksi riil yang dijalankan saat penyusunan dokumen ini.

| ID | Skenario | Bukti kelulusan |
|---|---|---|
| AT01 | Cari kode ketika jaringan lambat, ubah filter dua kali, buka detail lalu kembali | Hasil terakhir benar, posisi dan filter pulih, produk ditarik dari publikasi tidak dapat dipesan |
| AT02 | MOQ 10, stok 12, masukkan 9, 10, 12, 13 dan 10,5 | Hanya 10 dan 12 bisa checkout. Jumlah lain mendapat alasan dan opsi koreksi |
| AT03 | Login dari keranjang dengan SKU sama berjumlah 4 dan 7, lalu sesi kedaluwarsa | Gabungan 7, tidak berlipat setelah masuk kembali. Akun berikutnya tidak melihat draf sebelumnya |
| AT04 | Harga berubah setelah tinjauan dan dua pelanggan memilih stok terakhir | Tampilkan selisih, minta persetujuan baru, hanya satu reservasi berhasil untuk stok terakhir |
| AT05 | Ganti kirim ke ambil, lalu masukkan kode pos di luar jangkauan | Ongkir pengambilan nol, biaya lama hilang, pengiriman di luar layanan ditolak dengan alternatif |
| AT06 | Ketuk dua kali, putus koneksi setelah kirim, mulai ulang aplikasi dan layanan | Setelah pemulihan ada satu nomor pesanan, satu reservasi dan satu hasil di web serta ERP |
| AT07 | Unggah bukti, konfirmasi terputus, Finance memverifikasi saat aplikasi ditutup | Buka kembali menunjukkan status resmi. Tidak ada bukti ganda atau permintaan bayar ulang |
| AT08 | RFQ untuk produk tanpa harga dan paket CMS | Nomor cocok dengan draf Sales. Tidak ada nominal fiktif, pesanan maupun reservasi |
| AT09 | Pesanan stok, produksi, campuran, dibatalkan dan selesai dari web | Timeline sesuai metode dan data yang tersedia. Beli lagi memvalidasi SKU dan harga hari ini |
| AT10 | Dua akun uji terpisah, logout, tautan lama, bukti privat, opsi privasi | Hanya pemilik bisa membaca dan bertindak. Tidak ada data akun lama pada perangkat setelah keluar |
| AT11 | Font 200%, TalkBack, tema gelap, layar 320 dp, papan ketik terbuka, izin foto ditolak | Harga, satuan, total, kesalahan dan aksi tetap terbaca serta dapat dijangkau |
| AT12 | CMS gagal, aplikasi dibuka tanpa jaringan, koneksi kembali | Draf bertahan, informasi belum diverifikasi ditandai dan tidak ada transaksi yang terkirim otomatis |
| AT13 | Masuk dan daftar melalui Google serta OTP WhatsApp dan email pada Android fisik | Sesi ERP valid, pembatalan aman, pilihan OTP tetap tersedia. |
| AT14 | Akun OTP website, email Google terverifikasi yang sama, dan login paralel | ID dan riwayat ERP tetap sama. Transaksi paralel memakai satu akun. |
| AT15 | Token salah audience atau kedaluwarsa, callback diputar ulang, state/nonce tidak cocok, aplikasi dimatikan saat otorisasi, keluar dan hapus akun | Semua bukti tidak sah ditolak. Tidak ada rahasia di log/URL, sesi dicabut, callback valid diproses sekali, akun lain tidak mendapat akses |
| AT16 | Bandingkan Sign In dan Sign Up dengan referensi pada layar standar, 320 dp, layar pendek, landscape, pembesaran 200% dan tema gelap | Foto mendekati 76%, full-bleed dan sudut bawah membulat pada layar yang cukup. Panel putih, heading dan dua tombol resmi setara, tautan Burgundy, tidak overflow, semua aksi dapat dijangkau. Ulang pada iOS di fase E |

## 7. Tahap rilis dan ukuran keberhasilan

| Tahap | Keluaran dan penanggung jawab |
|---|---|
| A · Persiapan | Product, Sales dan Finance menyepakati cakupan pilot, metode bayar, aturan reservasi, wilayah dan bantuan. Backend menutup B01–B08 yang relevan sebelum transaksi pelanggan. Siapkan kredensial OAuth staging/release dan daftarkan akun uji Google bila audience masih dalam mode pengujian |
| B · Android internal | Tim Flutter membangun autentikasi Google dan OTP dan satu alur lengkap dari katalog ke bukti bayar serta satu RFQ ke Sales. QA memeriksa nomor dan nilai yang sama dari web serta ERP |
| C · Android terbatas | Libatkan pembeli pribadi dan proyek. Pantau keberhasilan checkout, RFQ, beli lagi dan pemulihan jaringan. Perbaiki hambatan sebelum memperluas distribusi |
| D · Android stabil | Bekukan kontrak P0, token, salinan UI, rekaman alur, data uji dan hasil AT01–AT16. Product, Engineering, QA dan operasional menyetujui bukti kelulusan |
| E · iOS | Gunakan ulang fitur, aturan, skema, tema dan pengujian Flutter. Sesuaikan konfigurasi Google iOS, navigasi, izin, Keychain, pemilih media, tautan, VoiceOver dan area aman. Verifikasi bahwa akun yang dibuat di Android dapat masuk ke pelanggan ERP yang sama di iOS melalui provider yang sama atau yang ditautkan. Ulang AT01–AT16 di perangkat nyata dan pilot TestFlight sebelum rilis |

**Ambang keputusan Android → iOS yang diusulkan**

- Minimal 14 hari berturut-turut pada lini rilis stabil, sedikitnya 50 pelanggan uji, 500 sesi, 50 checkout valid dan 10 RFQ. Bila sampel belum cukup, lanjutkan pilot Android.
- Sesi tanpa crash ≥99,5%. Keberhasilan teknis checkout ≥98% dari niat kirim valid yang mendapat hasil sukses unik setelah rekonsiliasi. Hitung sekali per niat, laporkan penolakan bisnis secara terpisah dan jangan keluarkan timeout yang belum terselesaikan.
- Nol pesanan atau tagihan ganda, nol akses lintas pelanggan, nol selisih total terhadap ERP, nol masalah kritis atau tinggi yang belum ditutup. AT01–AT16 lulus seluruhnya.
- Pada Android kelas menengah dalam mode rilis dan profil jaringan uji yang disepakati, persentil ke-95 waktu dari pembukaan katalog sampai daftar bisa disentuh ≤2,5 detik. Catat model, versi OS, jumlah SKU dan kondisi jaringan.
- Ukur juga waktu menemukan status pesanan, rasio beli lagi yang masuk keranjang dan RFQ yang diterima Sales. Gunakan peristiwa minimal tanpa identitas langsung, sesuai pilihan privasi. Tinjau hasil per versi sebelum menetapkan target adopsi.

**Validasi build.** Jalankan `flutter analyze`, `flutter test`, pengujian integrasi di perangkat Android fisik, pengujian kontrak API dan pemeriksaan performa mode profile/release. Lakukan uji regresi toko web serta pengujian sesi pelanggan yang sudah ada. Jika terjadi kesalahan nominal, transaksi ganda, atau akses data lintas akun, hentikan fitur terdampak melalui konfigurasi server, pertahankan akses aman ke riwayat dan bantuan, lalu rekonsiliasi sebelum dibuka lagi.

## 8. Dasar peninjauan

Tinjauan statis [FHTBS-ERP pada bc4e5d5](https://github.com/eghyal/FHTBS-ERP/tree/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1) dan [Paving Joss Mobile pada 007eb94](https://github.com/eghyal/Mobile-Apps/tree/007eb94de89fb086e9c88b50c943269060122a90). Periksa perubahan kontrak saat mulai implementasi.

- [PRD aplikasi pendamping](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/docs/MOBILE_APP_PRD_AND_GUIDANCE.md) dan [dependensi Flutter](https://github.com/eghyal/Mobile-Apps/blob/007eb94de89fb086e9c88b50c943269060122a90/pubspec.yaml).
- [Produk dan checkout](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/routes/shop/publicStorefrontRoutes.ts#L296), [tipe data](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/types/shop.ts), [keranjang web](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/hooks/useShopCart.ts) dan [checkout web](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/features/public/components/shop/CheckoutModal.tsx).
- [Sesi, privasi, pesanan dan pembayaran](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/routes/shop/customerAuthOrdersRoutes.ts), [layanan OTP](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/services/shopCustomerAuthService.ts), [RFQ dan CMS](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/routes/hrRoutes.ts#L515) dan [pengelolaan pesanan ERP](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/routes/shop/erpShopManagementRoutes.ts).
- [Urutan middleware](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/server.ts#L318), [gateway dan Socket.IO](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/middleware/serverBootstrap.ts), [proteksi permintaan](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/middleware/securityHardening.ts#L195) dan [idempotensi](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/middleware/idempotency.ts).

- [Referensi visual Sign In dan Sign Up dari pengguna](https://chatgpt.com/library?file_id=libfile_6a24e1e54ee4819187d5066660d0be7e&account_id=da56d5ef-a84b-4938-b234-988fd2bf0e27).
- Panduan resmi Google — [validasi backend](https://developers.google.com/identity/sign-in/android/backend-auth) dan [branding tombol](https://developers.google.com/identity/branding-guidelines).

**Pembaruan 21 Desember 2026.** Google dan OTP WhatsApp/email menjadi metode pelanggan. Kontrak dan status verifikasi terkini tercatat di [kontrak ERP](docs/erp-contract.md).
