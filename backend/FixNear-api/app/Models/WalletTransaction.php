<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['user_id', 'order_id', 'type', 'amount', 'bank', 'account_number', 'account_name', 'note'])]
class WalletTransaction extends Model
{
    public const EARNING = 'earning';

    public const WITHDRAWAL = 'withdrawal';

    protected function casts(): array
    {
        return ['amount' => 'integer'];
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class);
    }
}
