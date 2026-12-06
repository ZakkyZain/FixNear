<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('services', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 80)->unique();
            $table->foreignId('category_id')->constrained();
            $table->string('name', 120);
            $table->string('tab', 30);                     // Perawatan | Perbaikan
            $table->unsignedInteger('price');
            $table->unsignedInteger('minutes');
            $table->decimal('rating', 2, 1)->default(5.0);
            $table->unsignedInteger('orders_count')->default(0);
            $table->unsignedInteger('warranty_days')->default(14);
            $table->text('description');
            $table->json('includes');
            $table->string('image', 100)->nullable();      // nama file di storage/app/public/services
        });

        Schema::create('service_packages', function (Blueprint $table) {
            $table->id();
            $table->foreignId('service_id')->constrained()->cascadeOnDelete();
            $table->string('label', 40);
            $table->string('note', 120);
            $table->unsignedInteger('add_on')->default(0);
            $table->integer('sort_order')->default(0);
            $table->unique(['service_id', 'label']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('service_packages');
        Schema::dropIfExists('services');
    }
};
