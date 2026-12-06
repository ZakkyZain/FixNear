<?php

namespace App\Http\Requests;

use Carbon\Carbon;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class RescheduleOrderRequest extends FormRequest
{
    public function rules(): array
    {
        return ['scheduled_at' => ['required', 'date_format:Y-m-d H:i']];
    }

    public function after(): array
    {
        return [function (Validator $validator) {
            if ($validator->errors()->has('scheduled_at')) {
                return;
            }
            $at = Carbon::createFromFormat('Y-m-d H:i', $this->input('scheduled_at'));
            if ($at < now()->addMinutes(30)) {
                $validator->errors()->add('scheduled_at', 'Jadwal minimal 30 menit dari sekarang');
            } elseif ($at > now()->addDays(7)) {
                $validator->errors()->add('scheduled_at', 'Jadwal maksimal 7 hari ke depan');
            }
        }];
    }

    public function messages(): array
    {
        return [
            'scheduled_at.required' => 'Jadwal wajib dipilih (format YYYY-MM-DD HH:MM)',
            'scheduled_at.date_format' => 'Jadwal wajib dipilih (format YYYY-MM-DD HH:MM)',
        ];
    }
}
