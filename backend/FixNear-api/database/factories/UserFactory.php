<?php

namespace Database\Factories;

use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/**
 * @extends Factory<User>
 */
class UserFactory extends Factory
{
    protected static ?string $password;

    public function definition(): array
    {
        return [
            'name' => fake()->name(),
            'email' => fake()->unique()->safeEmail(),
            'whatsapp' => '628'.fake()->numerify('##########'),
            'email_verified_at' => now(),
            'password' => static::$password ??= Hash::make('password'),
            'remember_token' => Str::random(10),
        ];
    }

    public function configure(): static
    {
        // role dan status tidak mass-assignable, jadi diisi setelah make/sebelum simpan.
        return $this->afterMaking(function (User $user) {
            $user->role ??= User::CUSTOMER;
            $user->status ??= 'active';
        });
    }

    public function technician(array $profile = []): static
    {
        return $this->afterMaking(fn (User $u) => $u->role = User::TECHNICIAN)
            ->afterCreating(fn (User $u) => $u->technicianProfile()->create($profile + [
                'business_name' => 'Usaha '.$u->name,
                'category' => 'Servis AC',
                'description' => 'Servis profesional.',
                'rate_from' => 65000,
                'address' => 'Jl. Contoh 1, Surabaya',
                'area' => 'Surabaya Pusat',
                'latitude' => -7.2700,
                'longitude' => 112.7466,
            ]));
    }

    public function unverified(): static
    {
        return $this->state(fn (array $attributes) => ['email_verified_at' => null]);
    }
}
