<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UploadOrderPhotosRequest extends FormRequest
{
    public function rules(): array
    {
        $max = (int) config('fixnear.order_photo_max');

        return [
            'photos' => ['required', 'array', 'min:1', 'max:'.$max],
            'photos.*' => ['image', 'mimes:jpg,jpeg,png,webp', 'max:'.config('fixnear.photo_max_kb')],
        ];
    }

    public function messages(): array
    {
        $max = (int) config('fixnear.order_photo_max');

        return [
            'photos.required' => 'Foto wajib dipilih',
            'photos.max' => "Maksimal {$max} foto per pesanan",
            'photos.*.image' => 'Foto harus berformat JPG, PNG, atau WebP',
            'photos.*.mimes' => 'Foto harus berformat JPG, PNG, atau WebP',
            'photos.*.max' => 'Ukuran tiap foto maksimal 2 MB',
            'photos.*.uploaded' => 'Ukuran tiap foto maksimal 2 MB',
        ];
    }

    /** Foto dikirim sebagai photos[] (atau satu file bernama photo). */
    protected function prepareForValidation(): void
    {
        if (! $this->hasFile('photos') && $this->hasFile('photo')) {
            $this->files->set('photos', [$this->file('photo')]);
        }
    }
}
