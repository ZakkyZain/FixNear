<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Support\Media;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

class MediaController extends Controller
{
    /** GET /media/{folder}/{file} - gambar publik dari disk "public" (tanpa storage:link). */
    public function show(string $folder, string $file): BinaryFileResponse
    {
        if (! in_array($folder, Media::FOLDERS, true) || ! preg_match(Media::pattern($folder), $file)) {
            abort(404, 'Gambar tidak ditemukan');
        }
        $disk = Storage::disk('public');
        if (! $disk->exists("{$folder}/{$file}")) {
            abort(404, 'Gambar tidak ditemukan');
        }

        return response()->file($disk->path("{$folder}/{$file}"), [
            'Cache-Control' => 'public, max-age=31536000, immutable',
        ]);
    }
}
