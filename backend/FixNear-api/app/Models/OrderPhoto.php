<?php

namespace App\Models;

use App\Support\Media;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['order_id', 'file'])]
class OrderPhoto extends Model
{
    public function url(): ?string
    {
        return Media::url('orders', $this->file);
    }
}
