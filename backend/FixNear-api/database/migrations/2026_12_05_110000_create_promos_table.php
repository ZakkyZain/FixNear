<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('promos', function (Blueprint $table) {
            $table->id();
            $table->string('title', 120);
            $table->string('cta_label', 30)->default('Pesan');
            $table->string('service_slug', 80)->nullable();   // layanan yang dibuka saat banner diketuk
            $table->string('image', 100)->nullable();         // nama file di storage/app/public/promos
            $table->boolean('active')->default(true);
            $table->integer('sort_order')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('promos');
    }
};
