<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Metode bayar bawaan pelanggan (dipilih otomatis saat memesan).
        Schema::table('users', function (Blueprint $table) {
            $table->string('default_payment', 30)->nullable();
        });

        Schema::create('saved_addresses', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('label', 30);
            $table->string('address');
            $table->string('landmark', 120)->nullable();
            $table->double('latitude');
            $table->double('longitude');
            $table->boolean('is_default')->default(false);
            $table->timestamps();
        });

        Schema::create('vouchers', function (Blueprint $table) {
            $table->id();
            $table->string('code', 30)->unique();
            $table->string('title', 80);
            $table->string('description', 200)->nullable();
            $table->unsignedInteger('discount');
            $table->unsignedInteger('min_subtotal')->default(0);
            $table->boolean('once_per_user')->default(false);
            $table->timestamp('expires_at')->nullable();
            $table->boolean('active')->default(true);
            $table->timestamps();
        });

        Schema::create('favorite_technicians', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('technician_id')->constrained('users')->cascadeOnDelete();
            $table->timestamps();

            $table->unique(['user_id', 'technician_id']);
        });

        // Voucher awal. FIXHEMAT sama dengan yang dulu ada di konfigurasi, jadi pesanan lama tetap valid.
        $now = now();
        DB::table('vouchers')->insert([
            ['code' => 'FIXHEMAT', 'title' => 'Hemat Rp 15.000', 'description' => 'Potongan untuk semua layanan.', 'discount' => 15000, 'min_subtotal' => 0, 'once_per_user' => false, 'expires_at' => null, 'active' => true, 'created_at' => $now, 'updated_at' => $now],
            ['code' => 'SERVISHEMAT', 'title' => 'Servis hemat Rp 20.000', 'description' => 'Untuk pesanan dengan biaya layanan minimal Rp 150.000. Sekali pakai.', 'discount' => 20000, 'min_subtotal' => 150000, 'once_per_user' => true, 'expires_at' => null, 'active' => true, 'created_at' => $now, 'updated_at' => $now],
            ['code' => 'BARU25', 'title' => 'Pengguna baru Rp 25.000', 'description' => 'Untuk pesanan dengan biaya layanan minimal Rp 100.000. Sekali pakai.', 'discount' => 25000, 'min_subtotal' => 100000, 'once_per_user' => true, 'expires_at' => $now->copy()->addDays(90), 'active' => true, 'created_at' => $now, 'updated_at' => $now],
        ]);
    }

    public function down(): void
    {
        Schema::dropIfExists('favorite_technicians');
        Schema::dropIfExists('vouchers');
        Schema::dropIfExists('saved_addresses');
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn('default_payment');
        });
    }
};
