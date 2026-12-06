<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class SetOnlineRequest extends FormRequest
{
    public function rules(): array
    {
        return ['online' => ['required', 'boolean']];
    }

    public function messages(): array
    {
        return ['online.required' => 'Nilai online wajib diisi', 'online.boolean' => 'Nilai online wajib diisi'];
    }
}
