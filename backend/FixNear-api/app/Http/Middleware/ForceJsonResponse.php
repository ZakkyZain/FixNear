<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Semua rute /api dijawab sebagai JSON walau klien (mis. aplikasi Flutter) tidak mengirim
 * "Accept: application/json". Tanpa ini Laravel mengira permintaan dari browser dan mencoba redirect.
 */
class ForceJsonResponse
{
    public function handle(Request $request, Closure $next): Response
    {
        $request->headers->set('Accept', 'application/json');

        return $next($request);
    }
}
