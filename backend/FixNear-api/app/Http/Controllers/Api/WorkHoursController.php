<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\WorkHoursRequest;
use App\Models\DayOff;
use App\Models\User;
use App\Services\WorkHoursService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Jam kerja dan hari libur milik teknisi yang sedang masuk. */
class WorkHoursController extends Controller
{
    public function __construct(private WorkHoursService $hours) {}

    /** GET /work-hours */
    public function show(Request $request): JsonResponse
    {
        return response()->json($this->payload($request->user()));
    }

    /** PUT /work-hours  body: {hours: [{weekday, is_open, opens_at, closes_at} x7]} */
    public function update(WorkHoursRequest $request): JsonResponse
    {
        $this->hours->save($request->user(), $request->validated('hours'));

        return response()->json($this->payload($request->user()));
    }

    /** POST /days-off  body: {date: "YYYY-MM-DD", note?} */
    public function addDayOff(Request $request): JsonResponse
    {
        $data = $request->validate([
            'date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today', 'before_or_equal:'.now()->addYear()->toDateString()],
            'note' => ['nullable', 'string', 'max:80'],
        ], [
            'date.required' => 'Pilih tanggal libur',
            'date.after_or_equal' => 'Tanggal libur tidak boleh sudah lewat',
            'date.before_or_equal' => 'Tanggal libur maksimal 1 tahun ke depan',
        ]);
        DayOff::updateOrCreate(['user_id' => $request->user()->id, 'date' => $data['date']], ['note' => $data['note'] ?? null]);

        return response()->json($this->payload($request->user()), 201);
    }

    /** DELETE /days-off/{date} */
    public function removeDayOff(Request $request, string $date): JsonResponse
    {
        DayOff::where('user_id', $request->user()->id)->whereDate('date', $date)->delete();

        return response()->json($this->payload($request->user()));
    }

    private function payload(User $tech): array
    {
        return [
            'hours' => collect($this->hours->week($tech->id))->map(fn (array $w, int $day) => [
                'weekday' => $day, 'is_open' => $w['open'], 'opens_at' => $w['opens_at'], 'closes_at' => $w['closes_at'],
            ])->values(),
            'days_off' => $this->hours->daysOff($tech->id)->map(fn (DayOff $d) => [
                'date' => $d->date->format('Y-m-d'), 'note' => $d->note,
            ])->values(),
        ];
    }
}
