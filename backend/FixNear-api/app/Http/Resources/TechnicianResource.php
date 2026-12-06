<?php

namespace App\Http\Resources;

use App\Support\Geo;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Teknisi untuk tampilan pelanggan. User harus membawa rating_avg, reviews_count, busy_count
 * (lihat TechnicianFinder) dan boleh membawa atribut "km" (jarak ke pelanggan).
 *
 * @mixin \App\Models\User
 */
class TechnicianResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $p = $this->technicianProfile;
        $km = $this->resource->getAttribute('km');
        $busy = (int) $this->busy_count > 0;

        $out = [
            'id' => $this->id,
            'name' => $this->name,
            'business_name' => $p->business_name,
            'category' => $p->category,
            'area' => $p->area,
            'rate_from' => $p->rate_from,
            'rating' => $this->rating_avg === null ? null : round((float) $this->rating_avg, 1),
            'reviews_count' => (int) $this->reviews_count,
            'photo_url' => $this->photoUrl(),
            'online' => $p->online,
            'available_now' => $p->online && ! $busy,
            // Koordinat dibulatkan (±100 m) supaya alamat teknisi tidak terbuka persis.
            'latitude' => round($p->latitude, 3),
            'longitude' => round($p->longitude, 3),
        ];
        if ($km !== null) {
            $out['distance_km'] = round($km, 1);
            $out['eta_minutes'] = Geo::etaMinutes($km);
        }

        return $out;
    }
}
