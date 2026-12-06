<?php

use App\Http\Middleware\EnsureRole;
use App\Http\Middleware\ForceJsonResponse;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\Exception\MethodNotAllowedHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Symfony\Component\HttpKernel\Exception\TooManyRequestsHttpException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias(['role' => EnsureRole::class]);
        $middleware->api(prepend: [ForceJsonResponse::class]);
        // API tidak punya halaman login: tamu ditolak dengan 401 JSON, bukan redirect.
        $middleware->redirectGuestsTo(fn (Request $request) => null);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );

        // Format galat yang dipakai aplikasi Flutter: {"message": "...", "errors": {"field": "pesan"}}
        // (satu pesan per kolom, bukan array seperti bawaan Laravel).
        $exceptions->render(function (ValidationException $e, Request $request) {
            if (! $request->is('api/*')) {
                return null;
            }
            $errors = collect($e->errors())->map(fn ($messages) => $messages[0])->all();

            return response()->json(['message' => 'Data belum valid', 'errors' => $errors], 422);
        });

        $exceptions->render(function (AuthenticationException $e, Request $request) {
            if (! $request->is('api/*')) {
                return null;
            }
            $hasToken = $request->bearerToken() !== null;

            return response()->json([
                'message' => $hasToken ? 'Token tidak valid atau sudah kedaluwarsa' : 'Token diperlukan',
            ], 401);
        });

        $exceptions->render(function (NotFoundHttpException $e, Request $request) {
            if (! $request->is('api/*')) {
                return null;
            }
            // abort(404, 'pesan khusus') dibiarkan; sisanya (rute/model tak ada) diseragamkan.
            $custom = $e->getMessage() !== ''
                && ! str_starts_with($e->getMessage(), 'The route')
                && ! str_starts_with($e->getMessage(), 'No query results');

            return response()->json(['message' => $custom ? $e->getMessage() : 'Endpoint tidak ditemukan'], 404);
        });

        $exceptions->render(function (MethodNotAllowedHttpException $e, Request $request) {
            return $request->is('api/*') ? response()->json(['message' => 'Metode tidak diizinkan'], 405) : null;
        });

        $exceptions->render(function (TooManyRequestsHttpException $e, Request $request) {
            return $request->is('api/*')
                ? response()->json(['message' => 'Terlalu banyak percobaan, coba lagi sebentar lagi'], 429)
                : null;
        });

        // abort(409, 'pesan') dan sejenisnya: selalu {"message": "..."} saja, tanpa jejak debug.
        $exceptions->render(function (HttpExceptionInterface $e, Request $request) {
            if (! $request->is('api/*')) {
                return null;
            }
            $default = [401 => 'Token diperlukan', 403 => 'Akses ditolak', 409 => 'Permintaan bentrok dengan data saat ini'];

            return response()->json(
                ['message' => $e->getMessage() !== '' ? $e->getMessage() : ($default[$e->getStatusCode()] ?? 'Terjadi kesalahan')],
                $e->getStatusCode(),
                $e->getHeaders(),
            );
        });
    })->create();
