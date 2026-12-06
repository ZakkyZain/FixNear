<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UploadProfilePhotoRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'photo' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:'.config('fixnear.photo_max_kb')],
        ];
    }

    public function messages(): array
    {
        return [
            'photo.required' => 'Foto wajib dipilih',
            'photo.image' => 'Foto harus berformat JPG, PNG, atau WebP',
            'photo.mimes' => 'Foto harus berformat JPG, PNG, atau WebP',
            'photo.max' => 'Ukuran foto maksimal 2 MB',
            'photo.uploaded' => 'Ukuran foto maksimal 2 MB',
        ];
    }
}
