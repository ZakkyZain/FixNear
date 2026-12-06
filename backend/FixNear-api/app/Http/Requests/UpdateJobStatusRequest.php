<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateJobStatusRequest extends FormRequest
{
    public function rules(): array
    {
        return ['status' => ['required', Rule::in(['on_the_way', 'working', 'done'])]];
    }

    public function messages(): array
    {
        return [
            'status.required' => 'status harus on_the_way, working, atau done',
            'status.in' => 'status harus on_the_way, working, atau done',
        ];
    }
}
