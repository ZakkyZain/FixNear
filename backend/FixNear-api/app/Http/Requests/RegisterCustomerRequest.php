<?php

namespace App\Http\Requests;

use App\Http\Requests\Concerns\NormalizesWhatsapp;
use Illuminate\Foundation\Http\FormRequest;

class RegisterCustomerRequest extends FormRequest
{
    use NormalizesWhatsapp;

    protected function prepareForValidation(): void
    {
        $this->merge([
            'name' => is_string($this->name) ? trim($this->name) : $this->name,
            'email' => is_string($this->email) ? strtolower(trim($this->email)) : $this->email,
            'whatsapp' => $this->normalizeWhatsapp($this->whatsapp),
        ]);
    }

    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:100'],
            'email' => ['required', 'email:strict', 'max:150', 'unique:users,email'],
            'whatsapp' => ['required', 'regex:/^62\d{8,12}$/'],
            'password' => ['required', 'string', 'min:8', 'max:100'],
        ];
    }

    public function messages(): array
    {
        return [
            'name.required' => 'Nama lengkap wajib diisi',
            'email.required' => 'Email wajib diisi',
            'email.email' => 'Format email belum benar',
            'email.unique' => 'Email sudah terdaftar',
            'whatsapp.required' => 'Nomor WhatsApp wajib diisi',
            'whatsapp.regex' => 'Nomor WhatsApp belum benar',
            'password.required' => 'Password wajib diisi',
            'password.min' => 'Minimal 8 karakter',
        ];
    }
}
