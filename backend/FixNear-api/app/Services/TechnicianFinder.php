<?php

namespace App\Services;

use App\Enums\OrderStatus;
use App\Models\User;
use App\Support\Geo;
use Illuminate\Support\Collection;

class TechnicianFinder
{
    /**
     * Teknisi aktif dalam radius, diurutkan dari yang terdekat.
     * Tiap user membawa rating_avg, reviews_count, dan busy_count (job on_the_way/working).
     *
     * @return Collection<int, array{user: User, km: float}>
     */
    public function near(float $lat, float $lng, ?string $category, float $radiusKm): Collection
    {
        return $this->query($category)->get()
            ->map(fn (User $u) => [
                'user' => $u,
                'km' => Geo::distanceKm($lat, $lng, $u->technicianProfile->latitude, $u->technicianProfile->longitude),
            ])
            ->filter(fn (array $row) => $row['km'] <= $radiusKm)
            ->sortBy('km')
            ->values();
    }

    public function find(int $id, ?string $category = null): ?User
    {
        return $this->query($category)->whereKey($id)->first();
    }

    /** Teknisi bisa dipilih bila online dan tidak sedang di perjalanan/mengerjakan order lain. */
    public function isAvailable(User $tech): bool
    {
        return $tech->technicianProfile->online && (int) $tech->busy_count === 0;
    }

    private function query(?string $category)
    {
        return User::query()
            ->where('role', User::TECHNICIAN)
            ->where('status', 'active')
            ->whereHas('technicianProfile', fn ($q) => $category !== null ? $q->where('category', $category) : $q)
            ->with('technicianProfile')
            ->withAvg('reviewsReceived as rating_avg', 'rating')
            ->withCount('reviewsReceived as reviews_count')
            ->withCount(['jobs as busy_count' => fn ($q) => $q->whereIn('status', [
                OrderStatus::OnTheWay->value,
                OrderStatus::Working->value,
            ])]);
    }
}
