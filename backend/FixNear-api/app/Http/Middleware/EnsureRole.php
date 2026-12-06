<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Pemakaian: ->middleware('role:customer') atau 'role:technician'. */
class EnsureRole
{
    public function handle(Request $request, Closure $next, string $role): Response
    {
        $user = $request->user();

        if (! $user || $user->role !== $role) {
            abort(403, $role === 'technician'
                ? 'Hanya teknisi yang bisa melakukan ini'
                : 'Hanya customer yang bisa melakukan ini');
        }
        if ($role === 'technician' && ! $user->technicianProfile) {
            abort(403, 'Profil teknisi belum lengkap');
        }

        return $next($request);
    }
}
