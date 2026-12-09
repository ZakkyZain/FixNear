<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\Message;
use App\Models\Order;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * GET /sync - sidik jari ringan atas data yang bisa berubah (pesanan, pesan, notifikasi).
 * Aplikasi memanggil ini tiap beberapa detik dan baru mengambil data lengkap bila nilainya berubah,
 * jadi polling cepat tidak membebani server.
 */
class SyncController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $user = $request->user();

        $mine = Order::query()->where($user->isTechnician() ? 'technician_id' : 'customer_id', $user->id);
        // 50 pesanan terbaru dengan statusnya: perubahan status dalam detik yang sama tetap terdeteksi.
        $parts = (clone $mine)->latest('id')->limit(50)->get(['id', 'status', 'updated_at'])
            ->map(fn ($o) => "{$o->id}:{$o->status->value}:{$o->updated_at}")->all();

        if ($user->isTechnician()) {
            // Order yang masih mencari teknisi (calon job masuk).
            $open = Order::where('status', 'searching')->selectRaw('COUNT(*) c, MAX(id) i')->first();
            $parts[] = $open->c;
            $parts[] = $open->i;
        }

        $msg = Message::whereIn('order_id', (clone $mine)->select('id'))
            ->selectRaw('MAX(id) i, SUM(CASE WHEN read_at IS NULL AND sender_id != ? THEN 1 ELSE 0 END) u', [$user->id])
            ->first();
        $parts[] = $msg->i;
        $parts[] = $msg->u;

        $note = AppNotification::where('user_id', $user->id)
            ->selectRaw('MAX(id) i, SUM(CASE WHEN read_at IS NULL THEN 1 ELSE 0 END) u')->first();
        $parts[] = $note->i;
        $parts[] = $note->u;

        return response()->json(['v' => md5(implode('|', array_map('strval', $parts)))]);
    }
}
