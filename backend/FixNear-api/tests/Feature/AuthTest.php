<?php

namespace Tests\Feature;

use App\Models\User;

class AuthTest extends ApiTestCase
{
    public function test_register_customer_normalizes_whatsapp_and_returns_token(): void
    {
        $this->postJson('/api/register/customer', [
            'name' => 'Rina', 'email' => 'Rina@Example.com', 'whatsapp' => '0812-3456-7890', 'password' => 'password123',
        ])->assertCreated()
            ->assertJsonPath('user.role', 'customer')
            ->assertJsonPath('user.email', 'rina@example.com')
            ->assertJsonPath('user.whatsapp', '6281234567890')
            ->assertJsonStructure(['token']);
    }

    public function test_validation_errors_use_one_message_per_field(): void
    {
        $this->postJson('/api/register/customer', ['name' => '', 'email' => 'x', 'whatsapp' => '1', 'password' => '1'])
            ->assertStatus(422)
            ->assertJsonPath('message', 'Data belum valid')
            ->assertJsonPath('errors.password', 'Minimal 8 karakter')
            ->assertJsonPath('errors.email', 'Format email belum benar');
    }

    public function test_duplicate_email_is_rejected(): void
    {
        $this->customer(['email' => 'a@b.com']);

        $this->postJson('/api/register/customer', [
            'name' => 'A', 'email' => 'a@b.com', 'whatsapp' => '081234567890', 'password' => 'password123',
        ])->assertStatus(422)->assertJsonPath('errors.email', 'Email sudah terdaftar');
    }

    public function test_register_technician_creates_profile_and_requires_location(): void
    {
        $payload = [
            'name' => 'Wahyu', 'email' => 'w@t.com', 'whatsapp' => '081234567890', 'password' => 'password123',
            'business_name' => 'Wahyu Listrik', 'category' => 'Listrik', 'description' => 'Listrik rumah',
            'rate_from' => '70.000', 'address' => 'Jl. A', 'area' => 'Surabaya',
        ];

        $this->postJson('/api/register/technician', $payload)
            ->assertStatus(422)->assertJsonPath('errors.latitude', 'Lokasi usaha wajib dipilih');

        $this->postJson('/api/register/technician', $payload + ['latitude' => -7.27, 'longitude' => 112.74])
            ->assertCreated()->assertJsonPath('user.role', 'technician');

        $this->assertDatabaseHas('technician_profiles', ['business_name' => 'Wahyu Listrik', 'rate_from' => 70000, 'online' => true]);
    }

    public function test_login_me_and_logout(): void
    {
        $user = $this->customer(['email' => 'rina@example.com', 'password' => 'password123']);

        $this->postJson('/api/login', ['email' => 'rina@example.com', 'password' => 'salah'])
            ->assertStatus(401)->assertJsonPath('message', 'Email atau password salah');

        $token = $this->postJson('/api/login', ['email' => 'rina@example.com', 'password' => 'password123'])
            ->assertOk()->json('token');

        $this->withToken($token)->getJson('/api/me')->assertOk()->assertJsonPath('user.id', $user->id);

        $this->withToken($token)->postJson('/api/logout')->assertOk();
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_api_answers_json_even_without_accept_header(): void
    {
        // Aplikasi Flutter tidak mengirim "Accept: application/json".
        $this->get('/api/me')->assertStatus(401)->assertJsonPath('message', 'Token diperlukan');
        $this->get('/api/tidak-ada')->assertStatus(404)->assertJsonPath('message', 'Endpoint tidak ditemukan');
    }

    public function test_role_middleware_blocks_wrong_role(): void
    {
        $this->actingAsApi($this->technician())->postJson('/api/orders', [])->assertForbidden();
        $this->actingAsApi($this->customer())->getJson('/api/jobs')->assertForbidden();
    }

    public function test_customer_saved_location_survives_relogin(): void
    {
        $customer = $this->customer();
        $this->actingAsApi($customer)->getJson('/api/me')->assertJsonMissingPath('location');

        $this->putJson('/api/me/location', [
            'address' => 'Jl. Ketintang No. 10, Surabaya', 'area' => 'Gayungan',
            'latitude' => -7.3123, 'longitude' => 112.7283,
        ])->assertOk()->assertJsonPath('location.address', 'Jl. Ketintang No. 10, Surabaya');

        $this->getJson('/api/me')
            ->assertJsonPath('location.area', 'Gayungan')
            ->assertJsonPath('location.latitude', -7.3123);

        $this->putJson('/api/me/location', ['address' => 'x'])->assertStatus(422);
        $this->actingAsApi($this->technician())->putJson('/api/me/location', [
            'address' => 'x', 'latitude' => 1, 'longitude' => 1,
        ])->assertForbidden();
    }
}
