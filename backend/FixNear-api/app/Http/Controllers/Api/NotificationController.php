<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    /** GET /notifications -> {unread_count, notifications: [...]} terbaru di atas */
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $rows = AppNotification::where('user_id', $userId)->latest('id')->limit(50)->get();

        return response()->json([
            'unread_count' => AppNotification::where('user_id', $userId)->whereNull('read_at')->count(),
            'notifications' => $rows->map(fn (AppNotification $n) => [
                'id' => $n->id,
                'type' => $n->type,
                'title' => $n->title,
                'body' => $n->body,
                'icon' => $n->icon,
                'order_code' => $n->order_code,
                'unread' => $n->read_at === null,
                'created_at' => $n->created_at->toIso8601String(),
            ])->values(),
        ]);
    }

    /** POST /notifications/read -> tandai semua terbaca */
    public function readAll(Request $request): JsonResponse
    {
        AppNotification::where('user_id', $request->user()->id)->whereNull('read_at')->update(['read_at' => now()]);

        return response()->json(['ok' => true]);
    }

    /** POST /notifications/{id}/read */
    public function read(Request $request, int $id): JsonResponse
    {
        AppNotification::where('user_id', $request->user()->id)->whereKey($id)->whereNull('read_at')->update(['read_at' => now()]);

        return response()->json(['ok' => true]);
    }
}
