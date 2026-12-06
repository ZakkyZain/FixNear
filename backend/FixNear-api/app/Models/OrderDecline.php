<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['order_id', 'technician_id'])]
class OrderDecline extends Model
{
    public $timestamps = false;

    public $incrementing = false;

    protected $primaryKey = null;
}
