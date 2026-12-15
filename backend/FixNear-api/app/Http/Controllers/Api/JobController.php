<?php

namespace App\Http\Controllers\Api;

use App\Enums\OrderStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\UpdateJobStatusRequest;
use App\Http\Resources\JobResource;
use App\Models\Order;
use App\Models\User;
use App\Services\JobService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class JobController extends Controller
{
    public function __construct(private JobService $jobs) {}

    /** GET /jobs?scope=incoming|active|history */
    public function index(Request $request): JsonResponse
    {
        /** @var User $tech */
        $tech = $request->user();
        $scope = $request->query('scope', 'active');

        if ($scope === 'incoming') {
            // Teknisi offline tidak menerima job baru.
            $rows = $tech->technicianProfile->online ? $this->jobs->incoming($tech) : collect();
        } elseif ($scope === 'active') {
            $rows = Order::query()->forDisplay()->where('technician_id', $tech->id)
                ->whereIn('status', ['scheduled', 'on_the_way', 'working'])
                ->orderByDesc('asap')->orderBy('scheduled_at')->orderBy('id')->limit(100)->get();
        } elseif ($scope === 'history') {
            $rows = Order::query()->forDisplay()->where('technician_id', $tech->id)
                ->whereIn('status', ['done', 'cancelled'])->latest('id')->limit(100)->get();
        } else {
            abort(422, 'scope harus incoming, active, atau history');
        }

        return response()->json(['jobs' => JobResource::collection($rows)]);
    }

    /** GET /jobs/{code} */
    public function show(Request $request, string $code): JsonResponse
    {
        return $this->respond($request->user(), $code);
    }

    /** POST /jobs/{code}/accept */
    public function accept(Request $request, string $code): JsonResponse
    {
        $tech = $request->user();
        if (! $tech->technicianProfile->online) {
            abort(409, 'Aktifkan status online untuk menerima pekerjaan');
        }
        $this->jobs->accept($tech, $this->find($tech, $code));

        return $this->respond($tech, $code);
    }

    /** POST /jobs/{code}/decline */
    public function decline(Request $request, string $code): JsonResponse
    {
        $tech = $request->user();
        $this->jobs->decline($tech, $this->find($tech, $code));

        return response()->json(['code' => $code, 'declined' => true]);
    }

    /** POST /jobs/{code}/status  body: {"status": "on_the_way"|"working"|"done"} */
    public function status(UpdateJobStatusRequest $request, string $code): JsonResponse
    {
        $tech = $request->user();
        $this->jobs->advance($tech, $this->find($tech, $code), $request->validated('status'));

        return $this->respond($tech, $code);
    }

    /** POST /jobs/{code}/warranty  body: status = disetujui | selesai */
    public function warranty(Request $request, string $code): JsonResponse
    {
        $tech = $request->user();
        $order = $this->find($tech, $code);
        abort_unless($order->technician_id === $tech->id, 404, 'Pekerjaan tidak ditemukan');
        $status = $request->validate(['status' => ['required', 'in:disetujui,selesai']])['status'];
        $this->jobs->updateWarranty($order, $status);

        return $this->respond($tech, $code);
    }

    /** GET /jobs/earnings */
    public function earnings(Request $request): JsonResponse
    {
        $tech = $request->user();
        $recent = Order::query()->forDisplay()->where('technician_id', $tech->id)
            ->where('status', OrderStatus::Done->value)
            ->orderByDesc('completed_at')->orderByDesc('id')->limit(20)->get();

        return response()->json($this->jobs->earnings($tech) + [
            'online' => $tech->technicianProfile->online,
            'incoming_count' => $tech->technicianProfile->online ? $this->jobs->incoming($tech)->count() : 0,
            'recent' => JobResource::collection($recent)->resolve(),
        ]);
    }

    private function find(User $tech, string $code): Order
    {
        return $this->jobs->find($code, $tech) ?? abort(404, 'Pekerjaan tidak ditemukan');
    }

    private function respond(User $tech, string $code): JsonResponse
    {
        return (new JobResource($this->find($tech, $code)))->response();
    }
}
