<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class SendMessageRequest extends FormRequest
{
    protected function prepareForValidation(): void
    {
        if (is_string($this->input('body'))) {
            $this->merge(['body' => trim($this->input('body'))]);
        }
    }

    public function rules(): array
    {
        return ['body' => ['required', 'string', 'max:1000']];
    }

    public function messages(): array
    {
        return [
            'body.required' => 'Pesan tidak boleh kosong',
            'body.string' => 'Pesan tidak valid',
            'body.max' => 'Pesan maksimal 1000 karakter',
        ];
    }
}
