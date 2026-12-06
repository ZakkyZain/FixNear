<?php

namespace App\Http\Resources;

use App\Support\ScheduleLabel;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Review */
class ReviewResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'name' => $this->anonymous ? 'Anonim' : ScheduleLabel::reviewer($this->customer->name),
            'rating' => $this->rating,
            'comment' => $this->comment,
            'tags' => $this->tags ?? [],
        ];
    }
}
