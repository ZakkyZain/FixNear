<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ReviewResource;
use App\Http\Resources\TechnicianResource;
use App\Models\Review;
use App\Models\Service;
use App\Services\TechnicianFinder;
use App\Support\Geo;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class TechnicianController extends Controller
{
    public function __construct(private TechnicianFinder $finder) {}

    /** GET /technicians/nearby?lat=&lng=&service=<slug>|category=<nama>&radius_km= */
    public function nearby(Request $request): JsonResponse
    {
        $data = $request->validate([
            'lat' => ['required', 'numeric', 'between:-90,90'],
            'lng' => ['required', 'numeric', 'between:-180,180'],
            'radius_km' => ['nullable', 'numeric'],
        ], [
            'lat.required' => 'Lokasi wajib diisi',
            'lng.required' => 'Lokasi wajib diisi',
        ]);

        $category = null;
        if (filled($request->query('service'))) {
            $category = Service::with('category')->where('slug', $request->query('service'))->first()?->category->name
                ?? abort(404, 'Layanan tidak ditemukan');
        } elseif (filled($request->query('category'))) {
            $category = (string) $request->query('category');
        }
        $radius = max(1, min(100, (float) ($data['radius_km'] ?? config('fixnear.match_radius_km'))));

        $list = $this->finder->near((float) $data['lat'], (float) $data['lng'], $category, $radius)
            ->map(function (array $row) {
                $row['user']->setAttribute('km', $row['km']);

                return $row['user'];
            });

        return response()->json(['technicians' => TechnicianResource::collection($list)]);
    }

    /** GET /technicians/{id}?lat=&lng= */
    public function show(Request $request, int $id): JsonResponse
    {
        $tech = $this->finder->find($id) ?? abort(404, 'Teknisi tidak ditemukan');

        if (is_numeric($request->query('lat')) && is_numeric($request->query('lng'))) {
            $tech->setAttribute('km', Geo::distanceKm(
                (float) $request->query('lat'), (float) $request->query('lng'),
                $tech->technicianProfile->latitude, $tech->technicianProfile->longitude,
            ));
        }
        $reviews = Review::with('customer')->where('technician_id', $id)->latest('id')->limit(10)->get();

        return response()->json(
            (new TechnicianResource($tech))->resolve($request)
            + ['description' => $tech->technicianProfile->description]
            + ['reviews' => ReviewResource::collection($reviews)->resolve()]
        );
    }
}
