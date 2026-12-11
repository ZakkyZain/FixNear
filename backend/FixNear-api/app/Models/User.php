<?php

namespace App\Models;

use App\Support\Media;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

// role dan status sengaja tidak mass-assignable: selalu diisi eksplisit oleh kode.
#[Fillable(['name', 'email', 'whatsapp', 'password', 'photo'])]
#[Hidden(['password', 'remember_token'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    public const CUSTOMER = 'customer';

    public const TECHNICIAN = 'technician';

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
        ];
    }

    public function isTechnician(): bool
    {
        return $this->role === self::TECHNICIAN;
    }

    public function isCustomer(): bool
    {
        return $this->role === self::CUSTOMER;
    }

    public function photoUrl(): ?string
    {
        return Media::url('avatars', $this->photo);
    }

    public function savedAddresses(): HasMany
    {
        return $this->hasMany(SavedAddress::class);
    }

    /** Teknisi yang ditandai favorit oleh pelanggan ini. */
    public function favoriteTechnicians(): BelongsToMany
    {
        return $this->belongsToMany(self::class, 'favorite_technicians', 'user_id', 'technician_id')->withTimestamps();
    }

    public function technicianProfile(): HasOne
    {
        return $this->hasOne(TechnicianProfile::class);
    }

    /** Pesanan yang dibuat user ini sebagai pelanggan. */
    public function orders(): HasMany
    {
        return $this->hasMany(Order::class, 'customer_id');
    }

    /** Pekerjaan yang ditugaskan ke user ini sebagai teknisi. */
    public function jobs(): HasMany
    {
        return $this->hasMany(Order::class, 'technician_id');
    }

    public function reviewsReceived(): HasMany
    {
        return $this->hasMany(Review::class, 'technician_id');
    }
}
