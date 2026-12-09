<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class TechnicianServiceRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:120'],
            'price' => ['required', 'integer', 'between:1000,50000000'],
            'minutes' => ['nullable', 'integer', 'between:5,1440'],
            'description' => ['nullable', 'string', 'max:500'],
        ];
    }

    public function messages(): array
    {
        return [
            'name.required' => 'Nama layanan wajib diisi',
            'name.max' => 'Nama layanan maksimal 120 karakter',
            'price.required' => 'Harga wajib diisi',
            'price.integer' => 'Harga harus berupa angka',
            'price.between' => 'Harga harus antara Rp 1.000 dan Rp 50.000.000',
            'minutes.between' => 'Durasi harus 5 sampai 1440 menit',
            'description.max' => 'Deskripsi maksimal 500 karakter',
        ];
    }
}
