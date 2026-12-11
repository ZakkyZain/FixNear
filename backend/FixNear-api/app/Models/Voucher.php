<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['code', 'title', 'description', 'discount', 'min_subtotal', 'once_per_user', 'expires_at', 'active'])]
class Voucher extends Model
{
    protected function casts(): array
    {
        return [
            'discount' => 'integer',
            'min_subtotal' => 'integer',
            'once_per_user' => 'boolean',
            'expires_at' => 'datetime',
            'active' => 'boolean',
        ];
    }

    public function isLive(): bool
    {
        return $this->active && ($this->expires_at === null || $this->expires_at->isFuture());
    }

    /** Sudah dipakai pelanggan ini di pesanan yang tidak dibatalkan (hanya berarti untuk voucher sekali pakai). */
    public function usedBy(User $user): bool
    {
        return $this->once_per_user && Order::where('customer_id', $user->id)
            ->where('voucher', $this->code)->where('status', '!=', 'cancelled')->exists();
    }

    /** Alasan voucher belum bisa dipakai pelanggan ini untuk biaya layanan sebesar $subtotal; null = boleh. */
    public function problemFor(User $user, int $subtotal): ?string
    {
        if (! $this->isLive()) {
            return 'Voucher sudah tidak berlaku';
        }
        if ($subtotal < $this->min_subtotal) {
            return 'Minimal biaya layanan Rp '.number_format($this->min_subtotal, 0, ',', '.');
        }
        if ($this->usedBy($user)) {
            return 'Voucher ini sudah pernah kamu pakai';
        }

        return null;
    }
}
