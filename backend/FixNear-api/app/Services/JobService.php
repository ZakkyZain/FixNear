<?php

namespace App\Services;

use App\Enums\OrderStatus;
use App\Models\Message;
use App\Models\Order;
use App\Models\Service;
use App\Models\User;
use App\Support\Geo;
use App\Support\ScheduleLabel;
use Illuminate\Support\Str;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

class JobService
{
    /** status tujuan => status asal yang diizinkan */
    private const TRANSITIONS = [
        'on_the_way' => 'scheduled',
        'working' => 'on_the_way',
        'done' => 'working',
    ];

    public function __construct(
        private TechnicianFinder $finder,
        private NotificationService $notifications,
        private WalletService $wallet,
        private ScheduleService $schedule,
    ) {}

    /**
     * Order "searching" yang boleh dilihat teknisi: ditugaskan kepadanya, atau belum ada teknisi,
     * sekategori, dalam radius, dan belum pernah ditolaknya.
     *
     * @return Collection<int, Order>
     */
    public function incoming(User $tech): Collection
    {
        $p = $tech->technicianProfile;

        return Order::query()->forDisplay()
            ->where('status', OrderStatus::Searching->value)
            ->whereHas('service.category', fn ($q) => $q->where('name', $p->category))
            ->where(fn ($q) => $q->where('technician_id', $tech->id)->orWhereNull('technician_id'))
            ->whereDoesntHave('declines', fn ($q) => $q->where('technician_id', $tech->id))
            ->latest('id')->limit(100)->get()
            ->filter(fn (Order $o) => $o->technician_id === $tech->id
                || $this->distanceKm($tech, $o) <= (float) config('fixnear.match_radius_km'))
            ->values();
    }

    /** Order milik teknisi ini, atau order masuk yang memang boleh dia lihat. Selain itu null. */
    public function find(string $code, User $tech): ?Order
    {
        $order = Order::query()->forDisplay()->with('photos')->where('code', $code)->first();
        if (! $order) {
            return null;
        }
        if ($order->technician_id === $tech->id) {
            return $order;
        }
        if ($order->status === OrderStatus::Searching && $order->technician_id === null
            && $this->incoming($tech)->contains('id', $order->id)) {
            return $order;
        }

        return null;
    }

    public function distanceKm(User $tech, Order $order): float
    {
        $p = $tech->technicianProfile;

        return Geo::distanceKm($p->latitude, $p->longitude, $order->latitude, $order->longitude);
    }

    /** Teknisi memproses klaim garansi: diajukan -> disetujui -> selesai. */
    public function updateWarranty(Order $order, string $to): void
    {
        $claim = $order->warrantyClaim ?? abort(409, 'Belum ada klaim garansi untuk pesanan ini');
        $next = ['diajukan' => 'disetujui', 'disetujui' => 'selesai'][$claim->status] ?? null;
        if ($next !== $to) {
            abort(409, $claim->status === 'selesai' ? 'Klaim garansi sudah selesai' : 'Klaim harus disetujui dulu sebelum diselesaikan');
        }
        $claim->update(['status' => $to]);
        $this->notifications->warrantyUpdated($order, $to);
    }

    public function accept(User $tech, Order $order): void
    {
        $eta = $order->asap ? Geo::etaMinutes($this->distanceKm($tech, $order)) : null;

        // Boleh menerima banyak pesanan, asalkan jamnya tidak bertabrakan dengan yang sudah diterima.
        $order->loadMissing('service');
        $start = $order->asap ? now() : $order->scheduled_at;
        $end = $start->copy()->addMinutes((int) $eta + $this->schedule->duration($order->service, (int) $order->units));
        if ($busy = $this->schedule->conflict($tech->id, $start, $end, $order->id)) {
            abort(409, 'Jadwal bertabrakan dengan pesanan '.$this->schedule->describe($busy).'. Tolak pesanan ini atau selesaikan pekerjaan yang berjalan dulu.');
        }

        $affected = Order::whereKey($order->id)
            ->where('status', OrderStatus::Searching->value)
            ->where(fn ($q) => $q->whereNull('technician_id')->orWhere('technician_id', $tech->id))
            ->update([
                'technician_id' => $tech->id,
                'status' => OrderStatus::Scheduled->value,
                'eta_minutes' => $eta,
            ]);

        if ($affected === 0) {
            abort(409, 'Pekerjaan sudah diambil teknisi lain atau dibatalkan');
        }

        // Pesan otomatis dari pelanggan berisi ringkasan pesanan, supaya percakapan langsung punya konteks.
        $text = 'Halo, saya memesan '.$order->service->name.' untuk '.ScheduleLabel::make((bool) $order->asap, $order->scheduled_at)
            .'. Alamat: '.$order->address.'.'.($order->notes ? ' Keluhan: '.$order->notes : '');
        Message::create(['order_id' => $order->id, 'sender_id' => $order->customer_id, 'body' => Str::limit($text, 990)]);

        $this->notifications->accepted($order->refresh());
    }

    /**
     * Tolak job. Pelanggan sudah memilih teknisi ini, jadi pesanan yang ditujukan kepadanya dibatalkan dan
     * pelanggan diberi tahu agar bisa memilih teknisi lain. Pesanan di antrean umum (tanpa teknisi) hanya
     * disembunyikan dari teknisi yang menolak.
     */
    public function decline(User $tech, Order $order): void
    {
        if ($order->status !== OrderStatus::Searching) {
            abort(409, 'Pekerjaan yang sudah diterima tidak bisa ditolak');
        }

        DB::transaction(function () use ($tech, $order) {
            DB::table('order_declines')->insertOrIgnore(['order_id' => $order->id, 'technician_id' => $tech->id]);
            if ($order->technician_id !== $tech->id) {
                return;
            }

            $cancelled = Order::whereKey($order->id)
                ->where('status', OrderStatus::Searching->value)->where('technician_id', $tech->id)
                ->update(['status' => OrderStatus::Cancelled->value, 'cancel_reason' => 'Ditolak teknisi', 'eta_minutes' => null]);
            if ($cancelled) {
                $order->loadMissing('service');
                $this->notifications->send(
                    $order->customer_id,
                    'Pesanan ditolak teknisi',
                    "{$tech->name} belum bisa menerima {$order->service->name} ({$order->code}). Silakan pilih teknisi lain.",
                    'cancel', 'Pesanan', $order->code,
                );
            }
        });
    }

    /** Maju ke status berikutnya; hanya boleh berurutan scheduled -> on_the_way -> working -> done. */
    public function advance(User $tech, Order $order, string $to): void
    {
        $from = self::TRANSITIONS[$to];
        $values = ['status' => $to];

        if ($to === 'on_the_way') {
            $values['eta_minutes'] = Geo::etaMinutes($this->distanceKm($tech, $order));
        } elseif ($to === 'working') {
            $values['eta_minutes'] = null;
        } else {
            $values['completed_at'] = now();
            $values['warranty_until'] = now()->addDays($order->service->warranty_days)->toDateString();
            // tunai: dibayar langsung ke teknisi. Non-tunai: belum ada penyedia pembayaran, jadi dianggap lunas saat selesai.
            // shortcut: pembayaran simulasi, ganti dengan konfirmasi webhook saat penyedia pembayaran terpasang.
            $values['paid_at'] = $order->paid_at ?? now();
        }

        DB::transaction(function () use ($tech, $order, $from, $to, $values) {
            $affected = Order::whereKey($order->id)
                ->where('technician_id', $tech->id)
                ->where('status', $from)
                ->update($values);

            if ($affected === 0) {
                $toLabel = OrderStatus::from($to)->jobLabel();
                abort(409, "Status tidak bisa diubah ke {$toLabel} dari status {$order->status->jobLabel()}");
            }
            if ($to === 'on_the_way' || $to === 'done') {
                // Buang posisi GPS lama supaya pelanggan tidak melihat posisi dari perjalanan sebelumnya.
                $tech->technicianProfile()->update([
                    'current_latitude' => null, 'current_longitude' => null, 'location_updated_at' => null,
                ]);
            }
            if ($to === 'done') {
                Service::whereKey($order->service_id)->increment('orders_count');
            }
        });

        $order->refresh();
        if ($to === 'done') {
            $this->wallet->settle($order); // sudah dibayar lewat aplikasi: upah masuk dompet
        }
        $this->notifications->statusChanged($order, $to);
    }

    /** Simpan posisi GPS teknisi; hanya selama order masih berjalan (diterima sampai dikerjakan). */
    public function updateLocation(User $tech, Order $order, float $lat, float $lng): void
    {
        if (! in_array($order->status, [OrderStatus::Scheduled, OrderStatus::OnTheWay, OrderStatus::Working], true)) {
            abort(409, 'Lokasi hanya bisa dikirim untuk pekerjaan yang sedang berjalan');
        }

        $tech->technicianProfile()->update([
            'current_latitude' => $lat,
            'current_longitude' => $lng,
            'location_updated_at' => now(),
        ]);
    }

    /** Upah teknisi = harga layanan x unit (ongkos kirim dan biaya aplikasi tidak dihitung). */
    public function earnings(User $tech): array
    {
        $done = Order::where('technician_id', $tech->id)->where('status', OrderStatus::Done->value);
        $since = fn ($from) => (int) (clone $done)->where('completed_at', '>=', $from)->sum('subtotal');
        $total = (int) (clone $done)->sum('subtotal');

        return [
            'balance' => $this->wallet->balance($tech),   // saldo dompet yang bisa ditarik
            'total' => $total,                            // seluruh upah pekerjaan selesai (termasuk tunai)
            'done_count' => (clone $done)->count(),
            'today_count' => (clone $done)->where('completed_at', '>=', now()->startOfDay())->count(),
            'rating' => ($avg = $tech->reviewsReceived()->avg('rating')) === null ? null : round((float) $avg, 1),
            'reviews_count' => $tech->reviewsReceived()->count(),
            'today' => $since(now()->startOfDay()),
            'week' => $since(now()->startOfDay()->subDays(6)),
            'month' => $since(now()->startOfMonth()),
        ];
    }
}
