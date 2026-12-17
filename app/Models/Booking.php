<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Booking extends Model
{
    protected $fillable = [
        'application_id', 'user_id', 'room_id', 'academic_year',
        'semester', 'check_in_date', 'check_out_date', 'status',
    ];

    protected function casts(): array
    {
        return ['check_in_date' => 'date', 'check_out_date' => 'date'];
    }

    public function application(): BelongsTo
    {
        return $this->belongsTo(AccommodationApplication::class, 'application_id');
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function room(): BelongsTo
    {
        return $this->belongsTo(Room::class);
    }
}
