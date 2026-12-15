<?php

namespace App\Http\Resources;

use App\Models\Order;
use App\Services\JobService;
use App\Support\ScheduleLabel;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Pekerjaan untuk tampilan teknisi. Order harus dimuat dengan scope forDisplay().
 *
 * @mixin Order
 */
class JobResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $tech = $request->user()->loadMissing('technicianProfile');
        $mine = $this->technician_id === $tech->id;
        // Sebelum diterima, teknisi hanya melihat nama depan customer dan tanpa WhatsApp.
        $revealed = $mine && $this->status->value !== 'searching';

        $out = [
            'code' => $this->code,
            'status' => $this->status->value,
            'status_label' => $this->status->jobLabel(),
            'customer_id' => $revealed ? $this->customer_id : null,
            'customer_name' => $revealed ? $this->customer->name : ScheduleLabel::reviewer($this->customer->name),
            'customer_whatsapp' => $revealed ? $this->customer->whatsapp : null,
            'service' => [
                'slug' => $this->service->slug,
                'name' => $this->service->name,
                'category' => $this->service->category->name,
            ],
            'package' => $this->package_label,
            'units' => $this->units,
            'notes' => $this->notes,
            'asap' => $this->asap,
            'scheduled_at' => $this->scheduled_at?->format('Y-m-d H:i:s'),
            'schedule_label' => ScheduleLabel::make($this->asap, $this->scheduled_at),
            'address' => [
                'text' => $this->address,
                'landmark' => $this->landmark,
                'latitude' => $this->latitude,
                'longitude' => $this->longitude,
            ],
            'distance_km' => round(app(JobService::class)->distanceKm($tech, $this->resource), 1),
            'fee' => $this->subtotal,
            'payment' => $this->payment,
            'paid' => $this->paid_at !== null,
            'photos_count' => (int) $this->photos_count,
            'assigned_to_me' => $mine,
            'completed_at' => $this->completed_at?->format('Y-m-d H:i:s'),
            'created_at' => $this->created_at?->format('Y-m-d H:i:s'),
        ];
        if ($this->warrantyClaim) {
            $out['warranty'] = [
                'status' => $this->warrantyClaim->status,
                'reason' => $this->warrantyClaim->reason,
                'description' => $this->warrantyClaim->description,
                'visit_label' => ScheduleLabel::make(false, $this->warrantyClaim->visit_at),
            ];
        }
        if ($this->relationLoaded('photos')) {
            $out['photos'] = $this->photos->map->url()->all();
        }

        return $out;
    }
}
