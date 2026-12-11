<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['user_id', 'label', 'address', 'landmark', 'latitude', 'longitude', 'is_default'])]
class SavedAddress extends Model
{
    protected function casts(): array
    {
        return ['latitude' => 'float', 'longitude' => 'float', 'is_default' => 'boolean'];
    }
}
