<?php

namespace Database\Seeders;

use App\Models\Promo;
use Illuminate\Database\Seeder;

class PromoSeeder extends Seeder
{
    public function run(): void
    {
        Promo::updateOrCreate(
            ['title' => 'Servis AC sebelum musim panas'],
            ['cta_label' => 'Pesan', 'service_slug' => 'cuci-ac-split', 'active' => true, 'sort_order' => 1],
        );
    }
}
