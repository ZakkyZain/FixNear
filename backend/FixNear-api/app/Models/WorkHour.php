<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['user_id', 'weekday', 'is_open', 'opens_at', 'closes_at'])]
class WorkHour extends Model
{
    protected $table = 'technician_work_hours';

    protected function casts(): array
    {
        return ['weekday' => 'integer', 'is_open' => 'boolean'];
    }
}
