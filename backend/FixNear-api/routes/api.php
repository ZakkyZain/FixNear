<?php

use App\Http\Controllers\Api\AddressController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\JobController;
use App\Http\Controllers\Api\MediaController;
use App\Http\Controllers\Api\MessageController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\PromoController;
use App\Http\Controllers\Api\ReviewController;
use App\Http\Controllers\Api\ServiceController;
use App\Http\Controllers\Api\SyncController;
use App\Http\Controllers\Api\TechnicianServiceController;
use App\Http\Controllers\Api\TechnicianController;
use App\Http\Controllers\Api\TrackingController;
use App\Http\Controllers\Api\VoucherController;
use App\Http\Controllers\Api\WalletController;
use App\Http\Controllers\Api\WorkHoursController;
use Illuminate\Support\Facades\Route;

// Semua rute di sini otomatis berawalan /api.

Route::get('/', fn () => response()->json(['status' => 'ok']));

// ---- Publik ---------------------------------------------------------------------
Route::get('media/{folder}/{file}', [MediaController::class, 'show']);
Route::get('categories', [CategoryController::class, 'index']);
Route::get('promos', [PromoController::class, 'index']);
Route::get('services', [ServiceController::class, 'index']);
Route::get('services/popular', [ServiceController::class, 'popular']);
Route::get('services/offers', [ServiceController::class, 'offers']);
Route::get('services/{slug}', [ServiceController::class, 'show'])->where('slug', '[a-z0-9-]+');

Route::middleware('throttle:30,1')->group(function () {
    Route::post('register/customer', [AuthController::class, 'registerCustomer']);
    Route::post('register/technician', [AuthController::class, 'registerTechnician']);
    Route::post('login', [AuthController::class, 'login']);
    Route::post('login/google', [AuthController::class, 'google']);
});

// ---- Perlu login ----------------------------------------------------------------
Route::middleware('auth:sanctum')->group(function () {
    Route::post('logout', [AuthController::class, 'logout']);

    Route::get('sync', [SyncController::class, 'show']);
    Route::get('me', [ProfileController::class, 'show']);
    Route::put('me', [ProfileController::class, 'update']);
    Route::post('me/photo', [ProfileController::class, 'photo']);
    Route::delete('me/photo', [ProfileController::class, 'deletePhoto']);

    Route::get('technicians/nearby', [TechnicianController::class, 'nearby']);
    Route::get('technicians/{id}', [TechnicianController::class, 'show'])->whereNumber('id');
    Route::get('technicians/{id}/schedule', [TechnicianController::class, 'schedule'])->whereNumber('id');
    Route::get('technicians/{id}/services', [TechnicianServiceController::class, 'forTechnician'])->whereNumber('id');

    // Detail order boleh dibuka customer pemilik dan teknisi yang ditugaskan.
    Route::get('orders/{code}', [OrderController::class, 'show'])->where('code', 'FN-[0-9]+');

    Route::get('notifications', [NotificationController::class, 'index']);
    Route::post('notifications/read', [NotificationController::class, 'readAll']);
    Route::post('notifications/{id}/read', [NotificationController::class, 'read'])->whereNumber('id');

    // Pelacakan posisi teknisi dan pesan: customer pemilik dan teknisi yang ditugaskan.
    Route::get('orders/{code}/tracking', [TrackingController::class, 'show'])->where('code', 'FN-[0-9]+');
    Route::get('chats', [MessageController::class, 'index']);
    Route::get('chats/{userId}/messages', [MessageController::class, 'messages'])->whereNumber('userId');
    Route::delete('chats/{userId}', [MessageController::class, 'destroy'])->whereNumber('userId');
    Route::post('chats/{userId}/messages', [MessageController::class, 'store'])->whereNumber('userId')->middleware('throttle:60,1');

    Route::middleware('role:customer')->group(function () {
        Route::put('me/location', [ProfileController::class, 'location']);
        Route::put('me/payment', [ProfileController::class, 'payment']);

        Route::get('addresses', [AddressController::class, 'index']);
        Route::post('addresses', [AddressController::class, 'store']);
        Route::put('addresses/{id}', [AddressController::class, 'update'])->whereNumber('id');
        Route::delete('addresses/{id}', [AddressController::class, 'destroy'])->whereNumber('id');

        Route::get('vouchers', [VoucherController::class, 'index']);
        Route::post('vouchers/check', [VoucherController::class, 'check']);

        Route::get('favorites', [FavoriteController::class, 'index']);
        Route::post('favorites/{id}', [FavoriteController::class, 'store'])->whereNumber('id');
        Route::delete('favorites/{id}', [FavoriteController::class, 'destroy'])->whereNumber('id');
        Route::post('orders', [OrderController::class, 'store']);
        Route::get('orders', [OrderController::class, 'index']);
        Route::post('orders/{code}/pay', [OrderController::class, 'pay'])->where('code', 'FN-[0-9]+');
        Route::post('orders/{code}/cancel', [OrderController::class, 'cancel'])->where('code', 'FN-[0-9]+');
        Route::post('orders/{code}/reschedule', [OrderController::class, 'reschedule'])->where('code', 'FN-[0-9]+');
        Route::post('orders/{code}/photos', [OrderController::class, 'photos'])->where('code', 'FN-[0-9]+');
        Route::post('orders/{code}/warranty', [OrderController::class, 'claimWarranty'])->where('code', 'FN-[0-9]+');
        Route::post('orders/{code}/review', [ReviewController::class, 'store'])->where('code', 'FN-[0-9]+');
    });

    Route::middleware('role:technician')->group(function () {
        Route::put('me/online', [ProfileController::class, 'online']);

        Route::get('my-services', [TechnicianServiceController::class, 'index']);
        Route::post('my-services', [TechnicianServiceController::class, 'store']);
        Route::put('my-services/{slug}', [TechnicianServiceController::class, 'update']);
        Route::delete('my-services/{slug}', [TechnicianServiceController::class, 'destroy']);

        Route::get('wallet', [WalletController::class, 'show']);
        Route::post('wallet/withdraw', [WalletController::class, 'withdraw']);

        Route::get('work-hours', [WorkHoursController::class, 'show']);
        Route::put('work-hours', [WorkHoursController::class, 'update']);
        Route::post('days-off', [WorkHoursController::class, 'addDayOff']);
        Route::delete('days-off/{date}', [WorkHoursController::class, 'removeDayOff'])->where('date', '[0-9]{4}-[0-9]{2}-[0-9]{2}');

        Route::get('reviews/mine', [ReviewController::class, 'mine']);
        Route::get('jobs', [JobController::class, 'index']);
        Route::get('jobs/earnings', [JobController::class, 'earnings']);
        Route::get('jobs/{code}', [JobController::class, 'show'])->where('code', 'FN-[0-9]+');
        Route::post('jobs/{code}/accept', [JobController::class, 'accept'])->where('code', 'FN-[0-9]+');
        Route::post('jobs/{code}/decline', [JobController::class, 'decline'])->where('code', 'FN-[0-9]+');
        Route::post('jobs/{code}/location', [TrackingController::class, 'update'])->where('code', 'FN-[0-9]+');
        Route::post('jobs/{code}/warranty', [JobController::class, 'warranty'])->where('code', 'FN-[0-9]+');
        Route::post('jobs/{code}/status', [JobController::class, 'status'])->where('code', 'FN-[0-9]+');
    });
});
