<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class WithdrawRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'amount' => ['required', 'integer', 'min:'.config('fixnear.min_withdraw')],
            'bank' => ['required', Rule::in(config('fixnear.banks'))],
            'account_number' => ['required', 'regex:/^\d{6,20}$/'],
            'account_name' => ['required', 'string', 'max:80'],
        ];
    }

    public function messages(): array
    {
        $min = number_format((int) config('fixnear.min_withdraw'), 0, ',', '.');

        return [
            'amount.required' => 'Masukkan jumlah penarikan',
            'amount.integer' => 'Jumlah penarikan harus berupa angka',
            'amount.min' => "Minimal penarikan Rp {$min}",
            'bank.required' => 'Pilih bank atau e-wallet tujuan',
            'bank.in' => 'Pilih bank atau e-wallet tujuan',
            'account_number.required' => 'Nomor rekening wajib diisi',
            'account_number.regex' => 'Nomor rekening harus 6 sampai 20 angka',
            'account_name.required' => 'Nama pemilik rekening wajib diisi',
        ];
    }
}
