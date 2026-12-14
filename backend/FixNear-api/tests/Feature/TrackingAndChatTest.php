<?php

namespace Tests\Feature;

use App\Models\Order;

class TrackingAndChatTest extends ApiTestCase
{
    /** Order yang sudah diterima teknisi terdekat. */
    private function acceptedOrder(): array
    {
        $tech = $this->technician(['latitude' => -7.2757, 'longitude' => 112.7417]);
        $customer = $this->customer();

        $code = $this->actingAsApi($customer)
            ->postJson('/api/orders', $this->orderPayload())->assertCreated()->json('code');
        $this->actingAsApi($tech)->postJson("/api/jobs/{$code}/accept")->assertOk();

        return [$customer, $tech, $code];
    }

    public function test_tracking_falls_back_to_profile_location_then_goes_live(): void
    {
        [$customer, $tech, $code] = $this->acceptedOrder();

        $this->actingAsApi($customer)->getJson("/api/orders/{$code}/tracking")
            ->assertOk()
            ->assertJsonPath('destination.latitude', -7.2756)
            ->assertJsonPath('technician.live', false)
            ->assertJsonPath('technician.latitude', -7.2757);

        $this->actingAsApi($tech)->postJson("/api/jobs/{$code}/location", ['latitude' => -7.2801, 'longitude' => 112.7503])
            ->assertOk();

        // Belum berangkat: GPS tidak dipakai, tetap alamat usaha.
        $this->actingAsApi($customer)->getJson("/api/orders/{$code}/tracking")
            ->assertJsonPath('technician.live', false)->assertJsonPath('technician.latitude', -7.2757);

        $this->actingAsApi($tech)->postJson("/api/jobs/{$code}/status", ['status' => 'on_the_way'])->assertOk();
        $this->postJson("/api/jobs/{$code}/location", ['latitude' => -7.2801, 'longitude' => 112.7503])->assertOk();

        $this->actingAsApi($customer)->getJson("/api/orders/{$code}/tracking")
            ->assertOk()
            ->assertJsonPath('technician.live', true)
            ->assertJsonPath('technician.latitude', -7.2801)
            ->assertJsonPath('technician.longitude', 112.7503);
    }

    public function test_only_participants_see_tracking_and_only_assigned_technician_sends_location(): void
    {
        [, , $code] = $this->acceptedOrder();

        $this->actingAsApi($this->customer())->getJson("/api/orders/{$code}/tracking")->assertNotFound();

        $other = $this->technician();
        $this->actingAsApi($other)->postJson("/api/jobs/{$code}/location", ['latitude' => -7.28, 'longitude' => 112.75])
            ->assertNotFound();
    }

    public function test_location_rejected_for_invalid_coordinates_and_finished_orders(): void
    {
        [, $tech, $code] = $this->acceptedOrder();

        $this->actingAsApi($tech)->postJson("/api/jobs/{$code}/location", ['latitude' => 200, 'longitude' => 112.75])
            ->assertStatus(422);

        Order::where('code', $code)->update(['status' => 'done']);
        $this->postJson("/api/jobs/{$code}/location", ['latitude' => -7.28, 'longitude' => 112.75])->assertStatus(409);
    }

    public function test_chat_between_customer_and_technician(): void
    {
        [$customer, $tech, $code] = $this->acceptedOrder();

        $this->actingAsApi($customer)->postJson("/api/chats/{$tech->id}/messages", ['body' => '  Halo, pagar tidak dikunci  '])
            ->assertCreated()->assertJsonPath('body', 'Halo, pagar tidak dikunci')->assertJsonPath('mine', true);

        // Teknisi melihat 2 pesan belum terbaca: pesan otomatis dari accept + pesan di atas.
        $this->actingAsApi($tech)->getJson('/api/chats')
            ->assertOk()
            ->assertJsonCount(1, 'chats')
            ->assertJsonPath('chats.0.id', $customer->id)
            ->assertJsonPath('chats.0.order_code', $code)
            ->assertJsonPath('chats.0.unread', 2)
            ->assertJsonPath('chats.0.last_message.body', 'Halo, pagar tidak dikunci')
            ->assertJsonPath('chats.0.name', $customer->name);

        $this->getJson("/api/chats/{$customer->id}/messages")
            ->assertOk()->assertJsonCount(2, 'messages')->assertJsonPath('messages.0.mine', false)
            ->assertJsonPath('messages.0.body', fn ($b) => str_starts_with($b, 'Halo, saya memesan '));

        $this->getJson('/api/chats')->assertJsonPath('chats.0.unread', 0);

        $this->postJson("/api/chats/{$customer->id}/messages", ['body' => 'Siap kak, saya berangkat'])->assertCreated();

        // Polling dengan after= hanya mengembalikan pesan baru.
        $first = $this->actingAsApi($customer)->getJson("/api/chats/{$tech->id}/messages")->json('messages.1.id');
        $this->getJson("/api/chats/{$tech->id}/messages?after={$first}")
            ->assertOk()->assertJsonCount(1, 'messages')->assertJsonPath('messages.0.body', 'Siap kak, saya berangkat');
    }

    public function test_orders_with_same_technician_share_one_conversation(): void
    {
        [$customer, $tech, $first] = $this->acceptedOrder();
        $this->actingAsApi($customer)->postJson("/api/chats/{$tech->id}/messages", ['body' => 'Pesan lama'])->assertCreated();

        $second = $this->postJson('/api/orders', $this->orderPayload(['address' => 'Jl. Kedua 2']))->assertCreated()->json('code');
        $this->actingAsApi($tech)->postJson("/api/jobs/{$second}/accept")->assertOk();

        $this->actingAsApi($customer)->postJson("/api/chats/{$tech->id}/messages", ['body' => 'Pesan baru'])->assertCreated();

        // Satu baris saja, menunjuk pesanan terbaru; riwayat dari kedua pesanan menyatu.
        $this->getJson('/api/chats')->assertJsonCount(1, 'chats')->assertJsonPath('chats.0.order_code', $second);
        $this->getJson("/api/chats/{$tech->id}/messages")->assertJsonCount(4, 'messages');
    }

    public function test_delete_conversation_is_per_user(): void
    {
        [$customer, $tech] = $this->acceptedOrder();

        $this->actingAsApi($customer)->deleteJson("/api/chats/{$tech->id}")->assertOk();
        $this->getJson('/api/chats')->assertJsonPath('chats.0.hidden', true);
        $this->getJson("/api/chats/{$tech->id}/messages")->assertJsonCount(0, 'messages');

        // Teknisi tetap melihat riwayatnya (pesan otomatis).
        $this->actingAsApi($tech)->getJson("/api/chats/{$customer->id}/messages")->assertJsonCount(1, 'messages');

        // Pesan baru memunculkan percakapan lagi, tanpa riwayat lama.
        $this->postJson("/api/chats/{$customer->id}/messages", ['body' => 'Halo lagi'])->assertCreated();
        $this->actingAsApi($customer)->getJson('/api/chats')->assertJsonPath('chats.0.hidden', false);
        $this->getJson("/api/chats/{$tech->id}/messages")->assertJsonCount(1, 'messages');
    }

    public function test_chat_rules(): void
    {
        [$customer, $tech, $code] = $this->acceptedOrder();

        $this->actingAsApi($customer)->postJson("/api/chats/{$tech->id}/messages", ['body' => '   '])->assertStatus(422);

        // Orang lain atau teknisi tanpa pesanan bersama: tidak ada percakapan.
        $this->actingAsApi($this->customer())->getJson("/api/chats/{$tech->id}/messages")->assertNotFound();
        $this->actingAsApi($customer)->getJson('/api/chats/'.$this->technician()->id.'/messages')->assertNotFound();

        Order::where('code', $code)->update(['status' => 'cancelled']);
        $this->actingAsApi($customer)->postJson("/api/chats/{$tech->id}/messages", ['body' => 'Halo'])->assertStatus(409);
    }

    public function test_order_events_create_notifications_for_the_right_user(): void
    {
        $tech = $this->technician(['latitude' => -7.2757, 'longitude' => 112.7417]);
        $customer = $this->customer();

        $code = $this->actingAsApi($customer)->postJson('/api/orders', $this->orderPayload())->json('code');

        // Teknisi yang ditugaskan langsung dapat order baru.
        $this->actingAsApi($tech)->getJson('/api/notifications')
            ->assertOk()->assertJsonPath('unread_count', 1)
            ->assertJsonPath('notifications.0.title', 'Order baru masuk')
            ->assertJsonPath('notifications.0.order_code', $code);

        $this->postJson("/api/jobs/{$code}/accept")->assertOk();
        $this->postJson("/api/jobs/{$code}/status", ['status' => 'on_the_way'])->assertOk();

        $this->actingAsApi($customer)->getJson('/api/notifications')
            ->assertOk()->assertJsonPath('unread_count', 2)
            ->assertJsonPath('notifications.0.title', 'Teknisi menuju lokasimu')
            ->assertJsonPath('notifications.1.title', 'Teknisi menerima pesananmu');

        $id = $this->getJson('/api/notifications')->json('notifications.0.id');
        $this->postJson("/api/notifications/{$id}/read")->assertOk();
        $this->getJson('/api/notifications')->assertJsonPath('unread_count', 1);

        // Notifikasi milik user lain tidak bisa diubah.
        $other = $this->customer();
        $this->actingAsApi($other)->postJson('/api/notifications/read')->assertOk();
        $this->actingAsApi($customer)->getJson('/api/notifications')->assertJsonPath('unread_count', 1);

        $this->postJson('/api/notifications/read')->assertOk();
        $this->getJson('/api/notifications')->assertJsonPath('unread_count', 0);

        $this->postJson("/api/orders/{$code}/cancel", [])->assertOk();
        $this->actingAsApi($tech)->getJson('/api/notifications')->assertJsonPath('notifications.0.title', 'Pesanan dibatalkan');
    }

    public function test_sync_digest_changes_when_data_changes(): void
    {
        [$customer, $tech, $code] = $this->acceptedOrder();

        $a = $this->actingAsApi($tech)->getJson('/api/sync')->assertOk()->json('v');
        $this->assertSame($a, $this->getJson('/api/sync')->json('v'));

        $this->actingAsApi($customer)->postJson("/api/chats/{$tech->id}/messages", ['body' => 'Halo'])->assertCreated();
        $b = $this->actingAsApi($tech)->getJson('/api/sync')->json('v');
        $this->assertNotSame($a, $b);

        $this->postJson("/api/jobs/{$code}/status", ['status' => 'on_the_way'])->assertOk();
        $this->assertNotSame($b, $this->getJson('/api/sync')->json('v'));
    }
}
