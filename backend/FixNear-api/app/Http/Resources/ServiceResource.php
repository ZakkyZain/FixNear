<?php

namespace App\Http\Resources;

use App\Support\Media;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Service */
class ServiceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'slug' => $this->slug,
            'name' => $this->name,
            'category' => $this->category->name,
            'tab' => $this->tab,
            'price' => $this->price,
            'minutes' => $this->minutes,
            'rating' => round($this->rating, 1),
            'orders' => $this->orders_count,
            'warranty_days' => $this->warranty_days,
            'description' => $this->description,
            'image_url' => $this->imageUrl() ?? Media::categoryDefault($this->category->name),
            'technician' => $this->whenLoaded('technician', fn () => $this->technician
                ? ['id' => $this->technician->id, 'name' => $this->technician->name] : null),
            // includes dan packages hanya ikut bila relasi paket dimuat (detail=1 atau halaman detail).
            'includes' => $this->when($this->relationLoaded('packages'), fn () => $this->includes ?? []),
            'packages' => $this->whenLoaded('packages', fn () => $this->packages->map(fn ($p) => [
                'label' => $p->label,
                'note' => $p->note,
                'add_on' => $p->add_on,
            ])->all()),
        ];
    }
}
