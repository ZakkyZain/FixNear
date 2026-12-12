<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class WorkHoursRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'hours' => ['required', 'array', 'size:7'],
            'hours.*.weekday' => ['required', 'integer', 'between:1,7', 'distinct'],
            'hours.*.is_open' => ['required', 'boolean'],
            'hours.*.opens_at' => ['required', 'date_format:H:i'],
            'hours.*.closes_at' => ['required', 'date_format:H:i'],
        ];
    }

    public function after(): array
    {
        return [function (Validator $v) {
            foreach ((array) $this->input('hours', []) as $i => $h) {
                if (($h['is_open'] ?? false) && isset($h['opens_at'], $h['closes_at']) && $h['closes_at'] <= $h['opens_at']) {
                    $v->errors()->add("hours.$i.closes_at", 'Jam tutup harus setelah jam buka');
                }
            }
        }];
    }

    public function messages(): array
    {
        return [
            'hours.required' => 'Jam kerja wajib diisi',
            'hours.size' => 'Jam kerja harus untuk 7 hari',
            'hours.*.opens_at.date_format' => 'Format jam buka salah (HH:MM)',
            'hours.*.closes_at.date_format' => 'Format jam tutup salah (HH:MM)',
        ];
    }
}
