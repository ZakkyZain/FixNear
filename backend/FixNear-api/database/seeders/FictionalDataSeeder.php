<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Order;
use App\Models\Review;
use App\Models\Service;
use App\Models\User;
use App\Services\WalletService;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

/**
 * Data fiksi untuk tugas kuliah: teknisi, pelanggan, pesanan selesai, ulasan, dan rating.
 * Semua akun berpassword "password123" (email @demo.test). Aman dijalankan ulang.
 * Akun asli Rusdi, Yanto, dan Joko (teknisi yang sudah punya foto profil) dibuat paling laris
 * supaya layanan mereka yang tampil di "Layanan populer".
 *   php artisan db:seed --class=FictionalDataSeeder
 */
class FictionalDataSeeder extends Seeder
{
    private const TECHNICIANS = [
        ['Dimas Prasetyo', 'dimas', 'Servis AC', 'Dimas Dingin Servis', 'Cuci dan servis AC, teknisi bersertifikat.', -7.2575, 112.7521, 'Tegalsari'],
        ['Yusuf Maulana', 'yusuf', 'Servis AC', 'Yusuf Cool Teknik', 'Isi freon dan bongkar pasang AC cepat.', -7.2894, 112.7340, 'Wonokromo'],
        ['Eko Saputra', 'eko', 'Elektronik', 'Eko Elektronik', 'Servis TV, kulkas, dan mesin cuci.', -7.2459, 112.7378, 'Genteng'],
        ['Fajar Nugroho', 'fajar', 'Elektronik', 'Fajar Service Center', 'Perbaikan elektronik rumah tangga bergaransi.', -7.3011, 112.7634, 'Rungkut'],
        ['Hendra Gunawan', 'hendra', 'Listrik', 'Hendra Listrik', 'Instalasi, MCB, dan titik lampu rumah.', -7.2620, 112.7440, 'Tegalsari'],
        ['Irfan Hakim', 'irfan', 'Listrik', 'Irfan Teknik Listrik', 'Perbaikan korsleting dan panel listrik.', -7.2760, 112.7918, 'Gubeng'],
        ['Jaka Susilo', 'jaka', 'Saluran Air', 'Joko Pipa Air', 'Kran bocor, pipa mampet, pasang pipa.', -7.2650, 112.7250, 'Sawahan'],
        ['Krisna Adi', 'krisna', 'Saluran Air', 'Krisna Plumbing', 'Saluran tersumbat dan pompa air.', -7.3190, 112.7360, 'Wonocolo'],
        ['Lukman Hidayat', 'lukman', 'Atap & Bangunan', 'Lukman Bangunan', 'Perbaikan atap bocor dan plafon.', -7.2340, 112.7680, 'Tambaksari'],
        ['Mulyadi Santoso', 'mulyadi', 'Atap & Bangunan', 'Mulyadi Renovasi', 'Renovasi ringan dan perbaikan dinding.', -7.2980, 112.7050, 'Sukomanunggal'],
        ['Nanda Firmansyah', 'nanda', 'Cat & Tembok', 'Nanda Cat Rumah', 'Pengecatan rapi dan tahan lama.', -7.2810, 112.7590, 'Gubeng'],
        ['Oki Ramadhan', 'oki', 'Cat & Tembok', 'Oki Paint Service', 'Cat interior, eksterior, anti lembab.', -7.2480, 112.7150, 'Asemrowo'],
        ['Putra Wibowo', 'putra', 'Furnitur', 'Putra Furnitur', 'Rakit dan perbaikan furnitur kayu.', -7.2700, 112.7600, 'Genteng'],
        ['Rizky Pratama', 'rizky', 'Furnitur', 'Rizky Mebel Service', 'Pasang lemari, rak, dan kitchen set.', -7.3080, 112.7480, 'Wonokromo'],
    ];

    private const CUSTOMERS = ['Siti Aminah', 'Bayu Anggara', 'Citra Lestari', 'Dewi Kartika', 'Fitri Handayani', 'Galih Permana', 'Hana Safitri', 'Indra Kusuma', 'Lina Marlina', 'Wahyu Setiawan'];

    private const COMMENTS = [
        5 => ['Pengerjaan cepat dan rapi, teknisinya ramah. Sangat puas!', 'Datang tepat waktu, hasil memuaskan. Pasti pesan lagi.', 'Penjelasannya jelas dan harganya sesuai. Recommended!', 'Masalah langsung beres, tidak perlu panggil dua kali.', 'Profesional dan bersih setelah bekerja. Mantap.'],
        4 => ['Hasilnya bagus, hanya datang agak telat sedikit.', 'Kerja rapi dan harga wajar. Cukup puas.', 'Teknisi sopan, pengerjaan sesuai harapan.'],
        3 => ['Hasil lumayan, tapi pengerjaan lebih lama dari perkiraan.', 'Cukup baik, komunikasi bisa lebih ditingkatkan.'],
    ];

    /** Awalan nama teknisi asli yang dijadikan layanan populer. */
    private const STARS = ['Rusdi', 'Yanto', 'Joko'];

    private const TAGS = ['Tepat waktu', 'Rapi', 'Ramah', 'Harga sesuai', 'Penjelasan jelas'];

    private const STREETS = ['Jl. Darmo Permai', 'Jl. Raya Gubeng', 'Jl. Manyar Kertoadi', 'Jl. Rungkut Asri', 'Jl. Kenjeran', 'Jl. Dukuh Kupang', 'Jl. Mulyosari', 'Jl. Wiyung'];

    public function run(): void
    {
        if (Category::count() === 0 || Service::whereNull('technician_id')->count() === 0) {
            $this->call([CategorySeeder::class, ServiceSeeder::class]);
        }
        mt_srand(2026); // hasil sama tiap dijalankan

        $customers = collect(self::CUSTOMERS)->map(function ($name, $i) {
            return $this->user('customer', $name, 'pelanggan'.($i + 1).'@demo.test', '62812100000'.str_pad((string) ($i + 10), 2, '0', STR_PAD_LEFT));
        });

        foreach (self::TECHNICIANS as $i => [$name, $slug, $category, $business, $desc, $lat, $lng, $area]) {
            $this->user('technician', $name, "$slug@demo.test", '62813100000'.str_pad((string) ($i + 10), 2, '0', STR_PAD_LEFT), [
                'business_name' => $business, 'category' => $category, 'description' => $desc,
                'rate_from' => 0, 'address' => "Jl. $area, Surabaya", 'area' => $area,
                'latitude' => $lat, 'longitude' => $lng, 'online' => $i % 4 !== 3,
            ]);
        }

        $stars = $this->stars();
        $starIds = $stars->pluck('id')->all();

        User::where('role', User::TECHNICIAN)->whereNotIn('id', $starIds)->with('technicianProfile')->each(function (User $tech) use ($customers) {
            Service::seedDefaultsFor($tech);
            if (Order::where('technician_id', $tech->id)->exists()) {
                return;
            }
            $this->varyPrices($tech);
            $this->history($tech, $customers);
            $this->withdrawSome($tech);
            $min = Service::where('technician_id', $tech->id)->min('price');
            $tech->technicianProfile->update(['rate_from' => $min ?: 0]);
        });

        $this->boost($stars, $customers);
    }

    /** Teknisi asli: nama diawali Rusdi/Yanto/Joko dan sudah punya foto profil (akun fiksi tidak punya foto). */
    private function stars()
    {
        return User::where('role', User::TECHNICIAN)->whereNotNull('photo')
            ->where(function ($q) {
                foreach (self::STARS as $name) {
                    $q->orWhere('name', 'like', $name.'%');
                }
            })->with('technicianProfile')->get()->filter(fn (User $u) => $u->technicianProfile);
    }

    /** Satu layanan andalan per teknisi (nama berbeda) diberi banyak pesanan dan ulasan 5 bintang. */
    private function boost($stars, $customers): void
    {
        $used = [];
        foreach ($stars as $tech) {
            Service::seedDefaultsFor($tech);
            $tech->technicianProfile->update(['online' => true]);
            $services = Service::where('technician_id', $tech->id)->where('active', true)->orderBy('id')->get();
            $focus = $services->first(fn ($s) => ! in_array(mb_strtolower($s->name), $used, true));
            if (! $focus) {
                continue;
            }
            $used[] = mb_strtolower($focus->name);

            // Hanya sekali: bila sudah punya 60+ pesanan selesai, dilewati.
            if (Order::where('technician_id', $tech->id)->where('status', 'done')->count() >= 60) {
                continue;
            }
            $this->history($tech, $customers, mt_rand(60, 80), $focus);
        }
    }

    private function user(string $role, string $name, string $email, string $wa, ?array $profile = null): User
    {
        $user = User::where('email', $email)->first();
        if ($user) {
            return $user;
        }
        $user = new User(['name' => $name, 'email' => $email, 'whatsapp' => $wa, 'password' => 'password123']);
        $user->role = $role;
        $user->status = 'active';
        $user->save();
        if ($profile) {
            $user->technicianProfile()->create($profile);
        }

        return $user;
    }

    /** Sebagian teknisi fiksi pernah menarik saldo, supaya riwayat dompet ada isinya. */
    private function withdrawSome(User $tech): void
    {
        $wallet = app(WalletService::class);
        $balance = $wallet->balance($tech);
        if ($balance < 100000 || mt_rand(1, 100) > 60) {
            return;
        }
        $banks = config('fixnear.banks');
        $amount = (int) (floor($balance * mt_rand(30, 60) / 100 / 1000) * 1000);
        $wallet->withdraw($tech, $amount, $banks[array_rand($banks)], (string) mt_rand(1000000000, 9999999999), $tech->name);
    }

    /** Harga tiap teknisi sedikit berbeda (-10% sampai +15%, dibulatkan ke 5 ribu). */
    private function varyPrices(User $tech): void
    {
        Service::where('technician_id', $tech->id)->get()->each(function (Service $s) {
            $price = (int) round($s->price * (mt_rand(90, 115) / 100) / 5000) * 5000;
            $s->update(['price' => max(10000, $price)]);
        });
    }

    private function history(User $tech, $customers, ?int $count = null, ?Service $focus = null): void
    {
        $services = Service::where('technician_id', $tech->id)->get();
        if ($services->isEmpty()) {
            return;
        }
        $count ??= mt_rand(4, 24);
        $travel = (int) config('fixnear.travel_fee');
        $appFee = (int) config('fixnear.app_fee');
        $payments = config('fixnear.payments');

        DB::transaction(function () use ($tech, $customers, $services, $count, $focus, $travel, $appFee, $payments) {
            for ($n = 0; $n < $count; $n++) {
                $service = ($focus && mt_rand(1, 100) <= 85) ? $focus : $services->random();
                $customer = $customers->random();
                $done = now()->subDays(mt_rand(1, 75))->setTime(mt_rand(8, 17), mt_rand(0, 59));

                $order = new Order([
                    'customer_id' => $customer->id, 'technician_id' => $tech->id, 'service_id' => $service->id,
                    'package_label' => 'Standar', 'units' => 1, 'notes' => '',
                    'address' => self::STREETS[array_rand(self::STREETS)].' No. '.mt_rand(1, 99).', Surabaya', 'landmark' => '',
                    'latitude' => -7.25 - mt_rand(0, 90) / 1000, 'longitude' => 112.70 + mt_rand(0, 100) / 1000,
                    'asap' => true, 'unit_price' => $service->price, 'subtotal' => $service->price,
                    'travel_fee' => $travel, 'app_fee' => $appFee, 'discount' => 0,
                    'total' => $service->price + $travel + $appFee, 'payment' => $payments[array_rand($payments)], 'status' => 'done',
                ]);
                $order->forceFill([
                    'completed_at' => $done, 'paid_at' => $done, 'warranty_until' => $done->copy()->addDays($service->warranty_days)->toDateString(),
                    'created_at' => $done->copy()->subHours(2), 'updated_at' => $done,
                ])->save();
                $order->forceFill(['code' => 'FN-'.str_pad((string) $order->id, 4, '0', STR_PAD_LEFT)])->save();
                app(WalletService::class)->settle($order); // non-tunai: upah masuk dompet teknisi
                $service->increment('orders_count');

                // 80% pesanan diulas; nilai condong 4-5 bintang.
                if (mt_rand(1, 100) <= ($focus ? 95 : 80)) {
                    $roll = mt_rand(1, 100);
                    $rating = $focus ? ($roll <= 90 ? 5 : 4) : ($roll <= 60 ? 5 : ($roll <= 90 ? 4 : 3));
                    $pool = self::COMMENTS[$rating];
                    $review = new Review([
                        'order_id' => $order->id, 'customer_id' => $customer->id, 'technician_id' => $tech->id,
                        'rating' => $rating, 'comment' => $pool[array_rand($pool)],
                    ]);
                    $review->forceFill([
                        'anonymous' => mt_rand(1, 100) <= 20,
                        'tags' => array_slice(self::TAGS, mt_rand(0, 2), mt_rand(1, 3)),
                        'created_at' => $done->copy()->addHours(mt_rand(1, 20)), 'updated_at' => $done,
                    ])->save();
                }
            }
        });
    }
}
