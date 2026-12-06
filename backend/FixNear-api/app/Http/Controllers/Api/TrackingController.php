<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\UpdateLocationRequest;
use App\Models\Order;
use App\Models\User;
use App\Services\JobService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class TrackingController extends Controller
{
    public function __construct(private JobService $jobs) {}

    /** GET /orders/{code}/tracking - customer pemilik atau teknisi yang ditugaskan. */
    public function show(Request $request, string $code): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $order = Order::query()->with('technician.technicianProfile')
            ->where('code', $code)
            ->where(fn ($q) => $q->where('customer_id', $user->id)->orWhere('technician_id', $user->id))
            ->first() ?? abort(404, 'Pesanan tidak ditemukan');

        $p = $order->technician?->technicianProfile;
        // GPS hanya dianggap live selama teknisi menuju lokasi atau mengerjakan; sebelumnya pakai alamat usaha.
        $travelling = in_array($order->status->value, ['on_the_way', 'working'], true);
        $live = $travelling && $p && $p->current_latitude !== null && $p->current_longitude !== null && $p->location_updated_at !== null;

        // Sebelum teknisi mengirim GPS, pakai lokasi tersimpan di profilnya (titik awal perkiraan).
        $technician = null;
        if ($p) {
            $technician = [
                'latitude' => $live ? $p->current_latitude : $p->latitude,
                'longitude' => $live ? $p->current_longitude : $p->longitude,
                'live' => $live,
                'updated_at' => $live ? $p->location_updated_at->toIso8601String() : null,
            ];
        }

        return response()->json([
            'code' => $order->code,
            'status' => $order->status->value,
            'eta_minutes' => $order->eta_minutes,
            'destination' => [
                'text' => $order->address,
                'latitude' => $order->latitude,
                'longitude' => $order->longitude,
            ],
            'technician' => $technician,
        ]);
    }

    /** POST /jobs/{code}/location - teknisi mengirim posisi GPS terbarunya. */
    public function update(UpdateLocationRequest $request, string $code): JsonResponse
    {
        /** @var User $tech */
        $tech = $request->user();
        $order = Order::where('code', $code)->where('technician_id', $tech->id)->first()
            ?? abort(404, 'Pekerjaan tidak ditemukan');

        $this->jobs->updateLocation($tech, $order, (float) $request->validated('latitude'), (float) $request->validated('longitude'));

        return response()->json(['ok' => true]);
    }
}
