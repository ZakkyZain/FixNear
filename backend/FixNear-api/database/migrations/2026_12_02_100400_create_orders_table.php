<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('orders', function (Blueprint $table) {
            $table->id();
            $table->string('code', 12)->nullable()->unique();     // FN-0001, diisi setelah insert
            $table->foreignId('customer_id')->constrained('users');
            $table->foreignId('technician_id')->nullable()->constrained('users');
            $table->foreignId('service_id')->constrained();
            $table->string('package_label', 40);
            $table->unsignedInteger('units')->default(1);
            $table->string('notes', 500)->default('');
            $table->string('address');
            $table->string('landmark', 120)->default('');
            $table->decimal('latitude', 10, 7);
            $table->decimal('longitude', 10, 7);
            $table->boolean('asap')->default(true);
            $table->dateTime('scheduled_at')->nullable();
            $table->unsignedInteger('unit_price');
            $table->unsignedInteger('subtotal');
            $table->unsignedInteger('travel_fee');
            $table->unsignedInteger('app_fee');
            $table->unsignedInteger('discount')->default(0);
            $table->string('voucher', 20)->nullable();
            $table->unsignedInteger('total');
            $table->string('payment', 40);
            $table->string('status', 20)->default('searching');   // searching|scheduled|on_the_way|working|done|cancelled
            $table->unsignedInteger('eta_minutes')->nullable();
            $table->string('cancel_reason', 200)->nullable();
            $table->date('warranty_until')->nullable();
            $table->boolean('warranty_claimed')->default(false);
            $table->dateTime('completed_at')->nullable();
            $table->timestamps();

            $table->index(['customer_id', 'status']);
            $table->index(['technician_id', 'status']);
        });

        Schema::create('order_photos', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->string('file', 64);                           // nama file di storage/app/public/orders
            $table->timestamps();
        });

        // Teknisi yang menolak order tidak melihat order itu lagi.
        Schema::create('order_declines', function (Blueprint $table) {
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->foreignId('technician_id')->constrained('users')->cascadeOnDelete();
            $table->primary(['order_id', 'technician_id']);
        });

        Schema::create('reviews', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->unique()->constrained()->cascadeOnDelete();
            $table->foreignId('customer_id')->constrained('users');
            $table->foreignId('technician_id')->constrained('users')->index();
            $table->unsignedTinyInteger('rating');
            $table->string('comment', 500)->default('');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('reviews');
        Schema::dropIfExists('order_declines');
        Schema::dropIfExists('order_photos');
        Schema::dropIfExists('orders');
    }
};
