<?php

namespace App\Services;

use App\Models\AppNotification;
use App\Models\Order;
use App\Support\ScheduleLabel;

/** Membuat notifikasi dalam aplikasi untuk peristiwa pesanan. Kegagalan di sini tidak boleh menggagalkan pesanan. */
class NotificationService
{
    public function send(?int $userId, string $title, string $body, string $icon = 'notifications', string $type = 'Pesanan', ?string $orderCode = null): void
    {
        if ($userId === null) {
            return;
        }
        try {
            AppNotification::create([
                'user_id' => $userId,
                'type' => $type,
                'title' => $title,
                'body' => mb_substr($body, 0, 255),
                'icon' => $icon,
                'order_code' => $orderCode,
            ]);
        } catch (\Throwable $e) {
            report($e);
        }
    }

    /** Order baru atau order yang dioper ke teknisi ini. */
    public function newJob(Order $order): void
    {
        $order->loadMissing('service');
        $this->send($order->technician_id, 'Order baru masuk', "{$order->service->name} · {$order->address}", 'assignment', 'Pesanan', $order->code);
    }

    public function accepted(Order $order): void
    {
        $order->loadMissing('service', 'technician');
        $name = ScheduleLabel::reviewer($order->technician->name);
        $this->send($order->customer_id, 'Teknisi menerima pesananmu', "{$name} akan mengerjakan {$order->service->name}.", 'person_check', 'Pesanan', $order->code);
    }

    public function statusChanged(Order $order, string $to): void
    {
        $order->loadMissing('service', 'technician');
        $name = ScheduleLabel::reviewer($order->technician->name);

        [$title, $body, $icon] = match ($to) {
            'on_the_way' => ['Teknisi menuju lokasimu', "{$name} berangkat".($order->eta_minutes ? ", perkiraan tiba {$order->eta_minutes} menit." : '.'), 'two_wheeler'],
            'working' => ['Pekerjaan dimulai', "{$name} mulai mengerjakan {$order->service->name}.", 'build'],
            'done' => ['Pesanan selesai', "{$order->service->name} selesai. Beri ulasan untuk {$name}.", 'check_circle'],
            default => [null, null, null],
        };
        if ($title !== null) {
            $this->send($order->customer_id, $title, $body, $icon, 'Pesanan', $order->code);
        }
    }

    /** Customer membatalkan: beri tahu teknisi yang sudah ditugaskan. */
    public function cancelled(Order $order): void
    {
        $order->loadMissing('service');
        $this->send($order->technician_id, 'Pesanan dibatalkan', "{$order->service->name} ({$order->code}) dibatalkan pelanggan.", 'cancel', 'Pesanan', $order->code);
    }

    public function rescheduled(Order $order): void
    {
        $order->loadMissing('service');
        $when = ScheduleLabel::make((bool) $order->asap, $order->scheduled_at);
        $this->send($order->technician_id, 'Jadwal diubah', "{$order->service->name} ({$order->code}) dijadwalkan ulang: {$when}.", 'event', 'Pesanan', $order->code);
    }

    public function warrantyClaimed(Order $order): void
    {
        $order->loadMissing('service');
        $this->send($order->technician_id, 'Klaim garansi diajukan', "{$order->service->name} ({$order->code}): pelanggan meminta kunjungan ulang.", 'verified_user', 'Pesanan', $order->code);
    }

    public function warrantyUpdated(Order $order, string $to): void
    {
        $order->loadMissing('service');
        [$title, $body] = $to === 'disetujui'
            ? ['Klaim garansi disetujui', "Teknisi akan datang sesuai jadwal kunjungan ulang untuk {$order->service->name}."]
            : ['Klaim garansi selesai', "Klaim garansi {$order->service->name} ({$order->code}) sudah ditangani."];
        $this->send($order->customer_id, $title, $body, 'verified_user', 'Pesanan', $order->code);
    }

    public function reviewed(Order $order, int $rating): void
    {
        $order->loadMissing('service');
        $this->send($order->technician_id, 'Ulasan baru', "Kamu mendapat {$rating} bintang untuk {$order->service->name}.", 'star', 'Pesanan', $order->code);
    }
}
