<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\WithdrawRequest;
use App\Models\User;
use App\Models\WalletTransaction;
use App\Services\NotificationService;
use App\Services\WalletService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class WalletController extends Controller
{
    public function __construct(private WalletService $wallet) {}

    /** GET /wallet -> saldo, total pemasukan/penarikan, dan 30 transaksi terakhir. */
    public function show(Request $request): JsonResponse
    {
        return response()->json($this->summary($request->user()));
    }

    /** POST /wallet/withdraw  body: {amount, bank, account_number, account_name} */
    public function withdraw(WithdrawRequest $request, NotificationService $notifications): JsonResponse
    {
        /** @var User $tech */
        $tech = $request->user();
        $v = $request->validated();
        $tx = $this->wallet->withdraw($tech, (int) $v['amount'], $v['bank'], $v['account_number'], $v['account_name']);

        $notifications->send($tech->id, 'Penarikan berhasil', 'Rp '.number_format($tx->amount, 0, ',', '.')." dikirim ke {$tx->bank}.", 'notifications', 'Pesanan');

        return response()->json($this->summary($tech) + ['withdrawal' => $this->row($tx)], 201);
    }

    private function summary(User $tech): array
    {
        $sum = fn (string $type) => (int) WalletTransaction::where('user_id', $tech->id)->where('type', $type)->sum('amount');
        $rows = WalletTransaction::with('order:id,code')->where('user_id', $tech->id)->latest('id')->limit(30)->get();

        return [
            'balance' => $this->wallet->balance($tech),
            'earned' => $sum(WalletTransaction::EARNING),
            'withdrawn' => $sum(WalletTransaction::WITHDRAWAL),
            'min_withdraw' => (int) config('fixnear.min_withdraw'),
            'banks' => config('fixnear.banks'),
            'transactions' => $rows->map(fn (WalletTransaction $t) => $this->row($t))->values(),
        ];
    }

    private function row(WalletTransaction $t): array
    {
        return [
            'id' => $t->id,
            'type' => $t->type,
            'amount' => $t->amount,
            'note' => $t->note,
            'bank' => $t->bank,
            'account_masked' => $t->account_number ? '•••• '.substr($t->account_number, -4) : null,
            'order_code' => $t->order?->code,
            'created_at' => $t->created_at?->format('Y-m-d H:i:s'),
        ];
    }
}
