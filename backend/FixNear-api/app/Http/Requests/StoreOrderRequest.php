<?php

namespace App\Http\Requests;

use Carbon\Carbon;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class StoreOrderRequest extends FormRequest
{
    protected function prepareForValidation(): void
    {
        $this->merge([
            'asap' => filter_var($this->input('asap', true), FILTER_VALIDATE_BOOLEAN),
            'voucher' => is_string($this->voucher) ? strtoupper(trim($this->voucher)) : $this->voucher,
        ]);
    }

    public function rules(): array
    {
        return [
            'service' => ['required', 'string', Rule::exists('services', 'slug')],
            'package' => ['nullable', 'string', 'max:40'],
            'units' => ['nullable', 'integer', 'between:1,10'],
            'technician_id' => ['nullable', 'integer'],
            'address' => ['required', 'string', 'max:255'],
            'landmark' => ['nullable', 'string', 'max:120'],
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'asap' => ['boolean'],
            'scheduled_at' => ['exclude_if:asap,true', 'required', 'date_format:Y-m-d H:i'],
            'notes' => ['nullable', 'string', 'max:500'],
            'payment' => ['required', Rule::in(config('fixnear.payments'))],
            'voucher' => ['nullable', 'string', 'max:20', Rule::in(array_keys(config('fixnear.vouchers')))],
        ];
    }

    /** Jadwal minimal 30 menit lagi dan maksimal 7 hari ke depan. */
    public function after(): array
    {
        return [function (Validator $validator) {
            if ($this->boolean('asap') || $validator->errors()->has('scheduled_at')) {
                return;
            }
            $at = Carbon::createFromFormat('Y-m-d H:i', $this->input('scheduled_at'));
            if ($at < now()->addMinutes(30)) {
                $validator->errors()->add('scheduled_at', 'Jadwal minimal 30 menit dari sekarang');
            } elseif ($at > now()->addDays(7)) {
                $validator->errors()->add('scheduled_at', 'Jadwal maksimal 7 hari ke depan');
            }
        }];
    }

    public function messages(): array
    {
        return [
            'service.required' => 'Layanan tidak ditemukan',
            'service.exists' => 'Layanan tidak ditemukan',
            'units.between' => 'Jumlah unit harus 1 sampai 10',
            'units.integer' => 'Jumlah unit harus 1 sampai 10',
            'address.required' => 'Alamat wajib diisi',
            'landmark.max' => 'Patokan terlalu panjang',
            'latitude.required' => 'Lokasi pesanan wajib dipilih',
            'longitude.required' => 'Lokasi pesanan wajib dipilih',
            'scheduled_at.required' => 'Jadwal wajib dipilih (format YYYY-MM-DD HH:MM)',
            'scheduled_at.date_format' => 'Jadwal wajib dipilih (format YYYY-MM-DD HH:MM)',
            'notes.max' => 'Catatan maksimal 500 karakter',
            'payment.required' => 'Pilih metode pembayaran',
            'payment.in' => 'Pilih metode pembayaran',
            'voucher.in' => 'Kode voucher tidak valid',
        ];
    }
}
