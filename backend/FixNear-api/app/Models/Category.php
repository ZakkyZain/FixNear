<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['name', 'icon', 'group_title', 'sort_order'])]
class Category extends Model
{
    public $timestamps = false;

    public function services(): HasMany
    {
        return $this->hasMany(Service::class);
    }
}
