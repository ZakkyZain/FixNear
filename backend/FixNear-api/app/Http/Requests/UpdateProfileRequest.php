<?php

namespace App\Http\Requests;

use App\Http\Requests\Concerns\NormalizesWhatsapp;
use Illuminate\Foundation\Http\FormRequest;

class UpdateProfileRequest extends FormRequest
{
    use NormalizesWhatsapp;

    protected function prepareForValidation(): void
    {
        $this->merge([
            'name' => is_string($this->name) ? trim($this->name) : $this->name,
            'whatsapp' => $this->normalizeWhatsapp($this->whatsapp),
            'rate_from' => is_string($this->rate_from) || is_int($this->rate_from)
                ? (int) preg_replace('/\D/', '', (string) $this->rate_from)
                : 0,
        ]);
    }

    public function rules(): array
    {
        $rules = [
            'name' => ['required', 'string', 'max:100'],
            'whatsapp' => ['required', 'regex:/^62\d{8,12}$/'],
        ];

        return $this->user()->isTechnician()
            ? $rules + RegisterTechnicianRequest::profileRulesFor(false)
            : $rules;
    }

    public function messages(): array
    {
        return [
            'name.required' => 'Nama lengkap wajib diisi',
            'whatsapp.required' => 'Nomor WhatsApp wajib diisi',
            'whatsapp.regex' => 'Nomor WhatsApp belum benar',
        ] + RegisterTechnicianRequest::profileMessages();
    }
}
