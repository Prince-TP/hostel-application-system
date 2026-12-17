<?php

use Illuminate\Support\Facades\Route;

Route::view('/', 'app')->name('home');
Route::view('/swagger', 'swagger')->name('api.docs');

Route::get('/docs/openapi.yaml', function () {
    return response()->file(base_path('docs/openapi.yaml'), [
        'Content-Type' => 'application/yaml; charset=utf-8',
    ]);
})->name('api.openapi');

Route::get('/docs/smart-hostel.postman_collection.json', function () {
    return response()->file(base_path('docs/smart-hostel.postman_collection.json'), [
        'Content-Type' => 'application/json; charset=utf-8',
    ]);
})->name('api.postman');
