<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /** Layanan buatan teknisi: technician_id terisi. Layanan katalog bawaan: technician_id null. */
    public function up(): void
    {
        Schema::table('services', function (Blueprint $table) {
            $table->foreignId('technician_id')->nullable()->after('category_id')->constrained('users')->cascadeOnDelete();
            $table->boolean('active')->default(true)->after('image');
        });
    }

    public function down(): void
    {
        Schema::table('services', function (Blueprint $table) {
            $table->dropConstrainedForeignId('technician_id');
            $table->dropColumn('active');
        });
    }
};
