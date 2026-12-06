<?php

namespace App\Enums;

enum OrderStatus: string
{
    case Searching = 'searching';
    case Scheduled = 'scheduled';
    case OnTheWay = 'on_the_way';
    case Working = 'working';
    case Done = 'done';
    case Cancelled = 'cancelled';

    /** Status yang masih berjalan. */
    public static function active(): array
    {
        return [self::Searching, self::Scheduled, self::OnTheWay, self::Working];
    }

    public static function finished(): array
    {
        return [self::Done, self::Cancelled];
    }

    public function isActive(): bool
    {
        return in_array($this, self::active(), true);
    }

    /** Label untuk pelanggan. */
    public function label(): string
    {
        return match ($this) {
            self::Searching => 'Mencari teknisi',
            self::Scheduled => 'Terjadwal',
            self::OnTheWay => 'Menuju lokasi',
            self::Working => 'Dikerjakan',
            self::Done => 'Selesai',
            self::Cancelled => 'Dibatalkan',
        };
    }

    /** Label untuk teknisi. */
    public function jobLabel(): string
    {
        return match ($this) {
            self::Searching => 'Masuk',
            self::Scheduled => 'Diterima',
            default => $this->label(),
        };
    }
}
