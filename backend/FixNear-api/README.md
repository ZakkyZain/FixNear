# FixNear API (Laravel)

Backend aplikasi FixNear: pelanggan memesan teknisi, teknisi menerima dan mengerjakan pesanan.
Laravel 13 + Sanctum (token), MySQL (Laragon). Gambar disimpan di server (`storage/app/public`).

## Menjalankan (Laragon)

1. Buat database kosong bernama `fixnear` (HeidiSQL, collation `utf8mb4_unicode_ci`).
2. Salin `.env.example` menjadi `.env` bila belum ada, lalu pastikan isinya:
   ```
   DB_CONNECTION=mysql
   DB_DATABASE=fixnear
   DB_USERNAME=root
   DB_PASSWORD=
   APP_TIMEZONE=Asia/Jakarta
   ```
   Kalau `.env` baru: `php artisan key:generate`.
3. Di terminal proyek:
   ```
   php artisan migrate --seed                      # tabel + kategori + 3 layanan
   php artisan db:seed --class=DemoSeeder          # opsional: 1 pelanggan + 3 teknisi demo (password123)
   php artisan serve --host=0.0.0.0 --port=8000
   ```
4. Cek `http://localhost:8000/api` harus menampilkan `{"status":"ok"}`.

Akun demo: `rina@demo.test` (pelanggan), `budi@demo.test` (Servis AC), `andi@demo.test` (Listrik),
`rudi@demo.test` (Saluran Air); semuanya berpassword `password123`.

Aplikasi Flutter memakai alamat `http://<host>:8000/api`. Isi dari layar login (ketuk logo 5 kali).
Untuk HP asli, pakai IP laptop dan izinkan port 8000 di Windows Firewall.

Tes otomatis: `php artisan test` (SQLite in-memory, tidak menyentuh database `fixnear`).

## Struktur

| Folder | Isi |
|---|---|
| `routes/api.php` | Semua rute (otomatis berawalan `/api`) |
| `app/Http/Controllers/Api` | Controller tipis: Auth, Profile, Category, Service, Technician, Order, Job, Media |
| `app/Http/Requests` | Validasi dan pesan galat (Bahasa Indonesia) |
| `app/Http/Resources` | Bentuk JSON yang dibaca Flutter |
| `app/Http/Middleware` | `EnsureRole` (`role:customer` / `role:technician`), `ForceJsonResponse` |
| `app/Services` | `OrderService` (harga, pencocokan teknisi, batal, jadwal ulang), `JobService` (terima, tolak, status, pendapatan), `TechnicianFinder` |
| `app/Models`, `app/Enums` | Eloquent dan `OrderStatus` |
| `app/Support` | `Geo` (jarak), `Media` (gambar), `ScheduleLabel` |
| `config/fixnear.php` | Ongkos kirim, biaya aplikasi, voucher, metode bayar, radius teknisi |
| `database/migrations`, `database/seeders` | Skema, data awal (`CategorySeeder`, `ServiceSeeder`), akun demo (`DemoSeeder`) |
| `tests/Feature` | Tes alur auth, katalog, dan pesanan |

## Endpoint

Header `Authorization: Bearer <token>` untuk rute bertanda 🔒. Galat selalu `{"message": "..."}`;
validasi (422) menambah `"errors": {"kolom": "pesan"}`.

| Metode | Path | Keterangan |
|---|---|---|
| GET | `/` | Cek server |
| POST | `/register/customer`, `/register/technician` | Daftar. Teknisi wajib mengirim profil usaha dan `latitude`/`longitude` |
| POST | `/login` | `{email, password}` → `{user, token}` (token berlaku 30 hari) |
| POST | `/login/google` | Login Google (`access_token`), perlu `GOOGLE_CLIENT_IDS` di `.env` |
| POST | `/logout` 🔒 | Cabut token yang sedang dipakai |
| GET, PUT | `/me` 🔒 | Profil. PUT: `name`, `whatsapp`, dan untuk teknisi data usaha |
| POST | `/me/photo` 🔒 | Foto profil (multipart `photo`, JPG/PNG/WebP, maks. 2 MB) |
| DELETE | `/me/photo` 🔒 | Hapus foto profil |
| PUT | `/me/online` 🔒 teknisi | `{online: true\|false}` |
| GET | `/categories` | Kategori per kelompok |
| GET | `/services?q=&category=&sort=popular&limit=&detail=1` | Daftar layanan (`detail=1` menambah `includes` dan `packages`) |
| GET | `/services/{slug}` | Detail layanan + ulasan |
| GET | `/technicians/nearby?lat=&lng=&service=<slug>` 🔒 | Teknisi terdekat (urut jarak). Opsi `category=`, `radius_km=` |
| GET | `/technicians/{id}?lat=&lng=` 🔒 | Profil teknisi + ulasan |
| POST | `/orders` 🔒 pelanggan | Buat pesanan (body di bawah) |
| GET | `/orders?scope=active\|history` 🔒 pelanggan | Daftar pesanan |
| GET | `/orders/{kode}` 🔒 | Detail (pelanggan pemilik atau teknisi yang ditugaskan) |
| POST | `/orders/{kode}/photos` 🔒 pelanggan | Foto masalah (`photos[]`, maks. 5 per pesanan) |
| POST | `/orders/{kode}/cancel` 🔒 pelanggan | `{reason?}`. Hanya saat `searching`, `scheduled`, `on_the_way` |
| POST | `/orders/{kode}/reschedule` 🔒 pelanggan | `{scheduled_at: "2026-12-05 15:00"}`. Hanya saat `searching`, `scheduled` |
| GET | `/jobs?scope=incoming\|active\|history` 🔒 teknisi | Job masuk / berjalan / riwayat |
| GET | `/jobs/{kode}` 🔒 teknisi | Detail job |
| POST | `/jobs/{kode}/accept` 🔒 teknisi | Terima job |
| POST | `/jobs/{kode}/decline` 🔒 teknisi | Tolak; dioper ke teknisi terdekat berikutnya atau antrean umum |
| POST | `/jobs/{kode}/status` 🔒 teknisi | `{status: on_the_way\|working\|done}`, harus berurutan |
| GET | `/jobs/earnings` 🔒 teknisi | Saldo, jumlah selesai, total hari ini/minggu/bulan, 20 job terakhir |
| GET | `/media/{avatars\|orders\|services}/{file}` | Gambar (publik, tanpa `storage:link`) |

### Body `POST /orders`
```json
{
  "service": "cuci-ac-split", "package": "Menyeluruh", "units": 2, "technician_id": 2,
  "address": "Jl. Diponegoro No. 45", "landmark": "Pagar hijau",
  "latitude": -7.2756, "longitude": 112.7416,
  "asap": false, "scheduled_at": "2026-12-05 15:00",
  "notes": "AC kurang dingin", "payment": "E-wallet", "voucher": "FIXHEMAT"
}
```
Wajib: `service`, `address`, `latitude`, `longitude`, `payment`. `technician_id` kosong = server memilih
teknisi terdekat yang online dan sedang tidak bertugas (maks. 20 km). Harga dihitung server (harga layanan +
tambahan paket, dikali unit, + ongkos kirim 10.000 + biaya aplikasi 5.000, dikurangi voucher); nilai harga dari
klien diabaikan. Pengaturan ada di `config/fixnear.php`.

Status pesanan: `searching` → `scheduled` → `on_the_way` → `working` → `done`, atau `cancelled`.
Pesanan tanpa teknisi masuk antrean umum: teknisi sekategori dalam 20 km bisa melihatnya, yang pertama menerima
yang mendapat. Upah teknisi = harga layanan × unit.

## Gambar

Disimpan di `storage/app/public/{avatars,orders,services}` dan dilayani lewat `/api/media/...`, jadi
`php artisan storage:link` tidak diperlukan. Gambar layanan: taruh file di `storage/app/public/services`
lalu isi kolom `services.image` dengan nama filenya. Folder boleh dibackup sebagai satu kesatuan.

## Catatan produksi

`APP_DEBUG=false`, ganti `APP_URL`, gunakan HTTPS, dan jalankan `php artisan config:cache`.
Review dan klaim garansi (tabel `reviews` sudah ada), chat, notifikasi, serta lokasi real-time belum dibuat.
