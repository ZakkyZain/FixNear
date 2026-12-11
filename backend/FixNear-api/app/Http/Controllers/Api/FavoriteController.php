<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\TechnicianResource;
use App\Models\User;
use App\Services\TechnicianFinder;
use App\Support\Geo;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FavoriteController extends Controller
{
    public function __construct(private TechnicianFinder $finder) {}

    /** GET /favorites -> {ids, technicians} (terbaru dulu; teknisi yang sudah tidak aktif dilewati). */
    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $ids = $user->favoriteTechnicians()->orderByDesc('favorite_technicians.id')->pluck('users.id')->values();
        $techs = $ids->map(fn ($id) => $this->finder->find((int) $id))->filter()->values();

        // Jarak dari lokasi tersimpan pelanggan (bila ada), supaya profil yang dibuka dari favorit menampilkan jarak.
        if ($user->latitude !== null && $user->longitude !== null) {
            $techs->each(fn (User $t) => $t->setAttribute('km', Geo::distanceKm(
                (float) $user->latitude, (float) $user->longitude,
                $t->technicianProfile->latitude, $t->technicianProfile->longitude,
            )));
        }

        return response()->json([
            'ids' => $techs->pluck('id')->values(),
            'technicians' => TechnicianResource::collection($techs),
        ]);
    }

    /** POST /favorites/{id} - aman dipanggil berulang. */
    public function store(Request $request, int $id): JsonResponse
    {
        $this->finder->find($id) ?? abort(404, 'Teknisi tidak ditemukan');
        $request->user()->favoriteTechnicians()->syncWithoutDetaching([$id]);

        return response()->json(['id' => $id, 'favorite' => true], 201);
    }

    /** DELETE /favorites/{id} */
    public function destroy(Request $request, int $id): JsonResponse
    {
        $request->user()->favoriteTechnicians()->detach($id);

        return response()->json(['id' => $id, 'favorite' => false]);
    }
}
