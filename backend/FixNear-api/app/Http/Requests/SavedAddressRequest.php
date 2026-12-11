<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class SavedAddressRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'label' => ['required', 'string', 'max:30'],
            'address' => ['required', 'string', 'max:255'],
            'landmark' => ['nullable', 'string', 'max:120'],
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'is_default' => ['sometimes', 'boolean'],
        ];
    }

    public function messages(): array
    {
        return [
            'label.required' => 'Nama alamat wajib diisi',
            'address.required' => 'Alamat wajib diisi',
            'latitude.required' => 'Pilih lokasi di peta',
            'longitude.required' => 'Pilih lokasi di peta',
        ];
    }
}
