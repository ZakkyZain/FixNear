<?php

namespace Database\Seeders;

use App\Models\Promo;
use Illuminate\Database\Seeder;

class PromoSeeder extends Seeder
{
    public function run(): void
    {
        $promos = [
            ['Servis AC sebelum musim panas', 'cuci-ac-split'],
            ['Listrik korslet? Cek aman di rumahmu', 'cek-perbaikan-listrik-rumah'],
            ['Pipa dan kran bocor, teknisi datang hari ini', 'perbaikan-pipa-kran-bocor'],
        ];
        foreach ($promos as $i => [$title, $slug]) {
            Promo::updateOrCreate(
                ['title' => $title],
                ['cta_label' => 'Pesan', 'service_slug' => $slug, 'active' => true, 'sort_order' => $i + 1],
            );
        }
    }
}
