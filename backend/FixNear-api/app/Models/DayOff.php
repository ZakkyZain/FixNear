<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['user_id', 'date', 'note'])]
class DayOff extends Model
{
    protected $table = 'technician_days_off';

    protected function casts(): array
    {
        return ['date' => 'date:Y-m-d'];
    }
}
