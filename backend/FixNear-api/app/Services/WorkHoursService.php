<?php

namespace App\Services;

use App\Models\DayOff;
use App\Models\User;
use App\Models\WorkHour;
use Carbon\CarbonInterface;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/** Jam kerja dan hari libur teknisi. Teknisi tanpa pengaturan memakai nilai bawaan di config/fixnear.php. */
class WorkHoursService
{
    /**
     * Jam kerja seminggu, kunci 1 (Senin) sampai 7 (Minggu).
     *
     * @return array<int, array{open: bool, opens_at: string, closes_at: string}>
     */
    public function week(int $techId): array
    {
        $rows = WorkHour::where('user_id', $techId)->get()->keyBy('weekday');
        $default = config('fixnear.work_hours');

        $week = [];
        foreach (range(1, 7) as $day) {
            $row = $rows->get($day);
            $week[$day] = $row
                ? ['open' => $row->is_open, 'opens_at' => $row->opens_at, 'closes_at' => $row->closes_at]
                : ['open' => in_array($day, $default['days'], true), 'opens_at' => $default['open'], 'closes_at' => $default['close']];
        }

        return $week;
    }

    /** Simpan jam kerja seminggu. @param array<int, array{weekday: int, is_open: bool, opens_at: string, closes_at: string}> $hours */
    public function save(User $tech, array $hours): void
    {
        DB::transaction(function () use ($tech, $hours) {
            foreach ($hours as $h) {
                WorkHour::updateOrCreate(
                    ['user_id' => $tech->id, 'weekday' => $h['weekday']],
                    ['is_open' => (bool) $h['is_open'], 'opens_at' => $h['opens_at'], 'closes_at' => $h['closes_at']],
                );
            }
        });
    }

    /** Hari libur khusus yang belum lewat. @return Collection<int, DayOff> */
    public function daysOff(int $techId): Collection
    {
        return DayOff::where('user_id', $techId)->whereDate('date', '>=', now()->toDateString())->orderBy('date')->get();
    }

    /**
     * Jam buka pada hari [day]: [buka, tutup] atau null bila libur (hari mingguan tutup atau libur khusus).
     *
     * @return array{0: CarbonInterface, 1: CarbonInterface}|null
     */
    public function window(int $techId, CarbonInterface $day): ?array
    {
        if (DayOff::where('user_id', $techId)->whereDate('date', $day->toDateString())->exists()) {
            return null;
        }
        $w = $this->week($techId)[$day->dayOfWeekIso];
        if (! $w['open']) {
            return null;
        }

        return [
            $day->copy()->setTimeFromTimeString($w['opens_at']),
            $day->copy()->setTimeFromTimeString($w['closes_at']),
        ];
    }
}
