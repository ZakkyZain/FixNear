<?php

namespace App\Services;

use App\Enums\OrderStatus;
use App\Models\Message;
use App\Models\Order;
use App\Models\OrderPhoto;
use App\Models\Service;
use App\Models\User;
use App\Models\Voucher;
use App\Models\WarrantyClaim;
use App\Support\Geo;
use App\Support\Media;
use App\Support\ScheduleLabel;
use Carbon\Carbon;
use Carbon\CarbonInterface;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class OrderService
{
    public function __construct(
        private TechnicianFinder $finder,
        private NotificationService $notifications,
        private ScheduleService $schedule,
        private WorkHoursService $hours,
    ) {}

    /** Catat klaim garansi, kirim ringkasannya ke chat teknisi (dari pelanggan), dan beri tahu teknisi. */
    public function claimWarranty(Order $order, string $reason, string $description, CarbonInterface $visitAt): void
    {
        DB::transaction(function () use ($order, $reason, $description, $visitAt) {
            WarrantyClaim::create(['order_id' => $order->id, 'reason' => $reason, 'description' => $description, 'visit_at' => $visitAt]);
            $order->forceFill(['warranty_claimed' => true])->save();
            Message::create([
                'order_id' => $order->id,
                'sender_id' => $order->customer_id,
                'body' => Str::limit("Klaim garansi: {$reason}. {$description} Jadwal kunjungan ulang: ".ScheduleLabel::make(false, $visitAt).'.', 990),
            ]);
        });
        $this->notifications->warrantyClaimed($order);
    }

    /**
     * Buat pesanan. Harga dihitung di sini (nilai dari klien tidak dipercaya).
     * Tanpa technician_id, dipilih teknisi terdekat yang online dan sedang tidak bertugas.
     *
     * @param  array<string, mixed>  $data  hasil validasi StoreOrderRequest
     */
    public function create(User $customer, array $data): Order
    {
        $service = Service::with(['category', 'packages'])->where('slug', $data['service'])->firstOrFail();
        if (! $service->active) {
            throw ValidationException::withMessages(['service' => 'Layanan sudah tidak tersedia']);
        }
        // Layanan buatan teknisi hanya dikerjakan teknisi pemiliknya.
        if ($service->technician_id) {
            $data['technician_id'] = $service->technician_id;
        }
        $package = filled($data['package'] ?? null)
            ? $service->packages->firstWhere('label', $data['package'])
            : $service->packages->first();
        if (! $package) {
            throw ValidationException::withMessages(['package' => 'Paket tidak ditemukan']);
        }

        $lat = (float) $data['latitude'];
        $lng = (float) $data['longitude'];
        $asap = (bool) ($data['asap'] ?? true);

        $technician = null;
        if (filled($data['technician_id'] ?? null)) {
            $technician = $this->finder->find((int) $data['technician_id'], $service->category->name);
            if (! $technician) {
                throw ValidationException::withMessages(['technician_id' => 'Teknisi tidak tersedia untuk layanan ini']);
            }
            if (! $technician->technicianProfile->online) {
                throw ValidationException::withMessages(['technician_id' => 'Teknisi sedang offline']);
            }
        } else {
            $technician = $this->finder
                ->near($lat, $lng, $service->category->name, (float) config('fixnear.match_radius_km'))
                ->first(fn (array $row) => $this->finder->isAvailable($row['user']))['user'] ?? null;
        }

        $units = (int) ($data['units'] ?? 1);
        $unitPrice = $service->price + $package->add_on;
        $subtotal = $unitPrice * $units;
        $voucher = isset($data['voucher']) && $data['voucher'] !== '' ? strtoupper($data['voucher']) : null;
        $discount = 0;
        if ($voucher) {
            $row = Voucher::where('code', $voucher)->first();
            $problem = $row ? $row->problemFor($customer, $subtotal) : 'Kode voucher tidak berlaku';
            if ($problem) {
                abort(422, $problem);
            }
            $discount = $row->discount;
        }
        $travel = (int) config('fixnear.travel_fee');
        $appFee = (int) config('fixnear.app_fee');

        $eta = null;
        if ($asap && $technician) {
            $p = $technician->technicianProfile;
            $eta = Geo::etaMinutes(Geo::distanceKm($lat, $lng, $p->latitude, $p->longitude));
        }

        // Teknisi boleh menerima banyak pesanan asalkan jamnya tidak bertabrakan.
        if ($technician) {
            $start = $asap ? now() : Carbon::parse($data['scheduled_at']);
            $this->assertFree($technician->id, $start, ($asap ? (int) $eta : 0) + $this->schedule->duration($service, $units));
        }

        $order = DB::transaction(function () use ($customer, $service, $package, $technician, $data, $lat, $lng, $asap, $units, $unitPrice, $subtotal, $voucher, $discount, $travel, $appFee, $eta) {
            $order = new Order([
                'customer_id' => $customer->id,
                'technician_id' => $technician?->id,
                'service_id' => $service->id,
                'package_label' => $package->label,
                'units' => $units,
                'notes' => $data['notes'] ?? '',
                'address' => $data['address'],
                'landmark' => $data['landmark'] ?? '',
                'latitude' => $lat,
                'longitude' => $lng,
                'asap' => $asap,
                'scheduled_at' => $asap ? null : $data['scheduled_at'],
                'unit_price' => $unitPrice,
                'subtotal' => $subtotal,
                'travel_fee' => $travel,
                'app_fee' => $appFee,
                'discount' => $discount,
                'voucher' => $voucher,
                'total' => max(0, $subtotal + $travel + $appFee - $discount),
                'payment' => $data['payment'],
                'status' => OrderStatus::Searching,
                'eta_minutes' => $eta,
            ]);
            $order->save();
            $order->code = 'FN-'.str_pad((string) $order->id, 4, '0', STR_PAD_LEFT);
            $order->save();

            return $order;
        });

        if ($order->technician_id !== null) {
            $this->notifications->newJob($order);
        }

        return $order;
    }

    /** Tolak (422) bila di luar jam kerja teknisi atau jam [start, start + minutes] bertabrakan dengan pesanan yang sudah diterima teknisi. */
    private function assertFree(int $techId, CarbonInterface $start, int $minutes, ?int $ignoreOrderId = null): void
    {
        $end = $start->copy()->addMinutes($minutes);

        // Pesanan harus di hari dan jam kerja teknisi, dan selesai sebelum jam tutup.
        $window = $this->hours->window($techId, $start);
        if ($window === null) {
            abort(422, 'Teknisi libur pada tanggal itu. Pilih tanggal lain.');
        }
        if ($start < $window[0] || $end > $window[1]) {
            abort(422, 'Di luar jam kerja teknisi ('.$window[0]->format('H.i').'–'.$window[1]->format('H.i').'). Pilih jam lain.');
        }

        $busy = $this->schedule->conflict($techId, $start, $end, $ignoreOrderId);
        if ($busy) {
            abort(422, 'Teknisi sudah ada pesanan '.$this->schedule->describe($busy).'. Pilih jam atau teknisi lain.');
        }
    }

    /** Batalkan selama teknisi belum mulai mengerjakan. Mengembalikan false bila status tidak mengizinkan. */
    public function cancel(Order $order, ?string $reason): bool
    {
        $done = Order::whereKey($order->id)
            ->whereIn('status', [OrderStatus::Searching->value, OrderStatus::Scheduled->value, OrderStatus::OnTheWay->value])
            ->update(['status' => OrderStatus::Cancelled->value, 'cancel_reason' => $reason ?: null]) > 0;
        if ($done) {
            $this->notifications->cancelled($order);
        }

        return $done;
    }

    /** Ubah jadwal selama teknisi belum berangkat. */
    public function reschedule(Order $order, CarbonInterface $when): bool
    {
        if ($order->technician_id) {
            $order->loadMissing('service');
            $this->assertFree($order->technician_id, $when, $this->schedule->duration($order->service, (int) $order->units), $order->id);
        }
        $done = Order::whereKey($order->id)
            ->whereIn('status', [OrderStatus::Searching->value, OrderStatus::Scheduled->value])
            ->update(['asap' => false, 'scheduled_at' => $when, 'eta_minutes' => null]) > 0;
        if ($done) {
            $this->notifications->rescheduled($order->refresh());
        }

        return $done;
    }

    /**
     * Simpan foto masalah. Semua file sudah divalidasi (jenis dan ukuran) oleh form request;
     * kalau penyimpanan gagal di tengah jalan, file yang sudah masuk dihapus lagi.
     *
     * @param  array<int, UploadedFile>  $files
     */
    public function addPhotos(Order $order, array $files): void
    {
        $saved = [];
        try {
            foreach ($files as $file) {
                $saved[] = Media::store($file, 'orders');
            }
            foreach ($saved as $name) {
                OrderPhoto::create(['order_id' => $order->id, 'file' => $name]);
            }
        } catch (\Throwable $e) {
            foreach ($saved as $name) {
                Media::delete('orders', $name);
            }
            throw $e;
        }
    }
}
