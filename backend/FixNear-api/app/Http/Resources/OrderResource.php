<?php

namespace App\Http\Resources;

use App\Models\Order;
use App\Support\ScheduleLabel;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Pesanan untuk pelanggan (dan teknisi yang menanganinya). Order harus dimuat dengan scope forDisplay().
 *
 * @mixin Order
 */
class OrderResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $viewer = $request->user();
        $t = $this->technician;

        $out = [
            'code' => $this->code,
            'status' => $this->status->value,
            'status_label' => $this->status->label(),
            'is_active' => $this->status->isActive(),
            'service' => [
                'slug' => $this->service->slug,
                'name' => $this->service->name,
                'category' => $this->service->category->name,
            ],
            'package' => $this->package_label,
            'units' => $this->units,
            'notes' => $this->notes,
            'address' => [
                'text' => $this->address,
                'landmark' => $this->landmark,
                'latitude' => $this->latitude,
                'longitude' => $this->longitude,
            ],
            'asap' => $this->asap,
            'scheduled_at' => $this->scheduled_at?->format('Y-m-d H:i:s'),
            'schedule_label' => ScheduleLabel::make($this->asap, $this->scheduled_at),
            'pricing' => [
                'unit_price' => $this->unit_price,
                'subtotal' => $this->subtotal,
                'travel_fee' => $this->travel_fee,
                'app_fee' => $this->app_fee,
                'discount' => $this->discount,
                'voucher' => $this->voucher,
                'total' => $this->total,
            ],
            'payment' => $this->payment,
            'paid' => $this->paid_at !== null,
            'eta_minutes' => $this->eta_minutes,
            'cancel_reason' => $this->cancel_reason,
            'warranty_until' => $this->warranty_until?->toDateString(),
            'warranty_claimed' => $this->warranty_claimed,
            'warranty_status' => $this->warrantyClaim?->status,
            'reviewed' => (int) $this->review_count > 0,
            'photos_count' => (int) $this->photos_count,
            'created_at' => $this->created_at?->format('Y-m-d H:i:s'),
            'technician' => $t === null ? null : [
                'id' => $t->id,
                'name' => $t->name,
                'business_name' => $t->technicianProfile?->business_name,
                'category' => $t->technicianProfile?->category,
                'whatsapp' => $t->whatsapp,
                'photo_url' => $t->photoUrl(),
                'rating' => $t->rating_avg === null ? null : round((float) $t->rating_avg, 1),
            ],
        ];

        // Teknisi yang menangani order melihat kontak customer; customer sendiri tidak perlu.
        if ($viewer && $this->technician_id === $viewer->id) {
            $out['customer'] = ['name' => $this->customer->name, 'whatsapp' => $this->customer->whatsapp];
        }
        if ($this->relationLoaded('photos')) {
            $out['photos'] = $this->photos->map->url()->all();
        }

        return $out;
    }
}
