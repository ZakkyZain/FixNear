<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ReviewResource;
use App\Http\Resources\ServiceResource;
use App\Models\Review;
use App\Models\Service;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ServiceController extends Controller
{
    /** GET /services?q=&category=&sort=popular&limit=&detail=1 */
    public function index(Request $request): JsonResponse
    {
        $query = Service::query()->with('category');

        if (($q = trim((string) $request->query('q', ''))) !== '') {
            $like = '%'.addcslashes($q, '%_\\').'%';
            $query->where(fn ($w) => $w->where('services.name', 'like', $like)
                ->orWhere('tab', 'like', $like)
                ->orWhereHas('category', fn ($c) => $c->where('name', 'like', $like)));
        }
        if (($cat = trim((string) $request->query('category', ''))) !== '') {
            $query->whereHas('category', fn ($c) => $c->where('name', $cat));
        }
        if ($request->query('sort') === 'popular') {
            $query->orderByDesc('orders_count');
        }
        $query->orderBy('id');

        // detail=1: sertakan includes dan packages supaya aplikasi cukup satu permintaan.
        if ($request->boolean('detail')) {
            $query->with('packages');
        }
        $limit = max(1, min(50, (int) $request->query('limit', 50)));

        return response()->json(['services' => ServiceResource::collection($query->limit($limit)->get())]);
    }

    /** GET /services/{slug} -> layanan + includes, packages, dan ulasan terbaru. */
    public function show(string $slug): JsonResponse
    {
        $service = Service::with(['category', 'packages'])->where('slug', $slug)->first()
            ?? abort(404, 'Layanan tidak ditemukan');

        $reviews = Review::with('customer')
            ->whereHas('order', fn ($o) => $o->where('service_id', $service->id))
            ->latest('id')->limit(5)->get();

        return response()->json(
            (new ServiceResource($service))->resolve() + ['reviews' => ReviewResource::collection($reviews)->resolve()]
        );
    }
}
