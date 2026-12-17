<?php

use App\Http\Controllers\Api\V1\HostelApiController;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

Route::get('/health', function () {
    try {
        DB::select('SELECT 1');
    } catch (QueryException|\PDOException $exception) {
        report($exception);

        return response()->json([
            'ok' => false,
            'database' => 'disconnected',
        ], 503);
    }

    return response()->json([
        'ok' => true,
        'database' => 'connected',
    ]);
})->name('api.health');

Route::prefix('v1')->group(function (): void {
    Route::get('/', function (): \Illuminate\Http\JsonResponse {
        return response()->json([
            'success' => true,
            'message' => 'Smart Hostel API is operational.',
            'data' => [
                'version' => 'v1',
                'public_endpoints' => [
                    '/api/health',
                    '/api/v1/hostels',
                    '/api/v1/rooms',
                    '/api/v1/auth/register',
                    '/api/v1/auth/login',
                ],
                'documentation' => [
                    'swagger_ui' => url('/swagger'),
                    'openapi' => url('/docs/openapi.yaml'),
                    'postman_collection' => url('/docs/smart-hostel.postman_collection.json'),
                ],
            ],
        ]);
    });

    Route::post('/auth/register', [HostelApiController::class, 'register'])->middleware('throttle:10,1');
    Route::post('/auth/login', [HostelApiController::class, 'login'])->middleware('throttle:10,1');
    Route::get('/hostels', [HostelApiController::class, 'hostels']);
    Route::get('/rooms', [HostelApiController::class, 'rooms']);

    Route::middleware('auth:sanctum')->group(function (): void {
        Route::post('/auth/logout', [HostelApiController::class, 'logout']);
        Route::get('/auth/me', [HostelApiController::class, 'me']);
        Route::get('/profile', [HostelApiController::class, 'me']);
        Route::patch('/profile', [HostelApiController::class, 'updateProfile']);
        Route::get('/dashboard', [HostelApiController::class, 'dashboard']);

        Route::apiResource('hostels', HostelApiController::class)->except(['index', 'show']);
        Route::get('/hostels/{hostel}', [HostelApiController::class, 'showHostel']);
        Route::post('/rooms', [HostelApiController::class, 'storeRoom']);
        Route::patch('/rooms/{room}', [HostelApiController::class, 'updateRoom']);
        Route::put('/rooms/{room}', [HostelApiController::class, 'updateRoom']);
        Route::delete('/rooms/{room}', [HostelApiController::class, 'deleteRoom']);
        Route::get('/rooms/{room}', [HostelApiController::class, 'showRoom']);
        Route::post('/managers', [HostelApiController::class, 'createManager']);
        Route::patch('/managers/{user}', [HostelApiController::class, 'assignManager']);

        Route::get('/applications', [HostelApiController::class, 'applications']);
        Route::post('/applications', [HostelApiController::class, 'createApplication']);
        Route::get('/applications/{application}', [HostelApiController::class, 'showApplication']);
        Route::patch('/applications/{application}', [HostelApiController::class, 'updateApplication']);
        Route::delete('/applications/{application}', [HostelApiController::class, 'deleteApplication']);
        Route::patch('/applications/{application}/decision', [HostelApiController::class, 'decideApplication']);

        Route::get('/bookings', [HostelApiController::class, 'bookings']);
        Route::post('/bookings', [HostelApiController::class, 'createBooking']);
        Route::get('/bookings/{booking}', [HostelApiController::class, 'showBooking']);
        Route::patch('/bookings/{booking}', [HostelApiController::class, 'updateBooking']);
        Route::delete('/bookings/{booking}', [HostelApiController::class, 'deleteBooking']);

        Route::get('/payments', [HostelApiController::class, 'payments']);
        Route::post('/payments', [HostelApiController::class, 'createPayment']);
        Route::get('/payments/{payment}', [HostelApiController::class, 'showPayment']);
        Route::patch('/payments/{payment}', [HostelApiController::class, 'updatePayment']);
        Route::delete('/payments/{payment}', [HostelApiController::class, 'deletePayment']);

        Route::get('/students', [HostelApiController::class, 'students']);
        Route::patch('/students/{user}', [HostelApiController::class, 'updateStudent']);
        Route::delete('/students/{user}', [HostelApiController::class, 'deleteStudent']);
        Route::get('/notifications', [HostelApiController::class, 'notifications']);
        Route::post('/notifications', [HostelApiController::class, 'createNotification']);
        Route::patch('/notifications/{notification}/read', [HostelApiController::class, 'readNotification']);
        Route::get('/complaints', [HostelApiController::class, 'complaints']);
        Route::post('/complaints', [HostelApiController::class, 'createComplaint']);
        Route::patch('/complaints/{complaint}', [HostelApiController::class, 'updateComplaint']);
        Route::get('/vacate-requests', [HostelApiController::class, 'vacateRequests']);
        Route::post('/vacate-requests', [HostelApiController::class, 'createVacateRequest']);
        Route::patch('/vacate-requests/{vacateRequest}', [HostelApiController::class, 'updateVacateRequest']);
    });
});
