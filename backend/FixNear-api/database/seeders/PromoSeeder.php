<?php

namespace Database\Seeders;

use App\Models\Promo;
use Illuminate\Database\Seeder;

class PromoSeeder extends Seeder
{
    public function run(): void
    {
        // Teks banner sudah ada di gambar (storage/app/public/promos/), jadi aplikasi tidak menambah teks lagi.
        $promos = [
            ['Servis AC sebelum musim panas', 'cuci-ac-split', 'b3ac62977e3e5f510b1646f359055679.jpg'],
            ['Listrik korslet? Cek aman di rumahmu', 'cek-perbaikan-listrik-rumah', '70de0408e9d9f13e04016025c9262539.jpg'],
            ['Pipa dan kran bocor, teknisi datang hari ini', 'perbaikan-pipa-kran-bocor', '5379b26207b5eb6e6a9f4bfa27a406e5.jpg'],
        ];
        foreach ($promos as $i => [$title, $slug, $image]) {
            Promo::updateOrCreate(
                ['title' => $title],
                ['cta_label' => 'Pesan', 'service_slug' => $slug, 'image' => $image, 'active' => true, 'sort_order' => $i + 1],
            );
        }
    }
}
