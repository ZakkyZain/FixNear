<?php

namespace App\Http\Requests\Concerns;

trait NormalizesWhatsapp
{
    /** Nomor WhatsApp disimpan dalam format 62xxxxxxxxxx. Mengembalikan teks asli bila tidak valid. */
    protected function normalizeWhatsapp(mixed $value): mixed
    {
        if (! is_string($value)) {
            return $value;
        }
        $digits = preg_replace('/\D/', '', $value);
        if ($digits === '' || strlen($digits) < 9 || strlen($digits) > 13) {
            return $digits === '' ? '' : $digits;
        }
        if (str_starts_with($digits, '0')) {
            return '62'.substr($digits, 1);
        }

        return str_starts_with($digits, '62') ? $digits : '62'.$digits;
    }
}
