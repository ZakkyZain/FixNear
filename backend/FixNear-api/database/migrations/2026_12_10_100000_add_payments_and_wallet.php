<?php

use App\Models\Order;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->timestamp('paid_at')->nullable()->after('payment');
        });

        // Buku kas dompet teknisi: pemasukan per pesanan dan penarikan. Saldo = pemasukan - penarikan.
        Schema::create('wallet_transactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('order_id')->nullable()->constrained()->nullOnDelete();
            $table->string('type', 12)->index();          // earning | withdrawal
            $table->unsignedInteger('amount');
            $table->string('bank', 30)->nullable();
            $table->string('account_number', 30)->nullable();
            $table->string('account_name', 80)->nullable();
            $table->string('note')->nullable();
            $table->timestamps();

            $table->unique(['order_id', 'type']);          // satu pemasukan per pesanan
        });

        // Pesanan lama yang sudah selesai dianggap lunas; yang non-tunai langsung menjadi saldo teknisi.
        DB::table('orders')->where('status', 'done')->update(['paid_at' => DB::raw('COALESCE(completed_at, updated_at)')]);
        DB::table('orders')->where('status', 'done')->where('payment', '!=', Order::CASH)->whereNotNull('technician_id')
            ->orderBy('id')->each(function ($o) {
                DB::table('wallet_transactions')->insert([
                    'user_id' => $o->technician_id, 'order_id' => $o->id, 'type' => 'earning', 'amount' => $o->subtotal,
                    'note' => 'Pesanan '.$o->code, 'created_at' => $o->completed_at ?? now(), 'updated_at' => now(),
                ]);
            });
    }

    public function down(): void
    {
        Schema::dropIfExists('wallet_transactions');
        Schema::table('orders', function (Blueprint $table) {
            $table->dropColumn('paid_at');
        });
    }
};
