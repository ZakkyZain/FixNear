<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;

class CategorySeeder extends Seeder
{
    public function run(): void
    {
        $rows = [
            ['Servis AC', 'ac_unit', 'Perawatan & Pendingin'],
            ['Elektronik', 'tv', 'Perawatan & Pendingin'],
            ['Listrik', 'bolt', 'Utilitas & Bangunan'],
            ['Saluran Air', 'plumbing', 'Utilitas & Bangunan'],
            ['Atap & Bangunan', 'roofing', 'Utilitas & Bangunan'],
            ['Cat & Tembok', 'format_paint', 'Utilitas & Bangunan'],
            ['Furnitur', 'chair', 'Utilitas & Bangunan'],
        ];

        foreach ($rows as $i => [$name, $icon, $group]) {
            Category::updateOrCreate(['name' => $name], ['icon' => $icon, 'group_title' => $group, 'sort_order' => $i + 1]);
        }
    }
}
