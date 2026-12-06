<?php

namespace App\Models;

use App\Support\Media;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['title', 'cta_label', 'service_slug', 'image', 'active', 'sort_order'])]
class Promo extends Model
{
    protected function casts(): array
    {
        return ['active' => 'boolean', 'sort_order' => 'integer'];
    }

    public function imageUrl(): ?string
    {
        return Media::url('promos', $this->image);
    }
}
