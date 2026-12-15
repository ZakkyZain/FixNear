<?php

namespace Tests\Feature;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

class ProfilePhotoTest extends ApiTestCase
{
    public function test_profile_photo_can_be_deleted(): void
    {
        Storage::fake('public');
        $user = $this->customer();
        $this->actingAsApi($user)->post('/api/me/photo', ['photo' => UploadedFile::fake()->image('a.png', 600, 600)])->assertOk();
        $file = $user->fresh()->photo;

        $this->deleteJson('/api/me/photo')->assertOk()->assertJsonPath('user.photo_url', null);

        Storage::disk('public')->assertMissing("avatars/{$file}");
        $this->assertNull($user->fresh()->photo);
        $this->deleteJson('/api/me/photo')->assertOk();
    }
}
