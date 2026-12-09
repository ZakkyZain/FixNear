<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\User */
class MeResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $out = ['user' => new UserResource($this->resource)];

        if ($this->isTechnician() && ($p = $this->technicianProfile)) {
            $out['technician'] = [
                'business_name' => $p->business_name,
                'category' => $p->category,
                'description' => $p->description,
                'rate_from' => $p->rate_from,
                'address' => $p->address,
                'area' => $p->area,
                'latitude' => $p->latitude,
                'longitude' => $p->longitude,
                'online' => $p->online,
            ];
        }

        if ($this->isCustomer() && $this->address !== null && $this->latitude !== null) {
            $out['location'] = [
                'address' => $this->address,
                'area' => $this->area,
                'latitude' => (float) $this->latitude,
                'longitude' => (float) $this->longitude,
            ];
        }

        return $out;
    }
}
