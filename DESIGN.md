---
version: alpha
name: Paving Joss Shop
description: Sistem desain aplikasi belanja material Paving Joss untuk Android dan iOS.
colors:
  primary: "#801D35"
  on-primary: "#FFFFFF"
  primary-pressed: "#621329"
  primary-soft: "#FBECEF"
  brand-crimson: "#B02524"
  canvas: "#FAFAF9"
  surface: "#FFFFFF"
  subtle: "#F5F5F4"
  line: "#E7E5E4"
  control-outline: "#807872"
  ink: "#1C1917"
  ink-secondary: "#57534E"
  success: "#047857"
  success-soft: "#ECFDF5"
  warning: "#92400E"
  warning-soft: "#FFFBEB"
  danger: "#B02524"
  danger-soft: "#FEF2F2"
typography:
  display: {fontFamily: "Plus Jakarta Sans", fontWeight: 800, fontSize: 32px, lineHeight: 1.125, letterSpacing: -0.6px}
  title: {fontFamily: "Plus Jakarta Sans", fontWeight: 700, fontSize: 24px, lineHeight: 1.25}
  section: {fontFamily: "Plus Jakarta Sans", fontWeight: 700, fontSize: 20px, lineHeight: 1.3}
  body: {fontFamily: "Plus Jakarta Sans", fontWeight: 400, fontSize: 16px, lineHeight: 1.5}
  product: {fontFamily: "Plus Jakarta Sans", fontWeight: 600, fontSize: 14px, lineHeight: 1.43}
  label: {fontFamily: "Plus Jakarta Sans", fontWeight: 600, fontSize: 13px, lineHeight: 1.38}
  caption: {fontFamily: "Plus Jakarta Sans", fontWeight: 500, fontSize: 12px, lineHeight: 1.5}
  action: {fontFamily: "Plus Jakarta Sans", fontWeight: 700, fontSize: 16px, lineHeight: 1.25}
  amount: {fontFamily: "JetBrains Mono", fontWeight: 700, fontSize: 20px, lineHeight: 1.4}
  code: {fontFamily: "JetBrains Mono", fontWeight: 500, fontSize: 13px, lineHeight: 1.38}
spacing:
  xs: 4px
  sm: 8px
  md: 12px
  lg: 16px
  xl: 24px
  xxl: 32px
  section: 40px
rounded:
  image: 8px
  control: 12px
  panel: 16px
  sheet: 24px
  full: 999px
components:
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    typography: "{typography.action}"
    rounded: "{rounded.control}"
    height: 52px
  product-image:
    backgroundColor: "{colors.subtle}"
    rounded: "{rounded.image}"
  auth-hero:
    preferredHeightFraction: 0.76
    bottomRadius: 32px
    padding: 0px
  auth-panel:
    preferredHeightFraction: 0.24
    backgroundColor: "{colors.surface}"
    linkColor: "{colors.primary}"
  auth-provider-button:
    minHeight: 48px
    rounded: "{rounded.control}"
    gap: 8px
    google: {backgroundColor: "#FFFFFF", textColor: "#1C1917", borderColor: "#807872"}
  search:
    backgroundColor: "{colors.subtle}"
    textColor: "{colors.ink}"
    rounded: "{rounded.control}"
    height: 48px
---

# Paving Joss Shop · Sistem desain

**Versi 1.1 · 21 Desember 2026 · Android dahulu, iOS setelah pilot stabil**  
Baca bersama [PRD.md](PRD.md) untuk aturan transaksi, kondisi fitur dan kriteria penerimaan. Metadata di atas mendefinisikan tema terang. Satuan desain `px` pada metadata dipetakan ke dp untuk geometri dan sp untuk teks di Flutter. Semua tinggi kontrol menjadi minimum ketika teks diperbesar.

## 1. Arah visual

Bayangkan foto dekat paving dengan tepian presisi, butiran beton yang jelas, dan cahaya pagi dari samping. Di bawah foto, pelanggan langsung melihat **Paving Bata 6 cm**, **Rp105.000 / m²** dan **Siap stok**. Ruang kosong memisahkan ketiga informasi itu dari produk berikutnya. Burgundy muncul saat pengguna memilih atau mengambil tindakan.

| Acuan | Yang diambil | Penerapan khas Paving Joss |
|---|---|---|
| Website ERP | Netral Stone, tipografi Plus Jakarta Sans, Crimson | Pertahankan logo resmi dan warna permukaan. Gunakan satuan jual serta istilah yang sama di kedua kanal |
| Aplikasi Flutter pendamping | Ritme 4 dp, angka tabular, kontrol besar, mode gelap | Pakai keluarga huruf dan warna dasar aktual. Kurangi panel dan tampilkan produk dengan lebih lapang |
| Nike | Foto sebagai fokus dan perbedaan tegas antara judul editorial dan informasi produk | Satu foto proyek dengan judul pendek. Hindari slogan besar yang menggeser pencarian atau status pesanan |
| E-Commerce Minimal | Kisi produk tanpa bingkai, harga mudah dibandingkan, ringkasan transaksi sederhana | Pertahankan geometri rapi, sudut sedikit membulat dan tombol utama mudah dijangkau ibu jari |

**Aturan utama.** Satu bidang pandang memiliki satu aksi berisi warna yang dominan. Pada layar penelusuran cukup gunakan kartu yang dapat diketuk. Pada layar transaksi selalu tampakkan tindakan berikutnya beserta biaya yang relevan. Untuk pelanggan lama, pesanan yang membutuhkan tindakan tampil sebelum kampanye.

## 2. Warna dan semantik

**Burgundy Red `#801D35`** adalah usulan primer khusus aplikasi belanja. Website dan aplikasi karyawan menggunakan Crimson `#B02524`. Pertahankan warna asli pada aset merek. Gunakan Burgundy untuk tindakan dan pilihan. Hindari dua tombol merah yang saling berebut perhatian.

| Token | Terang | Gelap | Pemakaian |
|---|---|---|---|
| `primary` | `#801D35` | `#FFB2C1` | Aksi utama, tab aktif, fokus dan tautan |
| `on-primary` | `#FFFFFF` | `#380A17` | Teks dan ikon di atas primer |
| `primary-pressed` | `#621329` | `#F198AE` | Latar tombol saat ditekan |
| `primary-soft` | `#FBECEF` | `#411D29` | Permukaan pilihan aktif dengan teks primer dan tanda centang |
| `brand-crimson` | `#B02524` | `#E04F4E` | Aksen identitas yang disetujui, pertahankan warna berkas logo asli |
| `canvas` | `#FAFAF9` | `#0C0E13` | Latar halaman |
| `surface` | `#FFFFFF` | `#151821` | Formulir, bilah tindakan dan lembar bawah |
| `subtle` | `#F5F5F4` | `#1E222D` | Bidang foto, pencarian, tombol nonaktif |
| `line` | `#E7E5E4` | `#262B38` | Garis pemisah dekoratif 1 dp |
| `control-outline` | `#807872` | `#888D99` | Batas yang dibutuhkan untuk mengenali kontrol |
| `ink` | `#1C1917` | `#F5F5F4` | Nama, harga, jumlah dan isi |
| `ink-secondary` | `#57534E` | `#9CA3AF` | Satuan, penjelasan, waktu, tab pasif |
| `success` / `success-soft` | `#047857` / `#ECFDF5` | `#34D399` / `#10332B` | Centang dan teks keberhasilan terkonfirmasi |
| `warning` / `warning-soft` | `#92400E` / `#FFFBEB` | `#FBBF24` / `#37280F` | Jam dan teks menunggu atau perubahan yang perlu ditinjau |
| `danger` / `danger-soft` | `#B02524` / `#FEF2F2` | `#FFA4A4` / `#401C24` | Ikon peringatan, pesan kesalahan atau konfirmasi destruktif |

Gunakan tema sistem sebagai bawaan. Khusus Sign In dan Sign Up, panel autentikasi tetap putih dengan teks gelap dan tautan Burgundy sesuai S05 agar sesuai referensi dan panduan provider. Foto produk selalu mempertahankan warna asli. Di tema gelap, pakai bidang foto netral bila aset memiliki transparansi. Jangan membalik atau mewarnai ulang material.

**Kontras terhitung untuk warna solid** — putih pada Burgundy 9,79∶1, Burgundy pada kanvas 9,37∶1, teks sekunder pada kanvas 7,30∶1, teks pada tombol primer gelap 10,12∶1. Target internal minimal 4,5∶1 untuk teks biasa dan 3∶1 untuk elemen kontrol penting. Periksa ulang setiap kombinasi dengan transparansi, foto atau latar baru. Status selalu memakai teks dan ikon.

## 3. Tipografi, angka dan bahasa

Gunakan **Plus Jakarta Sans** dari aset lokal untuk antarmuka dan **JetBrains Mono** untuk kode serta nominal yang perlu disejajarkan. Tema Flutter yang diperiksa memakai Plus Jakarta Sans walaupun PRD lama juga menyebut Inter. Gunakan font sistem sebagai cadangan selama pemuatan.

| Gaya | Ukuran / tinggi baris | Bobot | Contoh penggunaan |
|---|---|---|---|
| Display | 32 / 36 sp | 800 | “Dari halaman ke jalan.” Maksimal dua baris pada ukuran standar |
| Judul | 24 / 30 sp | 700 | Paving Bata 6 cm |
| Bagian | 20 / 26 sp | 700 | Pesanan aktif |
| Isi dan input | 16 / 24 sp | 400 | Keterangan, alamat, isi formulir |
| Tombol | 16 / 20 sp | 700 | Buat pesanan |
| Nama produk | 14 / 20 sp | 600 | Kartu katalog |
| Harga kartu | 16 / 22 sp | 700 | Plus Jakarta Sans tabular, unit 13 / 18 sp |
| Label | 13 / 18 sp | 600 | Siap stok, Filter, Minimum pembelian |
| Metadata | 12 / 18 sp | 500 | Waktu pembaruan, keterangan tambahan |
| Total | 20 / 28 sp | 700 | JetBrains Mono, Rp6.420.000 |
| Kode | 13 / 18 sp | 500 | JetBrains Mono, nomor pesanan dan SKU |

- Format lokal memakai **Rp105.000 / m²**, **60 m²**, **2,5 kg**, **21 Des 2026, 14.30 WIB** bila zona waktu memang WIB. Tampilkan satuan yang disahkan ERP. Pembaca layar mengucapkan “rupiah per meter persegi”.
- Gunakan kalimat pendek dengan kata kerja. Pilih **Minta penawaran**, **Lihat cara bayar**, **Kirim bukti**, **Beli lagi**. Istilah teknis seperti MTO, MOQ, SPK dan RFQ tetap berada di lapisan data.
- Jangan singkat total menjadi “6,4 jt”. Jika ruang sempit, pindahkan nominal ke baris sendiri. Nama pada kisi boleh dua baris pada skala standar, detail dan label aksesibel memakai nama lengkap. Saat teks besar, ganti tata letak sebelum memotong informasi.
- Harga lama hanya boleh dicoret bila diskon benar-benar valid. Berikan label semantik harga semula dan harga saat ini. Produk tanpa harga pasti memakai **Harga sesuai penawaran**.

## 4. Geometri dan fotografi

### Tata letak adaptif

| Lebar tersedia | Margin sisi | Kolom katalog | Perlakuan |
|---|---|---|---|
| 320–359 dp | 16 dp | 1 | Baris horizontal, foto 104 dp dan informasi fleksibel. Beralih ke susunan vertikal bila teks besar |
| 360–599 dp | 16 dp | 2 | Jarak 12 dp. Pada 360 dp setiap kartu selebar 158 dp |
| 600–839 dp | 24 dp | 3 | Jarak 16 dp, lembar filter dapat menjadi panel samping |
| ≥840 dp | 32 dp | 4 | Area konten maksimum 1.200 dp. Detail dapat membagi galeri dan informasi menjadi dua kolom |

Pada skala teks ≥150%, gunakan daftar satu kolom di ponsel. Pada tablet kurangi jumlah kolom hingga nama, harga dan unit terbaca. Batasi lebar formulir pada 560 dp. Ukur lebar tampilan aktual setelah area aman dan lipatan perangkat.

- Gunakan jarak 4 dp untuk metadata sejenis, 8 dp dari foto ke nama, 12 dp antarkontrol, 16 dp antarbaris, 24 dp antargrup, 32–40 dp antarbagian besar.
- Bilah atas 56 dp dan navigasi bawah minimal 72 dp, ditambah inset sistem. Bilah aksi memiliki padding atas 12 dp, sisi 16 dp dan bawah 12 dp ditambah area aman. Sisakan ruang gulir sebesar tinggi aktual bilah agar konten terakhir tetap terbaca.
- Gambar bersudut 8 dp, kontrol 12 dp, panel penting 16 dp dan lembar bawah 24 dp di dua sudut atas. Bentuk kapsul khusus chip ringkas atau status. Kartu produk datar tanpa kotak luar, bayangan atau gradien. Gunakan garis tipis ketika konten bergulir di belakang bilah tetap.

### Pengarahan foto

1. **Beranda.** Gunakan satu foto proyek berizin rasio 16∶9. Ambil pola pemasangan paving, pertemuan kanstin dengan trotoar, atau detail sambungan saluran. Letakkan judul sebagai teks hidup di bawah foto. Saat gambar hilang, hilangkan blok kampanye.
2. **Katalog.** Kanvas 4∶5, sudut pengambilan dan pencahayaan konsisten. Produk memenuhi kira-kira 75–85% lebar bidang. Gunakan `contain` untuk foto potongan produk agar ujung material utuh. Foto lingkungan boleh dipotong dengan titik fokus yang ditetapkan.
3. **Detail.** Foto pertama menunjukkan produk utuh pada bidang 1∶1. Foto berikutnya menunjukkan tekstur dekat, sisi atau dimensi, lalu contoh pemasangan. Hanya tampilkan gambar yang tersedia. Jangan menebak ukuran dari foto.
4. **Kondisi gagal.** Pertahankan ukuran bidang, tampilkan ikon garis material dan “Foto belum tersedia”. Jangan mengganti satu SKU dengan foto SKU lain. Hindari filter merah, tanda air tambahan, stiker promo bertumpuk, serta foto proyek yang menampilkan informasi privat.

## 5. Komponen Flutter

| Komponen | Bentuk dan perilaku |
|---|---|
| `ShopTopBar` | Identitas resmi atau judul kiri, maksimal dua utilitas kanan. Tombol kembali menggantikan identitas pada layar turunan. Ikon garis 24 dp di area sentuh 48 × 48 dp |
| `ShopNavigation` | Beranda, Katalog, Pesanan, Akun. Ikon rumah, kisi, paket, pengguna. Label selalu terlihat. Aktif memakai Burgundy, ikon terisi dan bobot 700. Tab lain memakai ikon garis dan teks sekunder |
| `SearchField` | Tinggi minimum 48 dp, ikon pencarian, teks “Cari produk atau kode”, hapus saat terisi. Fokus memakai garis primer 2 dp. Tombol cari keyboard mengeksekusi kueri sekarang |
| `FilterSheet` | Kategori dari API dan urutan. Sediakan **Atur ulang** serta **Terapkan**. Ubah pilihan sementara sampai diterapkan. Tampilkan jumlah filter aktif pada tombol pemicu |
| `ProductTile` | Foto, nama, spesifikasi pembeda, harga per satuan atau penawaran, lalu status. Satu target ketuk ke detail. Tidak ada kontrol jumlah kecil di atas gambar |
| `QuantityField` | Tombol kurang dan tambah masing-masing 48 dp, angka dapat diketik, unit selalu terlihat. Pertahankan input tidak valid sampai dikoreksi. Tampilkan minimum serta jumlah tersedia tepat di bawahnya |
| `ChoiceRow` | Seluruh baris dapat dipilih. Radio atau centang, judul, biaya dan penjelasan. Pilihan aktif memakai latar primer lembut dan garis primer. Jangan hanya mengandalkan warna |
| `ShopField` | Label permanen di atas input minimum 52 dp. Penjelasan dan kesalahan di bawahnya. Pertahankan nilai pada kegagalan. Arahkan fokus ke kesalahan pertama setelah kirim |
| `PrimaryAction` | Lebar penuh, tinggi minimum 52 dp, radius 12 dp. Normal memakai primer, ditekan memakai primer gelap, memproses menampilkan indikator dan kata kerja, nonaktif memakai bidang netral dengan alasan terlihat |
| `SecondaryAction` | Tinggi minimum 48 dp, teks primer, garis luar atau tautan bergaris bawah. Hanya satu aksi sekunder dekat tombol utama. Konfirmasi hapus akun memakai ikon serta label eksplisit |
| `OrderSummary` | Label kiri dan nominal kanan sejajar. Subtotal, ongkir, keterangan pajak, garis pemisah dan total. Berubah menjadi susunan vertikal untuk nominal panjang |
| `StatusRow` | Ikon dan label ringkas. Tahap selesai memakai centang, saat ini memakai lingkaran berisi, tahap mendatang memakai garis luar. Teks menjelaskan status, waktu hanya bila tersedia |
| `ProofPicker` | Pilih foto, pratinjau lokal, ukuran, ganti, hapus, progres dan status. Pratinjau dibatasi ke konteks pembayaran. Tombol konfirmasi terpisah dari pemilihan berkas |
| `AuthScaffold` | Layout penuh 76/24 yang adaptif, foto full-bleed dan panel putih. Satu widget untuk Sign In dan Sign Up |
| `AuthHero` | Aset foto atau placeholder diagonal berarsir, tidak berpadding, hanya sudut bawah yang membulat |
| `AuthScaffold` | Google, OTP WhatsApp dan OTP email memiliki target sentuh setara. |
| `AuthModeLink` | Teks pendamping gelap dan tautan Burgundy menuju mode autentikasi kedua. Target aksesibel, mendukung fokus dan pembesaran teks |
| `ActionBar` | Ringkasan jumlah atau total di atas CTA. Gunakan sebagai pengganti navigasi tab pada layar transaksi. Ukur ulang saat papan ketik muncul, jangan menumpuk dua bilah tetap |

Gunakan satu keluarga ikon garis dengan ketebalan optis seragam sekitar 1,75–2 dp. Letakkan label aksesibel pada semua ikon aksi. Lencana keranjang menghitung jenis produk, tampilkan **99+** bila diperlukan dan bacakan angka lengkap.

## 6. Spesifikasi layar

### S01 · Beranda — F01, F08

Urutan pengguna baru adalah identitas dan keranjang, pencarian, satu kampanye bila ada, kategori, produk unggulan, lalu tautan **Butuh penawaran proyek?**. Pelanggan lama dengan pesanan aktif melihat satu ringkasan tepat di bawah pencarian. Pindahkan kampanye ke bawah produk atau hilangkan jika membutuhkan ruang.

**Contoh tampilan pelanggan lama** — judul “Bukti sedang diperiksa”, nomor tersamarkan seperlunya, waktu sinkron dan **Lihat pesanan**. Jika belum masuk, hilangkan seluruh data akun. Jangan membuka modal login saat peluncuran.

### S02 · Katalog — F01

Pertahankan pencarian saat gulir. Letakkan **Filter** dan urutan aktif dalam satu baris berikutnya. Gunakan kisi yang dapat dipindai. Bila filter menyisakan nol hasil, tampilkan kueri, **Hapus filter**, dan tautan kecil ke permintaan penawaran. Saat kembali dari detail, pulihkan posisi tepat pada produk sebelumnya.

### S03 · Detail produk — F02

Urutan vertikal adalah kembali dan keranjang, galeri dengan penghitung “1 dari 3”, nama, kode, harga dan satuan, ketersediaan, minimum, jumlah, spesifikasi teknis serta informasi penerimaan. Sediakan aksi eksplisit untuk foto berikutnya selain gestur usap. Aksi tetap bawah berubah sesuai keadaan.

| Kondisi | Ringkasan | Aksi utama |
|---|---|---|
| 60 m² siap dibeli | 60 m² · Rp6.300.000, sebelum ongkir | Tambah ke keranjang |
| Jumlah di bawah minimum | Minimum pembelian 10 m² | Gunakan 10 m², bila tersedia |
| Jumlah melebihi stok | Tersedia 80 m² dari 120 m² | Ubah jumlah, dengan alternatif Minta penawaran |
| Produk khusus atau tanpa harga | Harga sesuai spesifikasi proyek | Minta penawaran |
| Stok belum diverifikasi | Sambungkan internet untuk memeriksa stok | Periksa kembali |

Setelah penambahan, lencana diperbarui dan pesan singkat menawarkan **Lihat keranjang**. Pengguna tetap di detail hingga memilih berpindah layar.

### S04 · Keranjang dan beli lagi — F04

Setiap baris memuat foto 80 × 80 dp, nama, satuan, harga, kontrol jumlah, subtotal dan hapus. Tempatkan masalah langsung di baris yang perlu diperbaiki. Pada beli lagi, tampilkan satu ringkasan perubahan sebelum daftar, misalnya “2 produk tersedia. Harga 1 produk berubah.” Tunjukkan harga sebelumnya dan sekarang, lalu **Tambahkan yang dipilih**. Jangan menyalin alamat atau bukti bayar lama.

### S05 · Sign In dan Sign Up — F03

**Acuan utama visual** — [Dua layar autentikasi dengan panel foto bulat.webp](https://chatgpt.com/library?file_id=libfile_6a24e1e54ee4819187d5066660d0be7e&account_id=da56d5ef-a84b-4938-b234-988fd2bf0e27) (gambar pengguna, 21 Desember 2026). Simpan salinan gambar referensi dalam dokumentasi proyek saat memulai implementasi dan gunakan untuk perbandingan screenshot. Bingkai ponsel dan latar di luar bingkai pada gambar hanya presentasi mockup. Implementasi memenuhi viewport perangkat.

#### S05.1 · Tata letak dan salinan

| Posisi | Masuk | Daftar |
|---|---|---|
| Heading | Masuk ke akun | Daftar akun |
| Aksi utama | Lanjutkan dengan Google | Lanjutkan dengan Google |
| Aksi OTP | OTP WhatsApp, OTP email | OTP WhatsApp, OTP email |
| Tautan | Belum punya akun? Daftar | Sudah punya akun? Masuk |

Panel selebar maksimal 420 dp mengikuti ukuran teks dan safe area. Placeholder Stone berarsir dengan sudut bawah 32 dp menyusut pada layar pendek. Gunakan tombol outline dengan tinggi sentuh minimal 48 dp dan gulir vertikal saat konten perlu ruang tambahan.

#### S05.2 · OTP dan profil

OTP membuka input sesuai kanal, lalu tujuan tersamarkan, enam digit kode, batas kedaluwarsa, kontrol kirim ulang, dan pembatalan. Gunakan label dan status yang dapat dibaca TalkBack. Pemilih Google berada di Credential Manager Android. Akun menampilkan **Edit profil**, petunjuk melengkapi WhatsApp, serta konflik nomor pada field terkait.

#### S05.3 · Penerimaan visual

Uji lebar 320, 360, dan 412 dp, tablet, landscape serta skala font 150% dan 200%. Periksa urutan aksi, gulir, fokus, navigasi kembali, pembatalan, pemulihan dan dialog native di perangkat Android.


### S06 · Checkout — F05

Layar pertama **Penerimaan** memuat kontak dan dua pilihan metode. Alamat dan kode pos hanya muncul untuk pengiriman. Layar kedua **Tinjau pesanan** menampilkan penerimaan, produk, cara bayar dan biaya. Beri tautan **Ubah** per bagian. Saat ongkir diperbarui, pertahankan tata letak dan nonaktifkan **Buat pesanan** sampai total sah.

Contoh rincian untuk data uji PRD pada kondisi pajak sudah termasuk.

| Rincian | Nilai |
|---|---:|
| Paving Bata 6 cm · 60 m² × Rp105.000 | Rp6.300.000 |
| Ongkir | Rp120.000 |
| Pajak | Sudah termasuk |
| **Total pesanan** | **Rp6.420.000** |

Jika harga berubah, letakkan perbandingan tepat di atas ringkasan dan minta **Setujui perubahan** sebelum aksi pemesanan tersedia kembali. Bila hasil kirim belum pasti, ganti aksi dengan **Periksa status** dan tampilkan penjelasan persisten.

### S07 · Pesanan dibuat dan pembayaran — F06

Mulai dengan **Pesanan dibuat**, nomor yang bisa disalin dan jumlah yang harus dibayar. Tampilkan instruksi transfer resmi, salin nominal, salin rekening, lalu **Pilih bukti pembayaran**. Sesudah foto terpilih, ubah menjadi **Kirim bukti**. Setelah konfirmasi, tampilkan **Bukti sedang diperiksa** dan tautan ke detail. Gunakan tanda centang hijau untuk langkah yang benar-benar selesai saja.

### S08 · Penawaran proyek — F07

Pertahankan nama produk dan satuan di atas formulir. Isi data akun, jumlah, lokasi proyek, dan catatan teknis. Ringkas kebutuhan sebelum **Kirim permintaan**. Pada hasil, prioritaskan nomor penawaran, salin, serta **Hubungi Sales**. Hindari harga cadangan dan bahasa yang menyiratkan persetujuan Sales. Beri penanda **Di perangkat ini** untuk referensi lokal.

### S09 · Pesanan dan pelacakan — F08

Dua tab **Aktif** dan **Riwayat**, pencarian nomor, lalu baris berisi foto, nomor, ringkasan produk, total dan status. Detail menampilkan status utama, waktu pembaruan dan aksi kontekstual, lalu status pembayaran terpisah dari urutan pemenuhan. Untuk barang stok, lewati produksi. Pengambilan memakai **Siap diambil** bila dikonfirmasi. Status batal menghentikan alur dan menghilangkan aksi bayar. Nomor pelacakan hanya tampil jika tersedia.

### S10 · Akun dan bantuan — F03, F08

Nama dan kontak tersamarkan, referensi penawaran lokal, persetujuan pemasaran dan personalisasi terpisah, bantuan, keluar, lalu penghapusan akun di bagian tersendiri. Jelaskan konsekuensi dan minta verifikasi ulang sebelum penghapusan. Gunakan tombol jelas **Batalkan** dan **Hapus akun**. Jangan menampilkan skor prospek atau menu karyawan.

## 7. Keadaan layar dan pemulihan

| Keadaan | Tampilan dan contoh teks | Perilaku |
|---|---|---|
| Memuat | Kerangka diam mengikuti rasio foto dan baris teks | Hindari lompatan tata letak. Umumkan pemuatan sekali |
| Keranjang kosong | “Keranjang masih kosong.” | **Lihat katalog** |
| Pesanan kosong | “Belum ada pesanan aktif.” | **Lihat riwayat** bila tersedia, atau **Lihat katalog** |
| Gagal memuat | “Katalog belum bisa dimuat.” | **Coba lagi** tanpa mereset filter |
| Luring | “Koneksi terputus. Draf tersimpan di perangkat ini.” | Tampilkan hanya jika draf tersimpan. Izinkan edit lokal, hentikan transaksi |
| Sesi habis | “Masuk lagi untuk melanjutkan.” | Sembunyikan data pribadi, pulihkan tujuan setelah akun yang sama masuk |
| Provider dibatalkan | Tidak perlu pesan kesalahan permanen | Pertahankan foto dan posisi halaman, aktifkan kembali dua tombol |
| Autentikasi gagal | “Belum bisa masuk. Coba lagi.” | Nyatakan alasan yang aman, retry dengan provider; pertahankan tujuan |
| Akun existing perlu ditautkan | “Hubungkan akun yang sudah ada.” | Tampilkan langkah verifikasi terpisah. Jangan menampilkan data privat akun sebelum otorisasi |
| Stok berubah | “Tersedia 80 m². Anda memilih 120 m².” | **Ubah jumlah** atau **Minta penawaran** |
| Ongkir belum tersedia | “Ongkir belum dapat dihitung untuk alamat ini.” | **Periksa alamat** atau **Ambil di pabrik** |
| Hasil kirim belum diketahui | “Kami sedang memeriksa apakah pesanan sudah tercatat.” | **Periksa status**. Jangan tampilkan tombol pemesanan baru |
| Unggah gagal | “Bukti belum terkirim. Foto masih bisa digunakan.” | Pertahankan pratinjau jika masih tersedia dan tawarkan **Coba lagi** |
| Izin ditolak | “Pilih foto yang ingin dilampirkan.” | Buka pemilih sistem atau kembali tanpa kehilangan pesanan |
| Data panjang | Nama proyek panjang, Rp12.345.678.900, jumlah 10.000 m² | Pindahkan angka ke baris berikutnya dan pertahankan unit. Hindari gulir horizontal |

Gunakan pesan sementara untuk tindakan yang mudah dibalik seperti menghapus produk dari keranjang. Masalah harga, stok dan pembayaran harus tetap terlihat sampai terselesaikan. Pesan pelanggan tidak menampilkan respons mentah server.

## 8. Gerak dan aksesibilitas

| Interaksi | Durasi usulan | Perilaku |
|---|---|---|
| Tekan tombol atau pilih chip | 100–140 ms | Perubahan warna halus, tanpa menggeser area sentuh |
| Sign In ↔ Sign Up | 180–220 ms | Crossfade heading serta label, foto dan geometri tetap, hormati Reduce Motion |
| Berpindah tab | 160 ms | Pergantian konten singkat. Posisi gulir masing-masing dipertahankan |
| Membuka produk | 220–260 ms | Transisi foto yang sama bila rasio dan aset sesuai, atau gunakan transisi platform |
| Membuka lembar filter | 240 ms | Naik dari bawah dengan perlambatan di akhir, kembalikan fokus saat ditutup |
| Produk ditambahkan | 160–180 ms | Perbarui jumlah dan umumkan hasil. Hindari gambar terbang dan konfeti |
| Perubahan status | 180 ms | Ubah teks dan ikon di tempat, jangan menggulir layar tanpa permintaan |

- Hormati pengaturan kurangi gerakan. Nonaktifkan transisi posisi, pembesaran foto otomatis dan animasi kerangka. Respons sentuh dan pemberitahuan status tetap tersedia.
- Target sentuh utama minimal 48 × 48 dp Android. Di iOS pertahankan 48 pt jika ruang mencukupi dan minimal 44 × 44 pt. Area sentuh tidak saling menimpa.
- Urutkan fokus sesuai urutan baca. Untuk satu kartu bacakan “Paving Bata 6 sentimeter, seratus lima ribu rupiah per meter persegi, siap stok, lihat detail”. Jangan membacakan harga dua kali.
- Beri nama pada kontrol jumlah, tombol salin dan tiap aksi ikon. Umumkan total baru setelah perubahan selesai. Sertakan tombol eksplisit untuk semua aksi yang memakai gestur.
- Uji TalkBack, VoiceOver saat fase iOS, navigasi keyboard, perbesaran 200%, tema sistem, koneksi lambat dan tampilan saat papan ketik aktif.

## 9. Serah terima implementasi dan QA

Definisikan satu `ThemeExtension` untuk warna semantik toko, satu skala teks dan satu kumpulan ukuran. Gunakan token pada komponen bersama. Jangan menggunakan warna heksadesimal langsung pada layar fitur. Hindari pewarnaan otomatis sistem yang mengganti Burgundy. Simpan aturan harga, stok dan status di lapisan domain sesuai PRD.

| Kelompok pemeriksaan | Syarat |
|---|---|
| Android pilot | Kembali sistem menutup keyboard, lalu lembar atau halaman sesuai konteks. Bilah aksi aman dari area gestur dan tidak menutup isian |
| iOS setelah stabil | Pertahankan identitas visual, informasi, urutan tugas dan kontrak API. Sesuaikan gestur kembali dari tepi, inset, pemilih foto, ukuran teks dinamis dan dialog izin |
| Uji visual | Buat golden test pada 320, 360, 412 dan 768 dp untuk terang dan gelap. Uji skala 100%, 150%, 200% pada alur kritis. Sertakan lebar ≥840 dp untuk tata letak dua kolom |
| Uji data | Siapkan SKU siap stok, promo, RFQ, stok kurang, foto kosong, harga panjang, perubahan ongkir, bukti tertunda, pesanan batal dan campuran |
| Uji interaksi | Jalankan AT01–AT16 dari PRD. Pastikan tombol tidak mengirim dua kali, jumlah tidak berubah sendiri, dan informasi rahasia hilang setelah keluar |

**Layar patokan untuk persetujuan desain** — Sign In dan Sign Up sesuai gambar pengguna, Beranda pelanggan lama, katalog dua kolom, detail siap stok dan detail RFQ, keranjang dengan stok berubah, tinjauan checkout, bukti sedang diperiksa, dan pelacakan pengiriman. Bandingkan tangkapan layar Android yang telah disetujui dengan implementasi iOS menggunakan data uji yang sama.

## 10. Referensi

- [Tema website FHTBS-ERP](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/index.css#L56) dan [header toko](https://github.com/eghyal/FHTBS-ERP/blob/bc4e5d5893eb933e8e3500e0cd4828bf59b417c1/src/features/public/components/shop/ShopHeader.tsx).
- [Token warna Paving Joss Mobile](https://github.com/eghyal/Mobile-Apps/blob/007eb94de89fb086e9c88b50c943269060122a90/lib/core/theme/craft_tokens.dart) dan [tema Flutter](https://github.com/eghyal/Mobile-Apps/blob/007eb94de89fb086e9c88b50c943269060122a90/lib/core/theme/craft_theme.dart).
- [Nike dalam koleksi VoltAgent](https://github.com/VoltAgent/awesome-design-md/blob/main/design-md/nike/DESIGN.md) dan [E-Commerce Minimal dari albemala](https://github.com/albemala/design-md-library/blob/main/design-md/e-commerce-minimal/DESIGN.md). Keduanya menjadi acuan komposisi. Semua contoh nominal dan isi layar di sini merupakan data ilustratif.

- [Gambar referensi Sign In/Sign Up dari pengguna](https://chatgpt.com/library?file_id=libfile_6a24e1e54ee4819187d5066660d0be7e&account_id=da56d5ef-a84b-4938-b234-988fd2bf0e27) — acuan utama S05. Referensi Nike dan E-Commerce Minimal tetap acuan layar belanja.
- [Google Identity Branding Guidelines](https://developers.google.com/identity/branding-guidelines) untuk label, branding, dan keterbacaan.

**Pembaruan 21 Desember 2026.** Keputusan autentikasi mengikuti Google dan OTP WhatsApp/email. Layar OTP dan edit profil memakai komponen formulir bersama.
