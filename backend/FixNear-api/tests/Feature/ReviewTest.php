<?php

namespace Tests\Feature;

use App\Models\Order;

class ReviewTest extends ApiTestCase
{
    private function finishedOrder(): array
    {
        $tech = $this->technician(['latitude' => -7.2757, 'longitude' => 112.7417]);
        $customer = $this->customer(['name' => 'Rina Wulandari']);
        $code = $this->actingAsApi($customer)->postJson('/api/orders', $this->orderPayload())->json('code');

        return [$customer, $tech, $code];
    }

    private function finish(string $code): void
    {
        Order::where('code', $code)->update(['status' => 'done']);
    }

    public function test_customer_reviews_finished_order_and_it_shows_on_technician(): void
    {
        [$customer, $tech, $code] = $this->finishedOrder();
        $this->actingAsApi($tech)->postJson("/api/jobs/{$code}/accept")->assertOk();
        $this->finish($code);

        $this->actingAsApi($customer)->postJson("/api/orders/{$code}/review", [
            'rating' => 4, 'comment' => '  Rapi dan cepat  ', 'tags' => ['Rapi', 'Ramah'],
        ])->assertCreated()
            ->assertJsonPath('rating', 4)
            ->assertJsonPath('comment', 'Rapi dan cepat')
            ->assertJsonPath('name', 'Rina W.')
            ->assertJsonPath('tags', ['Rapi', 'Ramah']);

        $this->getJson("/api/orders/{$code}")->assertJsonPath('reviewed', true);

        $this->getJson("/api/technicians/{$tech->id}")
            ->assertOk()
            ->assertJsonPath('rating', 4)
            ->assertJsonPath('reviews_count', 1)
            ->assertJsonPath('reviews.0.comment', 'Rapi dan cepat');

        $this->actingAsApi($tech)->getJson('/api/notifications')
            ->assertJsonPath('notifications.0.title', 'Ulasan baru');
    }

    public function test_anonymous_review_hides_name(): void
    {
        [$customer, $tech, $code] = $this->finishedOrder();
        $this->actingAsApi($tech)->postJson("/api/jobs/{$code}/accept")->assertOk();
        $this->finish($code);

        $this->actingAsApi($customer)->postJson("/api/orders/{$code}/review", ['rating' => 5, 'anonymous' => true])
            ->assertCreated()->assertJsonPath('name', 'Anonim')->assertJsonPath('comment', '');
    }

    public function test_review_rules(): void
    {
        [$customer, $tech, $code] = $this->finishedOrder();
        $this->actingAsApi($tech)->postJson("/api/jobs/{$code}/accept")->assertOk();

        // Belum selesai.
        $this->actingAsApi($customer)->postJson("/api/orders/{$code}/review", ['rating' => 5])->assertStatus(409);

        $this->finish($code);
        $this->postJson("/api/orders/{$code}/review", ['rating' => 0])->assertStatus(422);
        $this->postJson("/api/orders/{$code}/review", ['rating' => 6])->assertStatus(422);
        $this->postJson("/api/orders/{$code}/review", ['rating' => 5, 'tags' => ['Palsu']])->assertStatus(422);
        $this->postJson("/api/orders/{$code}/review", [])->assertStatus(422);

        // Pelanggan lain dan teknisi tidak bisa mengulas.
        $this->actingAsApi($this->customer())->postJson("/api/orders/{$code}/review", ['rating' => 5])->assertNotFound();
        $this->actingAsApi($tech)->postJson("/api/orders/{$code}/review", ['rating' => 5])->assertForbidden();

        // Satu ulasan per pesanan.
        $this->actingAsApi($customer)->postJson("/api/orders/{$code}/review", ['rating' => 5])->assertCreated();
        $this->postJson("/api/orders/{$code}/review", ['rating' => 1])->assertStatus(409);
    }

    public function test_technician_sees_received_reviews_and_stats(): void
    {
        [$customer, $tech, $code] = $this->finishedOrder();
        $this->actingAsApi($tech)->postJson("/api/jobs/{$code}/accept")->assertOk();
        $this->finish($code);
        Order::where('code', $code)->update(['completed_at' => now()]);
        $this->actingAsApi($customer)->postJson("/api/orders/{$code}/review", ['rating' => 5, 'comment' => 'Mantap'])->assertCreated();

        $this->actingAsApi($tech)->getJson('/api/reviews/mine')
            ->assertOk()
            ->assertJsonPath('rating', 5)
            ->assertJsonPath('reviews_count', 1)
            ->assertJsonPath('reviews.0.comment', 'Mantap')
            ->assertJsonPath('reviews.0.service', Order::where('code', $code)->first()->service->name);

        $this->getJson('/api/jobs/earnings')
            ->assertOk()->assertJsonPath('rating', 5)->assertJsonPath('reviews_count', 1)->assertJsonPath('today_count', 1);

        $this->actingAsApi($customer)->getJson('/api/reviews/mine')->assertForbidden();
    }
}
