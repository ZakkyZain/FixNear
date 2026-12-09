<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Service;
use Illuminate\Database\Seeder;

class ServiceSeeder extends Seeder
{
    public function run(): void
    {
        $services = [
            [
                'slug' => 'cuci-ac-split', 'category' => 'Servis AC', 'name' => 'Cuci AC Split', 'tab' => 'Perawatan',
                'price' => 65000, 'minutes' => 50, 'rating' => 4.9, 'orders_count' => 420, 'warranty_days' => 14,
                'description' => 'Pembersihan filter, evaporator, dan outdoor unit agar AC kembali dingin optimal.',
                'includes' => ['Pembersihan unit indoor & outdoor', 'Cek tekanan freon dasar', 'Uji aliran udara'],
            ],
            [
                'slug' => 'cek-perbaikan-listrik-rumah', 'category' => 'Listrik', 'name' => 'Cek & Perbaikan Listrik Rumah', 'tab' => 'Perbaikan',
                'price' => 75000, 'minutes' => 60, 'rating' => 4.8, 'orders_count' => 310, 'warranty_days' => 30,
                'description' => 'Penanganan stopkontak bermasalah, MCB turun, atau titik lampu mati.',
                'includes' => ['Diagnosa jalur listrik', 'Perbaikan titik sambungan', 'Uji keamanan beban'],
            ],
            [
                'slug' => 'perbaikan-pipa-kran-bocor', 'category' => 'Saluran Air', 'name' => 'Perbaikan Pipa & Kran Bocor', 'tab' => 'Perbaikan',
                'price' => 60000, 'minutes' => 55, 'rating' => 4.9, 'orders_count' => 275, 'warranty_days' => 14,
                'description' => 'Perbaikan kebocoran kran, sambungan pipa, dan saluran air tersumbat ringan.',
                'includes' => ['Cek titik kebocoran', 'Perbaikan seal/sambungan', 'Tes aliran air'],
            ],
            [
                'slug' => 'isi-freon-ac', 'category' => 'Servis AC', 'name' => 'Isi Freon & Cek Kebocoran AC', 'tab' => 'Perbaikan',
                'price' => 185000, 'minutes' => 70, 'rating' => 4.8, 'orders_count' => 190, 'warranty_days' => 30,
                'description' => 'Pengisian freon dan pencarian titik kebocoran saat AC tidak dingin.',
                'includes' => ['Cek tekanan freon', 'Deteksi kebocoran pipa', 'Pengisian freon sesuai kebutuhan'],
            ],
            [
                'slug' => 'bongkar-pasang-ac', 'category' => 'Servis AC', 'name' => 'Bongkar Pasang AC', 'tab' => 'Pemasangan',
                'price' => 250000, 'minutes' => 120, 'rating' => 4.7, 'orders_count' => 120, 'warranty_days' => 30,
                'description' => 'Pemasangan AC baru atau pindah unit, termasuk braket dan pipa dasar.',
                'includes' => ['Pemasangan unit indoor & outdoor', 'Vakum pipa', 'Uji pendinginan'],
            ],
            [
                'slug' => 'servis-tv', 'category' => 'Elektronik', 'name' => 'Servis TV (Mati, Layar, Suara)', 'tab' => 'Perbaikan',
                'price' => 90000, 'minutes' => 60, 'rating' => 4.8, 'orders_count' => 160, 'warranty_days' => 30,
                'description' => 'Diagnosa dan perbaikan TV yang mati total, layar bergaris, atau tanpa suara.',
                'includes' => ['Diagnosa kerusakan', 'Penggantian komponen ringan', 'Uji tayang'],
            ],
            [
                'slug' => 'servis-kulkas', 'category' => 'Elektronik', 'name' => 'Servis Kulkas Tidak Dingin', 'tab' => 'Perbaikan',
                'price' => 120000, 'minutes' => 75, 'rating' => 4.7, 'orders_count' => 140, 'warranty_days' => 30,
                'description' => 'Penanganan kulkas yang tidak dingin, bunga es berlebih, atau kompresor bermasalah.',
                'includes' => ['Cek kompresor & thermostat', 'Cek tekanan freon', 'Uji suhu ruang pendingin'],
            ],
            [
                'slug' => 'servis-mesin-cuci', 'category' => 'Elektronik', 'name' => 'Servis Mesin Cuci', 'tab' => 'Perbaikan',
                'price' => 100000, 'minutes' => 60, 'rating' => 4.8, 'orders_count' => 130, 'warranty_days' => 30,
                'description' => 'Perbaikan mesin cuci yang tidak berputar, tidak mengeringkan, atau bocor.',
                'includes' => ['Diagnosa motor & dinamo', 'Cek pompa & selang', 'Uji satu siklus cuci'],
            ],
            [
                'slug' => 'pasang-lampu-stopkontak', 'category' => 'Listrik', 'name' => 'Pasang Lampu & Stopkontak', 'tab' => 'Pemasangan',
                'price' => 55000, 'minutes' => 40, 'rating' => 4.8, 'orders_count' => 200, 'warranty_days' => 14,
                'description' => 'Pemasangan titik lampu, saklar, atau stopkontak baru yang rapi dan aman.',
                'includes' => ['Pemasangan titik', 'Penyambungan kabel aman', 'Uji fungsi'],
            ],
            [
                'slug' => 'instalasi-mcb-panel', 'category' => 'Listrik', 'name' => 'Ganti MCB & Rapikan Panel', 'tab' => 'Perbaikan',
                'price' => 130000, 'minutes' => 60, 'rating' => 4.7, 'orders_count' => 90, 'warranty_days' => 30,
                'description' => 'Penggantian MCB yang sering turun dan perapian panel listrik rumah.',
                'includes' => ['Cek beban listrik', 'Ganti MCB', 'Perapian kabel panel'],
            ],
            [
                'slug' => 'sedot-saluran-mampet', 'category' => 'Saluran Air', 'name' => 'Atasi Saluran Mampet', 'tab' => 'Perbaikan',
                'price' => 90000, 'minutes' => 60, 'rating' => 4.8, 'orders_count' => 180, 'warranty_days' => 14,
                'description' => 'Membuka saluran wastafel, kamar mandi, atau dapur yang tersumbat.',
                'includes' => ['Cek titik penyumbatan', 'Pembersihan saluran', 'Tes aliran air'],
            ],
            [
                'slug' => 'pasang-keran-shower', 'category' => 'Saluran Air', 'name' => 'Pasang Kran & Shower', 'tab' => 'Pemasangan',
                'price' => 70000, 'minutes' => 45, 'rating' => 4.8, 'orders_count' => 110, 'warranty_days' => 14,
                'description' => 'Pemasangan atau penggantian kran dan shower dengan seal rapat.',
                'includes' => ['Pemasangan unit', 'Pemasangan seal anti bocor', 'Tes tekanan air'],
            ],
            [
                'slug' => 'perbaikan-atap-bocor', 'category' => 'Atap & Bangunan', 'name' => 'Perbaikan Atap Bocor', 'tab' => 'Perbaikan',
                'price' => 200000, 'minutes' => 120, 'rating' => 4.7, 'orders_count' => 95, 'warranty_days' => 30,
                'description' => 'Mencari dan menambal titik bocor atap, termasuk talang dan genteng bergeser.',
                'includes' => ['Cek titik kebocoran', 'Tambal / ganti genteng', 'Uji siram air'],
            ],
            [
                'slug' => 'perbaikan-plafon', 'category' => 'Atap & Bangunan', 'name' => 'Perbaikan Plafon Rusak', 'tab' => 'Perbaikan',
                'price' => 180000, 'minutes' => 120, 'rating' => 4.6, 'orders_count' => 70, 'warranty_days' => 30,
                'description' => 'Perbaikan plafon jebol, melengkung, atau bernoda rembesan.',
                'includes' => ['Bongkar bagian rusak', 'Pasang rangka & papan baru', 'Penghalusan sambungan'],
            ],
            [
                'slug' => 'cat-ulang-ruangan', 'category' => 'Cat & Tembok', 'name' => 'Cat Ulang Ruangan', 'tab' => 'Pengecatan',
                'price' => 350000, 'minutes' => 240, 'rating' => 4.8, 'orders_count' => 85, 'warranty_days' => 30,
                'description' => 'Pengecatan ulang satu ruangan lengkap dengan persiapan permukaan.',
                'includes' => ['Pelapisan dasar', 'Pengecatan 2 lapis', 'Pembersihan area kerja'],
            ],
            [
                'slug' => 'perbaikan-tembok-retak', 'category' => 'Cat & Tembok', 'name' => 'Perbaikan Tembok Retak & Lembap', 'tab' => 'Perbaikan',
                'price' => 150000, 'minutes' => 120, 'rating' => 4.7, 'orders_count' => 80, 'warranty_days' => 30,
                'description' => 'Menambal retakan dan menangani dinding lembap sebelum dicat.',
                'includes' => ['Pembersihan retakan', 'Plester & dempul', 'Pelapis anti lembap'],
            ],
            [
                'slug' => 'servis-furnitur', 'category' => 'Furnitur', 'name' => 'Perbaikan Furnitur (Lemari, Meja, Kursi)', 'tab' => 'Perbaikan',
                'price' => 80000, 'minutes' => 60, 'rating' => 4.7, 'orders_count' => 100, 'warranty_days' => 14,
                'description' => 'Perbaikan engsel, rangka goyang, laci macet, dan kerusakan furnitur kayu.',
                'includes' => ['Cek rangka & sambungan', 'Perbaikan / ganti engsel', 'Perapian finishing'],
            ],
            [
                'slug' => 'rakit-furnitur', 'category' => 'Furnitur', 'name' => 'Rakit & Pasang Furnitur', 'tab' => 'Pemasangan',
                'price' => 90000, 'minutes' => 90, 'rating' => 4.8, 'orders_count' => 115, 'warranty_days' => 14,
                'description' => 'Perakitan furnitur knock-down dan pemasangan ke dinding.',
                'includes' => ['Perakitan sesuai panduan', 'Pemasangan ke dinding bila perlu', 'Cek kekokohan'],
            ],
        ];

        foreach ($services as $row) {
            $categoryId = Category::where('name', $row['category'])->value('id');
            unset($row['category']);

            // orders_count dan rating tidak ditimpa bila layanan sudah ada (data berjalan).
            $service = Service::firstOrCreate(['slug' => $row['slug']], $row + ['category_id' => $categoryId]);

            $service->packages()->firstOrCreate(['label' => 'Standar'], ['note' => 'Pengecekan dan pengerjaan dasar', 'add_on' => 0, 'sort_order' => 1]);
            $service->packages()->firstOrCreate(['label' => 'Menyeluruh'], ['note' => 'Pembersihan mendalam + pengecekan komponen', 'add_on' => 30000, 'sort_order' => 2]);
        }
    }
}
