<?php

namespace App\Providers;

use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Respons API langsung berupa objek JSON (tanpa pembungkus {"data": ...}) agar cocok dengan aplikasi Flutter.
        JsonResource::withoutWrapping();
    }
}
