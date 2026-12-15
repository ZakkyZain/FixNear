<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Support\Facades\Http;

class GoogleLoginTest extends ApiTestCase
{
    private function fakeGoogle(string $aud): void
    {
        config(['services.google.client_ids' => 'web-id,android-id']);
        Http::fake([
            'oauth2.googleapis.com/*' => Http::response(['aud' => $aud]),
            'www.googleapis.com/*' => Http::response(['email' => 'Budi@gmail.com', 'email_verified' => true, 'name' => 'Budi']),
        ]);
    }

    public function test_google_login_creates_customer_once(): void
    {
        $this->fakeGoogle('web-id');

        $this->postJson('/api/login/google', ['access_token' => 't'])->assertOk()->assertJsonPath('user.email', 'budi@gmail.com');
        $this->postJson('/api/login/google', ['access_token' => 't'])->assertOk();

        $this->assertSame(1, User::where('email', 'budi@gmail.com')->count());
    }

    public function test_token_from_another_app_is_rejected(): void
    {
        $this->fakeGoogle('app-lain');

        $this->postJson('/api/login/google', ['access_token' => 't'])->assertUnauthorized();
        $this->assertDatabaseMissing('users', ['email' => 'budi@gmail.com']);
    }
}
