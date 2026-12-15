<?php

namespace App\Http\Requests;

use Carbon\Carbon;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class ClaimWarrantyRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'reason' => ['required', 'string', 'max:100'],
            'description' => ['required', 'string', 'max:500'],
            'visit_at' => ['required', 'date_format:Y-m-d H:i'],
        ];
    }

    public function after(): array
    {
        return [function (Validator $validator) {
            if ($validator->errors()->has('visit_at')) {
                return;
            }
            $at = Carbon::createFromFormat('Y-m-d H:i', $this->input('visit_at'));
            if ($at < now()->addMinutes(30)) {
                $validator->errors()->add('visit_at', 'Jadwal kunjungan minimal 30 menit dari sekarang');
            } elseif ($at > now()->addDays(7)) {
                $validator->errors()->add('visit_at', 'Jadwal kunjungan maksimal 7 hari ke depan');
            }
        }];
    }

    public function messages(): array
    {
        return [
            'reason.required' => 'Pilih masalah yang dialami',
            'description.required' => 'Jelaskan masalahnya terlebih dahulu',
            'description.max' => 'Penjelasan maksimal 500 karakter',
            'visit_at.required' => 'Jadwal kunjungan wajib dipilih (format YYYY-MM-DD HH:MM)',
            'visit_at.date_format' => 'Jadwal kunjungan wajib dipilih (format YYYY-MM-DD HH:MM)',
        ];
    }
}
