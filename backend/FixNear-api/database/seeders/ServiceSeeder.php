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
