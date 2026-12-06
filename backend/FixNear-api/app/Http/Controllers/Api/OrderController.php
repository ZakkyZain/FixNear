<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CancelOrderRequest;
use App\Http\Requests\RescheduleOrderRequest;
use App\Http\Requests\StoreOrderRequest;
use App\Http\Requests\UploadOrderPhotosRequest;
use App\Http\Resources\OrderResource;
use App\Enums\OrderStatus;
use App\Models\Order;
use App\Models\User;
use App\Services\OrderService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class OrderController extends Controller
{
    public function __construct(private OrderService $orders) {}

    /** POST /orders */
    public function store(StoreOrderRequest $request): JsonResponse
    {
        $order = $this->orders->create($request->user(), $request->validated());

        return $this->respond($request->user(), $order->code, 201);
    }

    /** GET /orders?scope=active|history */
    public function index(Request $request): JsonResponse
    {
        $query = Order::query()->forDisplay()->with('photos')
            ->where('customer_id', $request->user()->id);

        $scope = $request->query('scope');
        if ($scope === 'active') {
            $query->whereIn('status', array_map(fn ($s) => $s->value, OrderStatus::active()));
        } elseif ($scope === 'history') {
            $query->whereIn('status', array_map(fn ($s) => $s->value, OrderStatus::finished()));
        }

        return response()->json(['orders' => OrderResource::collection($query->latest('id')->limit(100)->get())]);
    }

    /** GET /orders/{code} - customer pemilik atau teknisi yang ditugaskan. */
    public function show(Request $request, string $code): JsonResponse
    {
        return $this->respond($request->user(), $code);
    }

    /** POST /orders/{code}/cancel */
    public function cancel(CancelOrderRequest $request, string $code): JsonResponse
    {
        $order = $this->ownOrder($request->user(), $code);
        if (! $this->orders->cancel($order, $request->validated('reason'))) {
            abort(409, 'Pesanan tidak bisa dibatalkan pada status ini');
        }

        return $this->respond($request->user(), $code);
    }

    /** POST /orders/{code}/reschedule */
    public function reschedule(RescheduleOrderRequest $request, string $code): JsonResponse
    {
        $order = $this->ownOrder($request->user(), $code);
        $when = Carbon::createFromFormat('Y-m-d H:i', $request->validated('scheduled_at'));

        if (! $this->orders->reschedule($order, $when)) {
            abort(409, 'Jadwal hanya bisa diubah sebelum teknisi berangkat');
        }

        return $this->respond($request->user(), $code);
    }

    /** POST /orders/{code}/photos (multipart: photos[]) */
    public function photos(UploadOrderPhotosRequest $request, string $code): JsonResponse
    {
        $order = $this->ownOrder($request->user(), $code);
        if (! $order->status->isActive()) {
            abort(409, 'Foto tidak bisa ditambah ke pesanan yang sudah selesai');
        }

        $files = $request->file('photos');
        $max = (int) config('fixnear.order_photo_max');
        if ($order->photos()->count() + count($files) > $max) {
            abort(422, "Maksimal {$max} foto per pesanan");
        }
        $this->orders->addPhotos($order, $files);

        return $this->respond($request->user(), $code, 201);
    }

    /** Pesanan milik customer ini; selain itu 404 (bukan 403) agar kode pesanan tidak bisa ditebak. */
    private function ownOrder(User $user, string $code): Order
    {
        return Order::where('code', $code)->where('customer_id', $user->id)->first()
            ?? abort(404, 'Pesanan tidak ditemukan');
    }

    private function respond(User $user, string $code, int $status = 200): JsonResponse
    {
        $order = Order::query()->forDisplay()->with('photos')
            ->where('code', $code)
            ->where(fn ($q) => $q->where('customer_id', $user->id)->orWhere('technician_id', $user->id))
            ->first() ?? abort(404, 'Pesanan tidak ditemukan');

        return (new OrderResource($order))->response()->setStatusCode($status);
    }
}
