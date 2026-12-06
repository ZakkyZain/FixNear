<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Promo;
use Illuminate\Http\JsonResponse;

class PromoController extends Controller
{
    /** GET /promos -> {promos: [{id, title, cta_label, service_slug, image_url}]} (hanya yang aktif) */
    public function index(): JsonResponse
    {
        $promos = Promo::where('active', true)->orderBy('sort_order')->orderBy('id')->limit(10)->get()
            ->map(fn (Promo $p) => [
                'id' => $p->id,
                'title' => $p->title,
                'cta_label' => $p->cta_label,
                'service_slug' => $p->service_slug,
                'image_url' => $p->imageUrl(),
            ]);

        return response()->json(['promos' => $promos]);
    }
}
