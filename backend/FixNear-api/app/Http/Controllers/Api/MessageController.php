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
use Illuminate\Support\Facades\DB;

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

        $clears = DB::table('chat_clears')->where('user_id', $user->id)->pluck('last_message_id', 'other_id');

        $rows = $orders->groupBy(fn (Order $o) => $asTech ? $o->customer_id : $o->technician_id)
            ->map(function ($group) use ($user, $asTech, $lastByOrder, $clears) {
                /** @var Order $latest */
                $latest = $group->first();   // $orders sudah urut id terbaru dulu
                $other = $asTech ? $latest->customer : $latest->technician;
                $cleared = (int) ($clears[$other->id] ?? 0);   // pesan <= id ini sudah dihapus oleh user ini
                $last = $group->map(fn (Order $o) => $lastByOrder->get($o->id))
                    ->filter(fn ($m) => $m && $m->id > $cleared)->sortByDesc('id')->first();

                return [
                    'id' => $other->id,
                    'name' => $other->name,
                    'photo_url' => $other->photoUrl(),
                    'service' => $latest->service->name,
                    'order_code' => $latest->code,
                    'hidden' => $cleared > 0 && $last === null,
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

        $cleared = (int) DB::table('chat_clears')->where('user_id', $user->id)->where('other_id', $userId)->value('last_message_id');
        $query = Message::whereIn('order_id', $orderIds)->where('id', '>', $cleared)->orderBy('id');
        if ($request->filled('after')) {
            $query->where('id', '>', (int) $request->query('after'));
        }
        $messages = $query->limit(200)->get();

        Message::whereIn('order_id', $orderIds)->whereNull('read_at')->where('sender_id', '!=', $user->id)->update(['read_at' => now()]);

        return response()->json(['messages' => $messages->map(fn (Message $m) => $this->present($m, $user))->values()]);
    }

    /** DELETE /chats/{userId} - hapus seluruh percakapan untuk user ini saja; lawan bicara tetap punya riwayatnya. */
    public function destroy(Request $request, int $userId): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $orderIds = $this->pairOrders($user, $userId)->pluck('id');
        if ($orderIds->isEmpty()) {
            abort(404, 'Percakapan tidak ditemukan');
        }

        DB::table('chat_clears')->upsert([[
            'user_id' => $user->id,
            'other_id' => $userId,
            'last_message_id' => (int) Message::whereIn('order_id', $orderIds)->max('id'),
            'created_at' => now(),
            'updated_at' => now(),
        ]], ['user_id', 'other_id'], ['last_message_id', 'updated_at']);

        Message::whereIn('order_id', $orderIds)->whereNull('read_at')->where('sender_id', '!=', $user->id)->update(['read_at' => now()]);

        return response()->json(['deleted' => true]);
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
