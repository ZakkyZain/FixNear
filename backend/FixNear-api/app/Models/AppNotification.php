<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['user_id', 'type', 'title', 'body', 'icon', 'order_code'])]
class AppNotification extends Model
{
    protected function casts(): array
    {
        return ['read_at' => 'datetime'];
    }
}
