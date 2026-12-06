<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * Data awal yang wajib ada (kategori dan layanan). Akun demo dipisah: DemoSeeder.
     */
    public function run(): void
    {
        $this->call([
            CategorySeeder::class,
            ServiceSeeder::class,
            PromoSeeder::class,
        ]);
    }
}
