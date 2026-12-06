<?php

namespace App\Support;

use Carbon\CarbonInterface;

class ScheduleLabel
{
    private const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

    /** "Hari ini, secepatnya" | "Besok, 15.00" | "Lusa, 09.00" | "5 Des, 13.00" */
    public static function make(bool $asap, ?CarbonInterface $at): string
    {
        if ($asap || ! $at) {
            return 'Hari ini, secepatnya';
        }
        $days = (int) now()->startOfDay()->diffInDays($at->copy()->startOfDay(), false);
        $day = match (true) {
            $days === 0 => 'Hari ini',
            $days === 1 => 'Besok',
            $days === 2 => 'Lusa',
            default => $at->day.' '.self::MONTHS[$at->month - 1],
        };

        return $day.', '.$at->format('H.i');
    }

    /** "Budi Santoso" -> "Budi S." */
    public static function reviewer(string $name): string
    {
        $parts = preg_split('/\s+/', trim($name)) ?: [$name];
        if (count($parts) < 2) {
            return $parts[0];
        }

        return $parts[0].' '.mb_strtoupper(mb_substr($parts[1], 0, 1)).'.';
    }
}
