<?php

namespace App\Http\Requests;

use Illuminate\Validation\Rule;

class RegisterTechnicianRequest extends RegisterCustomerRequest
{
    protected function prepareForValidation(): void
    {
        parent::prepareForValidation();
        $this->merge([
            // Tarif dikirim apa adanya dari form, misalnya "50.000".
            'rate_from' => is_string($this->rate_from) || is_int($this->rate_from)
                ? (int) preg_replace('/\D/', '', (string) $this->rate_from)
                : 0,
        ]);
    }

    public function rules(): array
    {
        return parent::rules() + $this->profileRules(true);
    }

    /** Aturan profil teknisi; koordinat boleh dikosongkan saat edit profil. */
    public static function profileRulesFor(bool $requireLocation): array
    {
        return [
            'business_name' => ['required', 'string', 'max:120'],
            'category' => ['required', 'string', Rule::exists('categories', 'name')],
            'description' => ['required', 'string', 'max:2000'],
            'rate_from' => ['required', 'integer', 'min:1', 'max:100000000'],
            'address' => ['required', 'string', 'max:255'],
            'area' => ['required', 'string', 'max:100'],
            'latitude' => [$requireLocation ? 'required' : 'nullable', 'numeric', 'between:-90,90'],
            'longitude' => [$requireLocation ? 'required' : 'nullable', 'numeric', 'between:-180,180'],
        ];
    }

    protected function profileRules(bool $requireLocation): array
    {
        return self::profileRulesFor($requireLocation);
    }

    public function messages(): array
    {
        return parent::messages() + self::profileMessages();
    }

    public static function profileMessages(): array
    {
        return [
            'business_name.required' => 'Nama usaha wajib diisi',
            'category.required' => 'Pilih kategori keahlian',
            'category.exists' => 'Pilih kategori keahlian',
            'description.required' => 'Deskripsi jasa wajib diisi',
            'rate_from.required' => 'Tarif wajib diisi',
            'rate_from.min' => 'Tarif wajib diisi',
            'address.required' => 'Alamat wajib diisi',
            'area.required' => 'Wilayah layanan wajib diisi',
            'latitude.required' => 'Lokasi usaha wajib dipilih',
            'longitude.required' => 'Lokasi usaha wajib dipilih',
            'latitude.numeric' => 'Lokasi usaha wajib dipilih',
            'longitude.numeric' => 'Lokasi usaha wajib dipilih',
        ];
    }
}
