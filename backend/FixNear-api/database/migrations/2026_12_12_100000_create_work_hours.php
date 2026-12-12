<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Jam kerja tiap teknisi per hari dalam seminggu (1 = Senin ... 7 = Minggu).
        // Teknisi yang belum punya baris memakai nilai bawaan di config/fixnear.php.
        Schema::create('technician_work_hours', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->unsignedTinyInteger('weekday');
            $table->boolean('is_open')->default(true);
            $table->string('opens_at', 5);   // "08:00"
            $table->string('closes_at', 5);  // "20:00"
            $table->timestamps();

            $table->unique(['user_id', 'weekday']);
        });

        // Hari libur khusus (cuti, hari raya) di luar jadwal mingguan.
        Schema::create('technician_days_off', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->date('date');
            $table->string('note', 80)->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('technician_days_off');
        Schema::dropIfExists('technician_work_hours');
    }
};
