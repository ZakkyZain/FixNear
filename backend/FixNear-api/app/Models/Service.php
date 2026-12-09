<?php

namespace App\Models;

use App\Support\Media;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Str;

#[Fillable(['slug', 'category_id', 'name', 'tab', 'price', 'minutes', 'rating', 'orders_count', 'warranty_days', 'description', 'includes', 'image', 'technician_id', 'active'])]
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
            'active' => 'boolean',
        ];
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function technician(): BelongsTo
    {
        return $this->belongsTo(User::class, 'technician_id');
    }

    public function packages(): HasMany
    {
        return $this->hasMany(ServicePackage::class)->orderBy('sort_order')->orderBy('id');
    }

    public function imageUrl(): ?string
    {
        return Media::url('services', $this->image);
    }

    /** Salin layanan katalog sekategori ke teknisi baru. Dilewati bila teknisi sudah punya layanan (termasuk yang dihapus). */
    public static function seedDefaultsFor(User $tech): void
    {
        $category = $tech->technicianProfile?->category;
        $categoryId = Category::where('name', $category)->value('id');
        if (! $categoryId || static::where('technician_id', $tech->id)->exists()) {
            return;
        }

        $catalog = static::with('packages')->whereNull('technician_id')
            ->where('active', true)->where('category_id', $categoryId)->orderBy('id')->get();

        foreach ($catalog as $base) {
            $copy = static::create([
                'slug' => Str::limit($base->slug, 70, '').'-t'.$tech->id,
                'category_id' => $categoryId,
                'technician_id' => $tech->id,
                'name' => $base->name,
                'tab' => $base->tab,
                'price' => $base->price,
                'minutes' => $base->minutes,
                'rating' => 0,
                'orders_count' => 0,
                'warranty_days' => $base->warranty_days,
                'description' => $base->description,
                'includes' => $base->includes ?? [],
                'image' => $base->image,
            ]);
            foreach ($base->packages as $p) {
                $copy->packages()->create(['label' => $p->label, 'note' => $p->note, 'add_on' => $p->add_on, 'sort_order' => $p->sort_order]);
            }
        }
    }
}
