<?php

namespace App\Support;

class Geo
{
    /** Jarak garis lurus dua koordinat, dalam kilometer (rumus haversine). */
    public static function distanceKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);
        $a = sin($dLat / 2) ** 2 + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;

        return 6371.0 * 2 * asin(min(1.0, sqrt($a)));
    }

    /** Perkiraan waktu tiba: kira-kira 10 km/jam di dalam kota + 3 menit persiapan. */
    public static function etaMinutes(float $km): int
    {
        return (int) round($km * 6) + 3;
    }
}
