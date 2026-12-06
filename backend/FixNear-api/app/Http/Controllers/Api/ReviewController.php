<?php

namespace App\Http\Controllers\Api;

use App\Enums\OrderStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\StoreReviewRequest;
use App\Http\Resources\ReviewResource;
use App\Models\Order;
use App\Models\Review;
use App\Models\User;
use App\Services\NotificationService;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ReviewController extends Controller
{
    /** POST /orders/{code}/review  (customer pemilik, pesanan selesai, satu ulasan per pesanan) */
    public function store(StoreReviewRequest $request, string $code, NotificationService $notifications): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $order = Order::where('code', $code)->where('customer_id', $user->id)->first()
            ?? abort(404, 'Pesanan tidak ditemukan');

        if ($order->status !== OrderStatus::Done || $order->technician_id === null) {
            abort(409, 'Ulasan hanya bisa diberikan setelah pesanan selesai');
        }
        if (Review::where('order_id', $order->id)->exists()) {
            abort(409, 'Pesanan ini sudah diulas');
        }

        try {
            $review = Review::create([
                'order_id' => $order->id,
                'customer_id' => $user->id,
                'technician_id' => $order->technician_id,
                'rating' => (int) $request->validated('rating'),
                'comment' => (string) ($request->validated('comment') ?? ''),
            ]);
        } catch (UniqueConstraintViolationException) {
            abort(409, 'Pesanan ini sudah diulas');
        }

        $review->forceFill([
            'anonymous' => (bool) $request->validated('anonymous', false),
            'tags' => $request->validated('tags') ?: null,
        ])->save();

        $notifications->reviewed($order, $review->rating);

        return response()->json((new ReviewResource($review->load('customer')))->resolve(), 201);
    }

    /** GET /reviews/mine  (teknisi) -> ulasan yang diterima, terbaru di atas */
    public function mine(Request $request): JsonResponse
    {
        /** @var User $tech */
        $tech = $request->user();
        $rows = Review::with(['customer', 'order.service'])->where('technician_id', $tech->id)
            ->latest('id')->limit(50)->get();
        $avg = $tech->reviewsReceived()->avg('rating');

        return response()->json([
            'rating' => $avg === null ? null : round((float) $avg, 1),
            'reviews_count' => $tech->reviewsReceived()->count(),
            'reviews' => $rows->map(fn (Review $r) => (new ReviewResource($r))->resolve() + [
                'service' => $r->order->service->name,
                'created_at' => $r->created_at->toIso8601String(),
            ])->values(),
        ]);
    }
}
