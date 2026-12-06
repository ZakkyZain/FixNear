<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\SendMessageRequest;
use App\Models\Message;
use App\Models\Order;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Pesan antara customer dan teknisi. Satu percakapan per pasangan customer-teknisi,
 * mencakup semua pesanan di antara mereka (setelah teknisi ditentukan).
 * Tiap pesan tetap mencatat pesanan terbaru saat dikirim (messages.order_id).
 */
class MessageController extends Controller
{
    /** GET /chats - satu baris per lawan bicara, yang terbaru di atas. */
    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $asTech = $user->isTechnician();

        $orders = $this->eligible($user)
            ->with(['service', 'customer', 'technician'])
            ->withCount(['messages as unread' => fn ($q) => $q->whereNull('read_at')->where('sender_id', '!=', $user->id)])
            ->latest('id')->limit(300)->get();

        $lastByOrder = Message::query()
            ->whereIn('id', Message::selectRaw('MAX(id)')->whereIn('order_id', $orders->pluck('id'))->groupBy('order_id'))
            ->get()->keyBy('order_id');

        $rows = $orders->groupBy(fn (Order $o) => $asTech ? $o->customer_id : $o->technician_id)
            ->map(function ($group) use ($user, $asTech, $lastByOrder) {
                /** @var Order $latest */
                $latest = $group->first();   // $orders sudah urut id terbaru dulu
                $other = $asTech ? $latest->customer : $latest->technician;
                $last = $group->map(fn (Order $o) => $lastByOrder->get($o->id))->filter()->sortByDesc('id')->first();

                return [
                    'id' => $other->id,
                    'name' => $other->name,
                    'photo_url' => $other->photoUrl(),
                    'service' => $latest->service->name,
                    'order_code' => $latest->code,
                    'open' => $group->contains(fn (Order $o) => $o->status->value !== 'cancelled'),
                    'unread' => (int) $group->sum('unread'),
                    'last_message' => $last ? $this->present($last, $user) : null,
                    'sort_at' => ($last?->created_at ?? $latest->created_at)->toIso8601String(),
                ];
            })->sortByDesc('sort_at')->values();

        return response()->json(['chats' => $rows]);
    }

    /** GET /chats/{userId}/messages?after=ID - ambil pesan dan tandai pesan lawan bicara sebagai terbaca. */
    public function messages(Request $request, int $userId): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $orderIds = $this->pairOrders($user, $userId)->pluck('id');
        if ($orderIds->isEmpty()) {
            abort(404, 'Percakapan tidak ditemukan');
        }

        $query = Message::whereIn('order_id', $orderIds)->orderBy('id');
        if ($request->filled('after')) {
            $query->where('id', '>', (int) $request->query('after'));
        }
        $messages = $query->limit(200)->get();

        Message::whereIn('order_id', $orderIds)->whereNull('read_at')->where('sender_id', '!=', $user->id)->update(['read_at' => now()]);

        return response()->json(['messages' => $messages->map(fn (Message $m) => $this->present($m, $user))->values()]);
    }

    /** POST /chats/{userId}/messages  body: {"body": "..."} */
    public function store(SendMessageRequest $request, int $userId): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $pair = $this->pairOrders($user, $userId)->get();
        if ($pair->isEmpty()) {
            abort(404, 'Percakapan tidak ditemukan');
        }

        $order = $pair->sortByDesc('id')->first(fn (Order $o) => $o->status->value !== 'cancelled');
        if ($order === null) {
            abort(409, 'Percakapan sudah ditutup karena pesanan dibatalkan');
        }

        $message = Message::create(['order_id' => $order->id, 'sender_id' => $user->id, 'body' => $request->validated('body')]);

        return response()->json($this->present($message, $user), 201);
    }

    /** Pesanan milik user ini yang sudah punya teknisi (bukan searching). */
    private function eligible(User $user): Builder
    {
        return Order::query()
            ->where($user->isTechnician() ? 'technician_id' : 'customer_id', $user->id)
            ->whereNotNull('technician_id')
            ->where('status', '!=', 'searching');
    }

    /** Pesanan antara user ini dan lawan bicara tertentu. */
    private function pairOrders(User $user, int $otherId): Builder
    {
        return $this->eligible($user)->where($user->isTechnician() ? 'customer_id' : 'technician_id', $otherId);
    }

    private function present(Message $m, User $viewer): array
    {
        return [
            'id' => $m->id,
            'body' => $m->body,
            'mine' => $m->sender_id === $viewer->id,
            'created_at' => $m->created_at->toIso8601String(),
        ];
    }
}
