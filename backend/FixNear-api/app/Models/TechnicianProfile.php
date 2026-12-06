<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['business_name', 'category', 'description', 'rate_from', 'address', 'area', 'latitude', 'longitude', 'online', 'current_latitude', 'current_longitude', 'location_updated_at'])]
class TechnicianProfile extends Model
{
    protected $primaryKey = 'user_id';

    public $incrementing = false;

    protected function casts(): array
    {
        return [
            'rate_from' => 'integer',
            'latitude' => 'float',
            'longitude' => 'float',
            'current_latitude' => 'float',
            'current_longitude' => 'float',
            'location_updated_at' => 'datetime',
            'online' => 'boolean',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
