<?php

namespace App\Models;

use App\Support\Media;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['slug', 'category_id', 'name', 'tab', 'price', 'minutes', 'rating', 'orders_count', 'warranty_days', 'description', 'includes', 'image'])]
class Service extends Model
{
    public $timestamps = false;

    protected function casts(): array
    {
        return [
            'price' => 'integer',
            'minutes' => 'integer',
            'rating' => 'float',
            'orders_count' => 'integer',
            'warranty_days' => 'integer',
            'includes' => 'array',
        ];
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function packages(): HasMany
    {
        return $this->hasMany(ServicePackage::class)->orderBy('sort_order')->orderBy('id');
    }

    public function imageUrl(): ?string
    {
        return Media::url('services', $this->image);
    }
}
