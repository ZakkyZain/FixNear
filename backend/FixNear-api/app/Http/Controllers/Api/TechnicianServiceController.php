<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\TechnicianServiceRequest;
use App\Http\Resources\ServiceResource;
use App\Models\Category;
use App\Models\Service;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

/** Layanan dan harga yang ditawarkan sendiri oleh teknisi (kategori mengikuti keahlian teknisi). */
class TechnicianServiceController extends Controller
{
    /** GET /technicians/{id}/services - layanan aktif satu teknisi (publik untuk pelanggan). */
    public function forTechnician(int $id): JsonResponse
    {
        $services = Service::with(['category', 'packages'])
            ->where('technician_id', $id)->where('active', true)->orderBy('id')->get();

        return response()->json(['services' => ServiceResource::collection($services)]);
    }

    /** GET /my-services */
    public function index(Request $request): JsonResponse
    {
        return $this->forTechnician($request->user()->id);
    }

    /** POST /my-services */
    public function store(TechnicianServiceRequest $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $categoryId = Category::where('name', $user->technicianProfile->category)->value('id')
            ?? abort(422, 'Kategori keahlian belum diatur');
        $d = $request->validated();

        $service = Service::create([
            'slug' => Str::limit(Str::slug($d['name']), 60, '').'-'.Str::lower(Str::random(6)),
            'category_id' => $categoryId,
            'technician_id' => $user->id,
            'name' => $d['name'],
            'tab' => 'Layanan teknisi',
            'price' => $d['price'],
            'minutes' => $d['minutes'] ?? 60,
            'rating' => 0,
            'orders_count' => 0,
            'warranty_days' => 14,
            'description' => $d['description'] ?? '',
            'includes' => [],
        ]);
        $service->packages()->create(['label' => 'Standar', 'note' => 'Pengerjaan sesuai kesepakatan', 'add_on' => 0, 'sort_order' => 1]);

        return response()->json((new ServiceResource($service->load(['category', 'packages'])))->resolve(), 201);
    }

    /** PUT /my-services/{slug} */
    public function update(TechnicianServiceRequest $request, string $slug): JsonResponse
    {
        $service = $this->mine($request, $slug);
        $d = $request->validated();
        $service->update([
            'name' => $d['name'],
            'price' => $d['price'],
            'minutes' => $d['minutes'] ?? $service->minutes,
            'description' => $d['description'] ?? '',
        ]);

        return response()->json((new ServiceResource($service->load(['category', 'packages'])))->resolve());
    }

    /** DELETE /my-services/{slug} - disembunyikan (bukan dihapus) supaya riwayat pesanan tetap utuh. */
    public function destroy(Request $request, string $slug): JsonResponse
    {
        $this->mine($request, $slug)->update(['active' => false]);

        return response()->json(['message' => 'Layanan dihapus']);
    }

    private function mine(Request $request, string $slug): Service
    {
        return Service::where('slug', $slug)->where('technician_id', $request->user()->id)->where('active', true)->first()
            ?? abort(404, 'Layanan tidak ditemukan');
    }
}
