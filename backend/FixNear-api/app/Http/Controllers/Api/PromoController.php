<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Promo;
use App\Models\Service;
use App\Services\PopularServices;
use Illuminate\Http\JsonResponse;

class PromoController extends Controller
{
    /**
     * GET /promos -> {promos: [{id, title, cta_label, service_slug, technician_id, image_url}]} (hanya yang aktif).
     * Promo menunjuk layanan katalog; bila ada teknisi yang menawarkan layanan bernama sama, banner membuka
     * layanan teknisi terbaik itu (service_slug dan technician_id diganti). Tanpa teknisi: tetap layanan katalog.
     */
    public function index(PopularServices $popular): JsonResponse
    {
        $promos = Promo::where('active', true)->orderBy('sort_order')->orderBy('id')->limit(10)->get();
        $groups = $popular->groups();
        $catalog = Service::whereIn('slug', $promos->pluck('service_slug')->filter())->get()->keyBy('slug');

        return response()->json(['promos' => $promos->map(function (Promo $p) use ($groups, $catalog) {
            $slug = $p->service_slug;
            $techId = null;
            if ($slug && ($base = $catalog[$slug] ?? null) && ($best = $groups[PopularServices::key($base->name)]['service'] ?? null)) {
                $slug = $best->slug;
                $techId = $best->technician_id;
            }

            return [
                'id' => $p->id,
                'title' => $p->title,
                'cta_label' => $p->cta_label,
                'service_slug' => $slug,
                'technician_id' => $techId,
                'image_url' => $p->imageUrl(),
            ];
        })->values()]);
    }
}
