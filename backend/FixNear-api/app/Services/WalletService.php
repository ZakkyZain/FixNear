<?php

namespace App\Services;

use App\Enums\OrderStatus;
use App\Models\Order;
use App\Models\User;
use App\Models\WalletTransaction;
use Illuminate\Support\Facades\DB;

/** Dompet teknisi. Simulasi: tidak ada uang sungguhan yang berpindah. */
class WalletService
{
    public function balance(User $tech): int
    {
        $sum = fn (string $type) => (int) WalletTransaction::where('user_id', $tech->id)->where('type', $type)->sum('amount');

        return $sum(WalletTransaction::EARNING) - $sum(WalletTransaction::WITHDRAWAL);
    }

    /**
     * Masukkan upah (subtotal) ke dompet teknisi bila pesanan sudah selesai dan sudah dibayar lewat aplikasi.
     * Aman dipanggil berulang: satu pesanan hanya dihitung sekali. Pesanan tunai dilewati (uang sudah di tangan teknisi).
     */
    public function settle(Order $order): void
    {
        if ($order->status !== OrderStatus::Done || $order->paid_at === null
            || $order->payment === Order::CASH || $order->technician_id === null) {
            return;
        }

        DB::table('wallet_transactions')->insertOrIgnore([
            'user_id' => $order->technician_id, 'order_id' => $order->id, 'type' => WalletTransaction::EARNING,
            'amount' => $order->subtotal, 'note' => 'Pesanan '.$order->code,
            'created_at' => now(), 'updated_at' => now(),
        ]);
    }

    /** Tarik saldo ke rekening. Saldo dikunci selama dicek supaya dua penarikan bersamaan tidak melebihi saldo. */
    public function withdraw(User $tech, int $amount, string $bank, string $number, string $name): WalletTransaction
    {
        return DB::transaction(function () use ($tech, $amount, $bank, $number, $name) {
            User::whereKey($tech->id)->lockForUpdate()->first();

            if ($amount < (int) config('fixnear.min_withdraw')) {
                abort(422, 'Minimal penarikan Rp '.number_format((int) config('fixnear.min_withdraw'), 0, ',', '.'));
            }
            if ($amount > $this->balance($tech)) {
                abort(422, 'Saldo tidak cukup');
            }

            return WalletTransaction::create([
                'user_id' => $tech->id, 'type' => WalletTransaction::WITHDRAWAL, 'amount' => $amount,
                'bank' => $bank, 'account_number' => $number, 'account_name' => $name,
                'note' => 'Penarikan ke '.$bank,
            ]);
        });
    }
}
