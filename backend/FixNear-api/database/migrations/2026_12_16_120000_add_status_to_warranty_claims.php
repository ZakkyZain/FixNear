<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // diajukan -> disetujui (teknisi) -> selesai (teknisi)
        Schema::table('warranty_claims', function (Blueprint $table) {
            $table->string('status', 20)->default('diajukan')->after('visit_at');
        });
    }

    public function down(): void
    {
        Schema::table('warranty_claims', function (Blueprint $table) {
            $table->dropColumn('status');
        });
    }
};
