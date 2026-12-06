<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('role', 20)->default('customer')->after('id')->index();   // customer | technician
            $table->string('whatsapp', 20)->default('')->after('email');
            $table->string('status', 20)->default('active')->after('whatsapp');      // active | pending
            $table->string('photo', 64)->nullable()->after('status');                // nama file di storage/app/public/avatars
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['role', 'whatsapp', 'status', 'photo']);
        });
    }
};
