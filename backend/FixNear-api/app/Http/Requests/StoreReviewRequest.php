<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreReviewRequest extends FormRequest
{
    public const TAGS = ['Tepat waktu', 'Rapi', 'Ramah', 'Harga sesuai', 'Penjelasan jelas'];

    protected function prepareForValidation(): void
    {
        if (is_string($this->input('comment'))) {
            $this->merge(['comment' => trim($this->input('comment'))]);
        }
    }

    public function rules(): array
    {
        return [
            'rating' => ['required', 'integer', 'between:1,5'],
            'comment' => ['nullable', 'string', 'max:500'],
            'anonymous' => ['nullable', 'boolean'],
            'tags' => ['nullable', 'array', 'max:5'],
            'tags.*' => ['string', Rule::in(self::TAGS)],
        ];
    }

    public function messages(): array
    {
        return [
            'rating.required' => 'Beri rating bintang dulu',
            'rating.integer' => 'Rating tidak valid',
            'rating.between' => 'Rating harus 1 sampai 5',
            'comment.max' => 'Ulasan maksimal 500 karakter',
            'comment.string' => 'Ulasan tidak valid',
            'anonymous.boolean' => 'Pilihan anonim tidak valid',
            'tags.array' => 'Label tidak valid',
            'tags.max' => 'Maksimal 5 label',
            'tags.*.in' => 'Label tidak dikenal',
            'tags.*.string' => 'Label tidak valid',
        ];
    }
}
