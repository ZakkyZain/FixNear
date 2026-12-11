<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Voucher;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class VoucherController extends Controller
{
    /** GET /vouchers -> voucher yang masih berlaku, dengan tanda "used" bila sudah dipakai pelanggan ini. */
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $rows = Voucher::where('active', true)
            ->where(fn ($q) => $q->whereNull('expires_at')->orWhere('expires_at', '>', now()))
            ->orderByDesc('discount')->get();

        return response()->json(['vouchers' => $rows->map(fn (Voucher $v) => [
            'code' => $v->code,
            'title' => $v->title,
            'description' => $v->description,
            'discount' => $v->discount,
            'min_subtotal' => $v->min_subtotal,
            'expires_at' => $v->expires_at?->toDateString(),
            'used' => $v->usedBy($user),
        ])->values()]);
    }

    /** POST /vouchers/check  body: {code, subtotal} -> {code, discount} atau 422 dengan alasan. */
    public function check(Request $request): JsonResponse
    {
        $data = $request->validate([
            'code' => ['required', 'string', 'max:30'],
            'subtotal' => ['required', 'integer', 'min:0'],
        ], ['code.required' => 'Masukkan kode voucher']);

        $voucher = Voucher::where('code', strtoupper(trim($data['code'])))->first();
        $problem = $voucher ? $voucher->problemFor($request->user(), (int) $data['subtotal']) : 'Kode voucher tidak berlaku';
        if ($problem) {
            abort(422, $problem);
        }

        return response()->json(['code' => $voucher->code, 'discount' => $voucher->discount, 'title' => $voucher->title]);
    }
}
