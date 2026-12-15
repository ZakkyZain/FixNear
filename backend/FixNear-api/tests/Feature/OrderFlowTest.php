<?php

namespace Tests\Feature;

use App\Models\Order;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

class OrderFlowTest extends ApiTestCase
{
    public function test_new_technician_is_visible_to_customers_nearby(): void
    {
        $tech = $this->technician(['category' => 'Listrik', 'latitude' => -7.27, 'longitude' => 112.74]);

        $this->actingAsApi($this->customer())
            ->getJson('/api/technicians/nearby?lat=-7.2756&lng=112.7416&service=cek-perbaikan-listrik-rumah')
            ->assertOk()
            ->assertJsonPath('technicians.0.id', $tech->id)
            ->assertJsonPath('technicians.0.rating', null)
            ->assertJsonPath('technicians.0.available_now', true);

        // Kategori lain tidak ikut.
        $this->getJson('/api/technicians/nearby?lat=-7.2756&lng=112.7416&service=cuci-ac-split')
            ->assertOk()->assertJsonCount(0, 'technicians');
    }

    public function test_price_is_computed_on_server_and_nearest_technician_is_assigned(): void
    {
        $near = $this->technician(['latitude' => -7.2757, 'longitude' => 112.7417]);
        $this->technician(['latitude' => -7.30, 'longitude' => 112.80]);

        $this->actingAsApi($this->customer())
            ->postJson('/api/orders', $this->orderPayload(['package' => 'Menyeluruh', 'units' => 2, 'voucher' => 'fixhemat', 'total' => 1]))
            ->assertCreated()
            ->assertJsonPath('code', 'FN-0001')
            ->assertJsonPath('status', 'searching')
            ->assertJsonPath('pricing.subtotal', 190000)              // (65.000 + 30.000) x 2
            ->assertJsonPath('pricing.total', 190000 + 10000 + 5000 - 15000)
            ->assertJsonPath('technician.id', $near->id);
    }

    public function test_cannot_pick_offline_or_wrong_category_technician(): void
    {
        $listrik = $this->technician(['category' => 'Listrik']);
        $offline = $this->technician(['online' => false]);
        $customer = $this->customer();

        $this->actingAsApi($customer)
            ->postJson('/api/orders', $this->orderPayload(['technician_id' => $listrik->id]))
            ->assertStatus(422)->assertJsonPath('errors.technician_id', 'Teknisi tidak tersedia untuk layanan ini');

        $this->postJson('/api/orders', $this->orderPayload(['technician_id' => $offline->id]))
            ->assertStatus(422)->assertJsonPath('errors.technician_id', 'Teknisi sedang offline');
    }

    public function test_schedule_must_be_in_range(): void
    {
        $customer = $this->customer();

        $this->actingAsApi($customer)
            ->postJson('/api/orders', $this->orderPayload(['asap' => false, 'scheduled_at' => '2020-01-01 10:00']))
            ->assertStatus(422)->assertJsonPath('errors.scheduled_at', 'Jadwal minimal 30 menit dari sekarang');

        $this->postJson('/api/orders', $this->orderPayload(['asap' => false, 'scheduled_at' => now()->addDays(10)->format('Y-m-d H:i')]))
            ->assertStatus(422)->assertJsonPath('errors.scheduled_at', 'Jadwal maksimal 7 hari ke depan');

        $this->postJson('/api/orders', $this->orderPayload(['asap' => false, 'scheduled_at' => now()->addDay()->setTime(15, 0)->format('Y-m-d H:i')]))
            ->assertCreated()->assertJsonPath('schedule_label', 'Besok, 15.00');
    }

    public function test_full_flow_customer_orders_technician_accepts_and_finishes(): void
    {
        $tech = $this->technician();
        $customer = $this->customer();

        $this->actingAsApi($customer)->postJson('/api/orders', $this->orderPayload())->assertCreated();

        // Teknisi melihat job masuk (nama customer disingkat, tanpa WhatsApp) dan menerimanya.
        $this->actingAsApi($tech)->getJson('/api/jobs?scope=incoming')
            ->assertOk()->assertJsonCount(1, 'jobs')
            ->assertJsonPath('jobs.0.customer_whatsapp', null)
            ->assertJsonPath('jobs.0.fee', 65000);

        $this->postJson('/api/jobs/FN-0001/status', ['status' => 'on_the_way'])
            ->assertStatus(409);   // belum diterima

        $this->postJson('/api/jobs/FN-0001/accept')->assertOk()
            ->assertJsonPath('status', 'scheduled')
            ->assertJsonPath('assigned_to_me', true);

        // Status harus berurutan.
        $this->postJson('/api/jobs/FN-0001/status', ['status' => 'done'])->assertStatus(409);
        foreach (['on_the_way', 'working', 'done'] as $status) {
            $this->postJson('/api/jobs/FN-0001/status', ['status' => $status])->assertOk()->assertJsonPath('status', $status);
        }

        // Pelanggan melihat hasilnya, termasuk garansi dan nama teknisi.
        $this->actingAsApi($customer)->getJson('/api/orders/FN-0001')
            ->assertOk()->assertJsonPath('status', 'done')
            ->assertJsonPath('technician.id', $tech->id)
            ->assertJsonPath('warranty_until', now()->addDays(14)->toDateString());

        $this->actingAsApi($tech)->getJson('/api/jobs/earnings')
            ->assertOk()->assertJsonPath('done_count', 1)->assertJsonPath('balance', 65000);

        $this->assertSame(421, \App\Models\Service::where('slug', 'cuci-ac-split')->value('orders_count'));
    }

    public function test_warranty_claim_rules(): void
    {
        $tech = $this->technician();
        $customer = $this->customer();
        $this->actingAsApi($customer)->postJson('/api/orders', $this->orderPayload())->assertCreated();
        $claim = [
            'reason' => 'Kerusakan yang sama muncul lagi',
            'description' => 'AC bocor lagi',
            'visit_at' => now()->addDay()->setTime(9, 0)->format('Y-m-d H:i'),
        ];

        // Belum selesai: belum bisa klaim.
        $this->postJson('/api/orders/FN-0001/warranty', $claim)->assertStatus(409);

        $this->actingAsApi($tech)->postJson('/api/jobs/FN-0001/accept')->assertOk();
        foreach (['on_the_way', 'working', 'done'] as $status) {
            $this->postJson('/api/jobs/FN-0001/status', ['status' => $status])->assertOk();
        }

        $this->actingAsApi($customer)->postJson('/api/orders/FN-0001/warranty', $claim)->assertOk()
            ->assertJsonPath('warranty_claimed', true);
        $this->postJson('/api/orders/FN-0001/warranty', $claim)->assertStatus(409);   // sekali per pesanan

        // Teknisi diberi tahu, lalu memproses klaim secara berurutan.
        $this->actingAsApi($tech)->getJson('/api/notifications')->assertJsonFragment(['title' => 'Klaim garansi diajukan']);
        $this->postJson('/api/jobs/FN-0001/warranty', ['status' => 'selesai'])->assertStatus(409);   // setujui dulu
        $this->postJson('/api/jobs/FN-0001/warranty', ['status' => 'disetujui'])->assertOk()->assertJsonPath('warranty.status', 'disetujui');
        $this->postJson('/api/jobs/FN-0001/warranty', ['status' => 'selesai'])->assertOk()->assertJsonPath('warranty.status', 'selesai');

        $this->actingAsApi($customer)->getJson('/api/orders/FN-0001')->assertJsonPath('warranty_status', 'selesai');
        $this->getJson('/api/notifications')->assertJsonFragment(['title' => 'Klaim garansi selesai']);
    }

    public function test_warranty_claim_is_refused_after_warranty_ends(): void
    {
        $tech = $this->technician();
        $customer = $this->customer();
        $this->actingAsApi($customer)->postJson('/api/orders', $this->orderPayload())->assertCreated();
        $this->actingAsApi($tech)->postJson('/api/jobs/FN-0001/accept')->assertOk();
        foreach (['on_the_way', 'working', 'done'] as $status) {
            $this->postJson('/api/jobs/FN-0001/status', ['status' => $status])->assertOk();
        }
        \App\Models\Order::where('code', 'FN-0001')->update(['warranty_until' => now()->subDay()->toDateString()]);

        $this->actingAsApi($customer)->postJson('/api/orders/FN-0001/warranty', [
            'reason' => 'Lainnya', 'description' => 'Rusak lagi', 'visit_at' => now()->addDay()->setTime(9, 0)->format('Y-m-d H:i'),
        ])->assertStatus(409);
    }

    public function test_decline_hands_job_to_next_technician_then_to_pool(): void
    {
        $first = $this->technician(['latitude' => -7.2757, 'longitude' => 112.7417]);
        $second = $this->technician(['latitude' => -7.2800, 'longitude' => 112.7500]);
        $this->actingAsApi($this->customer())->postJson('/api/orders', $this->orderPayload())
            ->assertJsonPath('technician.id', $first->id);

        $this->actingAsApi($first)->postJson('/api/jobs/FN-0001/decline')->assertOk();
        $this->assertSame($second->id, Order::first()->technician_id);
        $this->getJson('/api/jobs/FN-0001')->assertNotFound();   // yang menolak tidak melihatnya lagi

        $this->actingAsApi($second)->postJson('/api/jobs/FN-0001/decline')->assertOk();
        $this->assertNull(Order::first()->technician_id);
    }

    public function test_only_one_technician_wins_a_pooled_job(): void
    {
        $a = $this->technician();
        $b = $this->technician();
        $this->actingAsApi($this->customer())->postJson('/api/orders', $this->orderPayload());
        Order::query()->update(['technician_id' => null]);

        $this->actingAsApi($a)->postJson('/api/jobs/FN-0001/accept')->assertOk();
        $this->actingAsApi($b)->postJson('/api/jobs/FN-0001/accept')->assertNotFound();   // sudah diambil
        $this->assertSame($a->id, Order::first()->technician_id);
    }

    public function test_cancel_and_reschedule_rules(): void
    {
        $tech = $this->technician();
        $customer = $this->customer();
        $this->actingAsApi($customer)->postJson('/api/orders', $this->orderPayload());

        $when = now()->addDays(2)->setTime(9, 0)->format('Y-m-d H:i');
        $this->postJson('/api/orders/FN-0001/reschedule', ['scheduled_at' => $when])
            ->assertOk()->assertJsonPath('asap', false)->assertJsonPath('schedule_label', 'Lusa, 09.00');

        $this->postJson('/api/orders/FN-0001/cancel', ['reason' => 'Salah alamat'])
            ->assertOk()->assertJsonPath('status', 'cancelled')->assertJsonPath('cancel_reason', 'Salah alamat');

        $this->postJson('/api/orders/FN-0001/cancel')->assertStatus(409);
        $this->postJson('/api/orders/FN-0001/reschedule', ['scheduled_at' => $when])->assertStatus(409);
    }

    public function test_orders_of_other_customers_are_hidden(): void
    {
        $this->technician();
        $this->actingAsApi($this->customer())->postJson('/api/orders', $this->orderPayload());

        $this->actingAsApi($this->customer())
            ->getJson('/api/orders/FN-0001')->assertNotFound();
        $this->postJson('/api/orders/FN-0001/cancel')->assertNotFound();
        $this->getJson('/api/orders')->assertOk()->assertJsonCount(0, 'orders');
    }

    public function test_order_photos_are_validated_stored_and_served(): void
    {
        Storage::fake('public');
        $this->technician();
        $this->actingAsApi($this->customer())->postJson('/api/orders', $this->orderPayload());

        $this->post('/api/orders/FN-0001/photos', ['photos' => [UploadedFile::fake()->create('x.png', 5, 'text/plain')]])
            ->assertStatus(422);
        $this->post('/api/orders/FN-0001/photos', ['photos' => [UploadedFile::fake()->image('big.jpg')->size(3000)]])
            ->assertStatus(422);

        $response = $this->post('/api/orders/FN-0001/photos', ['photos' => [UploadedFile::fake()->image('a.jpg', 40, 40)]])
            ->assertCreated()->assertJsonPath('photos_count', 1);

        $file = basename($response->json('photos.0'));
        Storage::disk('public')->assertExists("orders/{$file}");
        $this->get("/api/media/orders/{$file}")->assertOk();
        $this->get('/api/media/orders/x.php')->assertNotFound();
        $this->get('/api/media/avatars/..%2F..%2F.env')->assertNotFound();
    }
}
