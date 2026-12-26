# Kontrak Shopfront Mobile dan ERP

Origin pilot adalah `https://pavingjoss.onrender.com`. Konfigurasi staging memakai `ERP_ORIGIN` dan partisi SQLite serta secure storage per origin.

| Alur | Kontrak yang dipakai |
|---|---|
| Katalog | `GET /api/shop/products` dengan `q`, `category`, `sort`, dan `featured`, serta `GET /api/shop/products/:id`. ERP memberikan ID, satuan, MOQ, ketersediaan, stok, harga dan promo. |
| OTP | `POST /api/shop/auth/{register,login}/request-otp` lalu `verify-otp`. Daftar mengirim nama, WhatsApp, email, perusahaan, persetujuan, dan kanal. Masuk mengirim `identifier` dan kanal. Gunakan `data.challenge_id`, `masked_target`, `expires_in_seconds`, serta `resend_cooldown_seconds`. Verifikasi memakai `challenge_id` dan `otp_code`. |
| Google Android | Google Credential Manager mengambil ID token untuk client ID publik. Klien mengirim `provider: GOOGLE`, `id_token`, dan `nonce` mentah ke `POST /api/shop/auth/oauth/exchange`. Credential Manager menerima hash SHA-256 dari nonce. ERP meminta Supabase memverifikasi token menggunakan klien terisolasi. Pelanggan lama berdasarkan email Google yang terverifikasi mempertahankan ID kanonis. |
| Google web | GIS dapat dikonfigurasi pada kedua host toko. Popup Supabase tetap memakai payload `access_token` dan callback `/shop/auth-callback`. Provider selain Google menerima `400 UNSUPPORTED_OAUTH_PROVIDER`. |
| Sesi | Simpan cookie HttpOnly `shop_customer_token` per origin. Ambil profil melalui `GET /api/shop/customer-session` dari `data`. Gunakan expiry dari respons atau cookie. `POST /api/shop/auth/logout` mencabut sesi. Pertahankan draf akun untuk login berikutnya. |
| Profil | `PATCH /api/shop/customer-profile` menerima `customer_name`, `phone`, dan `company`. `409 PHONE_ALREADY_IN_USE` muncul di field WhatsApp. Data akun historis dapat dipulihkan melalui ERP dan tidak menampilkan badge Apple. |
| Privasi | `POST /api/auth/consent` menerima `marketing` atau `profiling`. Penghapusan di aplikasi menunggu rute OTP autentikasi ulang dan konfirmasi revokasi. |
| Pesanan | `GET /api/shop/customer-orders?scope=owned` memakai sesi pelanggan dan membatasi daftar ke asosiasi milik pelanggan. Detail aplikasi dibaca dari hasil yang sama. Fitur memerlukan flag `orders_owner_scoped`. |
| Kapabilitas | `GET /api/shop/mobile-config` memberikan flag kemampuan. Saat produksi mengembalikan `404`, OTP, profil, dan persetujuan tetap tersedia. Google ID token hanya muncul sebagai kemampuan aktif jika backend mengiklankannya. |

## Transaksi yang menunggu verifikasi

- Checkout web menerima `customer_name`, `customer_phone`, dan `items`. ERP menghitung ulang harga, stok, MOQ, serta total. Jalur checkout aplikasi memerlukan rute preview, rekonsiliasi per pemilik dan tanda terima persisten. Keranjang menyediakan tautan ke toko web.
- Unggah bukti privat dan mutasi pembayaran menunggu kontrak yang memeriksa pemilik, referensi bukti dan status Finance. `GET /api/shop/orders/:orderNumber` pada handler web lama tidak menjadi sumber detail pribadi aplikasi.
- RFQ aplikasi menunggu idempotensi persisten dan referensi ERP sesuai akun. Pengiriman ulang operasi yang sudah tercatat harus memakai kunci lama setelah ERP mengonfirmasi keamanan replay.
