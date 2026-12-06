<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\CategorySeeder;
use Database\Seeders\ServiceSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

abstract class ApiTestCase extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([CategorySeeder::class, ServiceSeeder::class]);
    }

    protected function customer(array $attrs = []): User
    {
        return User::factory()->create($attrs);
    }

    protected function technician(array $profile = [], array $attrs = []): User
    {
        return User::factory()->technician($profile)->create($attrs);
    }

    protected function actingAsApi(User $user): static
    {
        Sanctum::actingAs($user);

        return $this;
    }

    /** Pesanan siap-kirim untuk layanan Cuci AC di dekat teknisi demo. */
    protected function orderPayload(array $override = []): array
    {
        return $override + [
            'service' => 'cuci-ac-split',
            'package' => 'Standar',
            'units' => 1,
            'address' => 'Jl. Diponegoro 45',
            'latitude' => -7.2756,
            'longitude' => 112.7416,
            'asap' => true,
            'payment' => 'QRIS',
        ];
    }
}
