<?php

namespace App\Support;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

/**
 * Gambar disimpan di server (disk "public": storage/app/public/{avatars,orders,services,promos}) dan
 * dilayani lewat GET /api/media/{folder}/{file}, jadi tidak perlu `storage:link`.
 */
class Media
{
    public const FOLDERS = ['avatars', 'orders', 'services', 'promos'];

    public static function url(string $folder, ?string $file): ?string
    {
        return $file ? url("/api/media/{$folder}/{$file}") : null;
    }

    /** Gambar bawaan per kategori: storage/app/public/services/{slug-kategori}.jpg (mis. servis-ac.jpg), bila ada. */
    public static function categoryDefault(string $category): ?string
    {
        $file = Str::slug($category).'.jpg';

        return Storage::disk('public')->exists("services/{$file}") ? self::url('services', $file) : null;
    }

    /** Simpan dengan nama acak (ekstensi diambil dari isi file, bukan dari nama kiriman klien). */
    public static function store(UploadedFile $file, string $folder): string
    {
        $ext = match ($file->getMimeType()) {
            'image/png' => 'png',
            'image/webp' => 'webp',
            default => 'jpg',
        };
        $name = Str::lower(Str::random(32)).'.'.$ext;
        Storage::disk('public')->putFileAs($folder, $file, $name);

        return $name;
    }

    public static function delete(string $folder, ?string $file): void
    {
        if ($file) {
            Storage::disk('public')->delete("{$folder}/{$file}");
        }
    }

    /** Pola nama file yang boleh dilayani, per folder (mencegah path traversal). */
    public static function pattern(string $folder): string
    {
        return $folder === 'services'
            ? '/^[a-z0-9][a-z0-9._-]{0,90}\.(jpg|jpeg|png|webp)$/'
            : '/^[a-z0-9]{32}\.(jpg|png|webp)$/';
    }
}
