<?php

namespace App\Services;

use App\Enums\OrderStatus;
use App\Models\Order;
use App\Models\Service;
use Carbon\CarbonInterface;
use Illuminate\Support\Collection;

/**
 * Jam kerja teknisi. Satu teknisi boleh menerima banyak pesanan selama jamnya tidak bertabrakan.
 * Pesanan memakan waktu dari mulai sampai selesai (estimasi layanan x jumlah unit, ditambah waktu
 * perjalanan untuk pesanan "secepatnya"), dan antar pesanan harus ada jeda `schedule_gap_minutes`.
 * Hanya pesanan yang sudah diterima yang mengunci jam; pesanan yang masih menunggu jawaban tidak.
 */
class ScheduleService
{
    private const ACTIVE = [OrderStatus::Scheduled, OrderStatus::OnTheWay, OrderStatus::Working];

    public function gap(): int
    {
        return (int) config('fixnear.schedule_gap_minutes');
    }

    /** Lama pengerjaan dalam menit. */
    public function duration(Service $service, int $units): int
    {
        return max(15, (int) $service->minutes) * max(1, $units);
    }

    /**
     * Jam yang dipakai sebuah pesanan yang sudah diterima: [mulai, selesai].
     *
     * @return array{0: CarbonInterface, 1: CarbonInterface}
     */
    public function window(Order $order): array
    {
        $order->loadMissing('service');
        $start = $order->asap ? $order->created_at : $order->scheduled_at;
        $travel = $order->asap ? (int) $order->eta_minutes : 0;
        $end = $start->copy()->addMinutes($travel + $this->duration($order->service, (int) $order->units));
        // Pekerjaan yang sedang berjalan tetap memakai waktu sampai selesai, walau melebihi estimasi.
        if (in_array($order->status, [OrderStatus::OnTheWay, OrderStatus::Working], true) && $end->isPast()) {
            $end = now();
        }

        return [$start, $end];
    }

    /** Pesanan teknisi (yang sudah diterima) yang bertabrakan dengan [start, end], atau null bila jamnya kosong. */
    public function conflict(int $techId, CarbonInterface $start, CarbonInterface $end, ?int $ignoreOrderId = null): ?Order
    {
        $gap = $this->gap();

        return $this->accepted($techId, $ignoreOrderId)->first(function (Order $o) use ($start, $end, $gap) {
            [$s, $e] = $this->window($o);

            return $start < $e->copy()->addMinutes($gap) && $s < $end->copy()->addMinutes($gap);
        });
    }

    /**
     * Jam terisi teknisi yang belum lewat dan masih dalam 8 hari ke depan.
     *
     * @return Collection<int, array{0: CarbonInterface, 1: CarbonInterface}>
     */
    public function busy(int $techId, ?int $ignoreOrderId = null): Collection
    {
        $limit = now()->addDays(8);

        return $this->accepted($techId, $ignoreOrderId)->map(fn (Order $o) => $this->window($o))
            ->filter(fn (array $w) => $w[1]->isFuture() && $w[0] < $limit)
            ->sortBy(fn (array $w) => $w[0]->timestamp)->values();
    }

    /** "FN-0012 pukul 10.00–11.30" (dengan tanggal bila bukan hari ini). */
    public function describe(Order $order): string
    {
        [$s, $e] = $this->window($order);

        return "{$order->code} pukul ".($s->isToday() ? '' : $s->format('d/m').' ').$s->format('H.i').'–'.$e->format('H.i');
    }

    /** @return Collection<int, Order> */
    private function accepted(int $techId, ?int $ignoreOrderId = null): Collection
    {
        return Order::with('service')->where('technician_id', $techId)
            ->whereIn('status', array_map(fn (OrderStatus $s) => $s->value, self::ACTIVE))
            ->when($ignoreOrderId, fn ($q) => $q->whereKeyNot($ignoreOrderId))
            ->get();
    }
}
