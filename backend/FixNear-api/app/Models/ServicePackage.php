<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['service_id', 'label', 'note', 'add_on', 'sort_order'])]
class ServicePackage extends Model
{
    public $timestamps = false;

    protected function casts(): array
    {
        return ['add_on' => 'integer'];
    }
}
