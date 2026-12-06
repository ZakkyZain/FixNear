<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

/**
 * Akun demo untuk uji coba (password: password123). Jangan dipakai di produksi.
 *   php artisan db:seed --class=DemoSeeder
 */
class DemoSeeder extends Seeder
{
    public function run(): void
    {
        $this->account('customer', 'Rina Demo', 'rina@demo.test', '6281200000001');

        $this->account('technician', 'Budi Santoso', 'budi@demo.test', '6281200000002', [
            'business_name' => 'Budi Servis AC', 'category' => 'Servis AC',
            'description' => 'Cuci dan servis AC split, berpengalaman 8 tahun.', 'rate_from' => 65000,
            'address' => 'Jl. Raya Darmo, Surabaya', 'area' => 'Surabaya Pusat', 'latitude' => -7.2700, 'longitude' => 112.7466,
        ]);
        $this->account('technician', 'Andi Wijaya', 'andi@demo.test', '6281200000003', [
            'business_name' => 'Andi Listrik', 'category' => 'Listrik',
            'description' => 'Perbaikan instalasi dan stopkontak rumah.', 'rate_from' => 75000,
            'address' => 'Jl. Kayoon, Surabaya', 'area' => 'Surabaya Pusat', 'latitude' => -7.2826, 'longitude' => 112.7476,
        ]);
        $this->account('technician', 'Rudi Hartono', 'rudi@demo.test', '6281200000004', [
            'business_name' => 'Rudi Saluran Air', 'category' => 'Saluran Air',
            'description' => 'Kran bocor, pipa mampet, dan pemasangan pipa.', 'rate_from' => 60000,
            'address' => 'Jl. Ngagel, Surabaya', 'area' => 'Surabaya Selatan', 'latitude' => -7.2706, 'longitude' => 112.7336,
        ]);
    }

    private function account(string $role, string $name, string $email, string $whatsapp, ?array $profile = null): void
    {
        if (User::where('email', $email)->exists()) {
            return;
        }
        $user = new User(['name' => $name, 'email' => $email, 'whatsapp' => $whatsapp, 'password' => 'password123']);
        $user->role = $role;
        $user->status = 'active';
        $user->save();

        if ($profile) {
            $user->technicianProfile()->create($profile);
        }
    }
}
