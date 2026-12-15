# FixNear

Marketplace jasa perbaikan lokal: pelanggan memesan teknisi yang datang ke rumah, teknisi menerima dan mengerjakan pesanan. Proyek kuliah, terdiri dari aplikasi Android (Flutter) dan backend REST API (Laravel).

## Fitur

**Pelanggan**
- Cari layanan dan teknisi terdekat, lihat profil teknisi (rating, ulasan, nama usaha), simpan favorit
- Pesan layanan: pilih paket, alamat di peta, foto masalah, jadwal (sekarang atau terjadwal), voucher, metode pembayaran
- Pencarian teknisi otomatis atau pilih teknisi sendiri
- Pelacakan teknisi langsung di peta (rute dan estimasi tiba)
- Chat dengan teknisi (pesan otomatis berisi ringkasan pesanan saat teknisi menerima, hapus percakapan, pemisah tanggal)
- Notifikasi di aplikasi dan di bilah notifikasi Android, ketuk untuk membuka halaman terkait
- Reschedule, pembatalan, ulasan, dan klaim garansi (disetujui lalu diselesaikan teknisi)

**Teknisi**
- Status online/offline, pesanan masuk, terima atau tolak, ubah status pekerjaan
- Jam kerja, layanan yang ditawarkan, riwayat dan ulasan
- Pendapatan, dompet, dan penarikan saldo (simulasi)
- Proses klaim garansi dari pelanggan

## Struktur repo

```
FixNear/
├── frontend/              Aplikasi Flutter (Android)
│   ├── lib/               Kode aplikasi (core, features, shared)
│   ├── assets/images/     Gambar, termasuk foto profil bawaan
│   └── pubspec.yaml
└── backend/
    └── FixNear-api/       Backend Laravel 13 + Sanctum + MySQL
```

## Teknologi

| Bagian | Teknologi |
| --- | --- |
| Aplikasi | Flutter (Dart `>=3.4`), `flutter_map` + OpenStreetMap, `geolocator`, `image_picker`, `flutter_local_notifications`, `shared_preferences` |
| Backend | PHP `^8.3`, Laravel `^13`, Laravel Sanctum (token), MySQL |
| Peta dan rute | OpenStreetMap tiles, Nominatim (geocoding), OSRM (rute). Tidak butuh API key |

## Menjalankan

### 1. Backend

Detail lengkap ada di [`backend/FixNear-api/README.md`](backend/FixNear-api/README.md). Ringkasnya:

```bash
cd backend/FixNear-api
cp .env.example .env            # atur DB_DATABASE=fixnear, APP_TIMEZONE=Asia/Jakarta
composer install
php artisan key:generate
php artisan migrate --seed
php artisan db:seed --class=DemoSeeder      # opsional: akun demo
php artisan storage:link
php artisan serve --host=0.0.0.0 --port=8000
```

Buka `http://localhost:8000/api`, harus menampilkan `{"status":"ok"}`.

Akun demo (password `password123`):

| Peran | Email |
| --- | --- |
| Pelanggan | `rina@demo.test` |
| Teknisi Servis AC | `budi@demo.test` |
| Teknisi Listrik | `andi@demo.test` |
| Teknisi Saluran Air | `rudi@demo.test` |

Tes backend: `php artisan test`

### 2. Aplikasi Flutter

```bash
cd frontend
flutter pub get
flutter run
```

Alamat backend tidak ditanam di APK. Ada dua cara mengaturnya:

- Saat menjalankan: `flutter run --dart-define=API_URL=http://10.0.2.2:8000/api`
- Dari aplikasi: di layar login, ketuk logo 5 kali lalu isi alamat server

| Perangkat | Alamat backend |
| --- | --- |
| Emulator Android | `http://10.0.2.2:8000/api` |
| HP asli | `http://<IP-laptop>:8000/api` (satu jaringan Wi-Fi, port 8000 diizinkan di firewall) |

## Catatan dan batasan

- Notifikasi bekerja lewat polling selama aplikasi hidup, bukan push (belum memakai FCM). Aplikasi yang dimatikan paksa tidak menerima notifikasi baru.
- Pembayaran dan penarikan saldo masih simulasi, belum terhubung ke payment gateway.
- Target utama Android. Platform lain belum diuji.

## Tim

<!-- Isi nama anggota tim di sini -->
