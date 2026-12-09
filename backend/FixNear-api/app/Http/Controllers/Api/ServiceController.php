<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ReviewResource;
use App\Http\Resources\ServiceResource;
use App\Models\Review;
use App\Models\Service;
use App\Services\PopularServices;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class ServiceController extends Controller
{
    /** GET /services?q=&category=&sort=popular&limit=&detail=1 */
    public function index(Request $request): JsonResponse
    {
        // Katalog umum: hanya layanan bawaan. Layanan buatan teknisi tampil di profil teknisinya.
        $query = Service::query()->with('category')->whereNull('technician_id')->where('active', true);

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

    /** GET /services/popular - 3 jenis layanan terpopuler dari semua teknisi (lihat PopularServices). */
    public function popular(PopularServices $popular): JsonResponse
    {
        return response()->json(['services' => $popular->groups()->take(3)->values()->map(
            fn ($g) => array_merge((new ServiceResource($g['service']))->resolve(), [
                'rating' => $g['rating'], 'orders' => $g['orders'], 'reviews_count' => $g['reviews'],
            ])
        )->all()]);
    }

    /** GET /services/{slug} -> layanan + includes, packages, dan ulasan terbaru. */
    public function show(string $slug): JsonResponse
    {
        $service = Service::with(['category', 'packages'])->where('slug', $slug)->where('active', true)->first()
            ?? abort(404, 'Layanan tidak ditemukan');

        $reviews = Review::with('customer')
            ->whereHas('order', fn ($o) => $o->where('service_id', $service->id))
            ->latest('id')->limit(5)->get();

        return response()->json(
            (new ServiceResource($service))->resolve() + ['reviews' => ReviewResource::collection($reviews)->resolve()]
        );
    }
}
