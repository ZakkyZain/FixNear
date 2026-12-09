<?php

namespace Tests\Feature;

class TechnicianServiceTest extends ApiTestCase
{
    public function test_technician_manages_own_services_and_customer_orders_one(): void
    {
        $tech = $this->technician(['latitude' => -7.2757, 'longitude' => 112.7417]);
        $other = $this->technician(['latitude' => -7.2760, 'longitude' => 112.7420]);

        $slug = $this->actingAsApi($tech)->postJson('/api/my-services', [
            'name' => 'Servis AC Premium', 'price' => 150000, 'minutes' => 90, 'description' => 'Termasuk cek freon',
        ])->assertCreated()->assertJsonPath('price', 150000)->assertJsonCount(1, 'packages')->json('slug');

        $this->postJson('/api/my-services', ['name' => '', 'price' => 10])->assertStatus(422);
        $this->getJson('/api/my-services')->assertJsonCount(1, 'services');

        // Teknisi lain tidak boleh mengubah; layanan tidak muncul di katalog umum, tapi di profil teknisinya.
        $this->actingAsApi($other)->putJson("/api/my-services/{$slug}", ['name' => 'x', 'price' => 5000])->assertNotFound();
        $this->getJson('/api/services?q=Premium')->assertJsonCount(0, 'services');
        $this->actingAsApi($this->customer())->getJson("/api/technicians/{$tech->id}/services")
            ->assertOk()->assertJsonCount(1, 'services')->assertJsonPath('services.0.name', 'Servis AC Premium');

        // Pesanan untuk layanan ini otomatis ke teknisi pemilik dengan harga miliknya.
        $customer = $this->customer();
        $order = $this->actingAsApi($customer)->postJson('/api/orders', $this->orderPayload(['service' => $slug]))
            ->assertCreated()->json();
        $this->assertSame((int) $tech->id, (int) \App\Models\Order::where('code', $order['code'])->value('technician_id'));
        $this->assertSame(150000, \App\Models\Order::where('code', $order['code'])->first()->service->price);

        // Hapus = sembunyikan.
        $this->actingAsApi($tech)->deleteJson("/api/my-services/{$slug}")->assertOk();
        $this->getJson('/api/my-services')->assertJsonCount(0, 'services');
        $this->actingAsApi($customer)->postJson('/api/orders', $this->orderPayload(['service' => $slug]))->assertStatus(422);
    }

    public function test_customer_cannot_manage_services(): void
    {
        $this->actingAsApi($this->customer())->postJson('/api/my-services', ['name' => 'A', 'price' => 5000])->assertForbidden();
    }
}
