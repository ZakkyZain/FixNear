<?php

namespace App\Services;

use App\Models\Review;
use App\Models\Service;
use Illuminate\Support\Collection;
use Illuminate\Support\Str;

/**
 * Peringkat layanan teknisi. Layanan bernama sama digabung: pesanan dijumlahkan, rating dari ulasan
 * pesanan layanan itu. Skor = pesanan x rating (dihaluskan, 1 ulasan 5 bintang tidak langsung menang).
 * Tiap grup diwakili teknisi terbaik: online dulu, lalu rating, lalu jumlah pesanan.
 */
class PopularServices
{
    /** Kunci grup untuk sebuah nama layanan. */
    public static function key(string $name): string
    {
        return Str::lower(trim($name));
    }

    /**
     * @return Collection<string, array{service: Service, orders: int, reviews: int, rating: float, score: float, smooth: float}>
     *                    Urut dari skor tertinggi, kuncinya self::key(nama layanan).
     */
    public function groups(): Collection
    {
        $all = Service::with(['category', 'technician.technicianProfile'])
            ->whereNotNull('technician_id')->where('active', true)
            ->whereHas('technician', fn ($q) => $q->where('status', 'active')->whereHas('technicianProfile'))
            ->get();

        $reviews = Review::join('orders', 'orders.id', '=', 'reviews.order_id')
            ->whereIn('orders.service_id', $all->pluck('id'))->groupBy('orders.service_id')
            ->selectRaw('orders.service_id as sid, COUNT(*) as c, SUM(reviews.rating) as total')
            ->get()->keyBy('sid');

        // Rating dihaluskan: seolah ada 5 ulasan bernilai 4,0 di awal.
        $smooth = fn (float $sum, int $n): float => ($sum + 4.0 * 5) / ($n + 5);
        $of = fn ($s) => $smooth((float) ($reviews[$s->id]->total ?? 0), (int) ($reviews[$s->id]->c ?? 0));

        return $all->groupBy(fn (Service $s) => self::key($s->name))->map(function ($items) use ($reviews, $smooth, $of) {
            $n = $items->sum(fn ($s) => (int) ($reviews[$s->id]->c ?? 0));
            $sum = $items->sum(fn ($s) => (float) ($reviews[$s->id]->total ?? 0));
            $orders = (int) $items->sum('orders_count');

            $best = $items->sortBy([
                fn ($a, $b) => (int) $b->technician->technicianProfile->online <=> (int) $a->technician->technicianProfile->online,
                fn ($a, $b) => $of($b) <=> $of($a),
                fn ($a, $b) => $b->orders_count <=> $a->orders_count,
                fn ($a, $b) => $a->id <=> $b->id,
            ])->first();

            return ['service' => $best, 'orders' => $orders, 'reviews' => $n,
                'rating' => $n > 0 ? round($sum / $n, 1) : 0.0, 'score' => $orders * $smooth($sum, $n) / 5, 'smooth' => $smooth($sum, $n)];
        })->sortBy([['score', 'desc'], ['smooth', 'desc']]);
    }
}
