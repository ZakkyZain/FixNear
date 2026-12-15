<?php

namespace App\Models;

use App\Enums\OrderStatus;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

#[Fillable([
    'customer_id', 'technician_id', 'service_id', 'package_label', 'units', 'notes', 'address', 'landmark',
    'latitude', 'longitude', 'asap', 'scheduled_at', 'unit_price', 'subtotal', 'travel_fee', 'app_fee',
    'discount', 'voucher', 'total', 'payment', 'status', 'eta_minutes',
])]
class Order extends Model
{
    /** Metode bayar langsung ke teknisi: tidak lewat aplikasi, jadi tidak masuk dompet teknisi. */
    public const CASH = 'Bayar tunai ke teknisi';

    protected function casts(): array
    {
        return [
            'status' => OrderStatus::class,
            'asap' => 'boolean',
            'scheduled_at' => 'datetime',
            'completed_at' => 'datetime',
            'paid_at' => 'datetime',
            'warranty_until' => 'date',
            'warranty_claimed' => 'boolean',
            'latitude' => 'float',
            'longitude' => 'float',
            'units' => 'integer',
            'unit_price' => 'integer',
            'subtotal' => 'integer',
            'travel_fee' => 'integer',
            'app_fee' => 'integer',
            'discount' => 'integer',
            'total' => 'integer',
            'eta_minutes' => 'integer',
        ];
    }

    /** Relasi dan hitungan yang dibutuhkan OrderResource/JobResource (menghindari query berulang). */
    public function scopeForDisplay(Builder $query): void
    {
        $query->with([
            'service.category',
            'customer',
            'technician' => fn ($q) => $q->withAvg('reviewsReceived as rating_avg', 'rating')->with('technicianProfile'),
            'warrantyClaim',
        ])->withCount(['photos', 'review']);
    }

    public function customer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'customer_id');
    }

    public function technician(): BelongsTo
    {
        return $this->belongsTo(User::class, 'technician_id');
    }

    public function service(): BelongsTo
    {
        return $this->belongsTo(Service::class);
    }

    public function photos(): HasMany
    {
        return $this->hasMany(OrderPhoto::class)->orderBy('id');
    }

    public function warrantyClaim(): HasOne
    {
        return $this->hasOne(WarrantyClaim::class);
    }

    public function review(): HasOne
    {
        return $this->hasOne(Review::class);
    }

    public function messages(): HasMany
    {
        return $this->hasMany(Message::class)->orderBy('id');
    }

    public function declines(): HasMany
    {
        return $this->hasMany(OrderDecline::class);
    }
}
