<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // "Hapus percakapan" per pengguna: pesan dengan id <= last_message_id disembunyikan dari pengguna ini saja.
        Schema::create('chat_clears', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->unsignedBigInteger('other_id');
            $table->unsignedBigInteger('last_message_id');
            $table->timestamps();

            $table->unique(['user_id', 'other_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('chat_clears');
    }
};
