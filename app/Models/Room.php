<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Room extends Model
{
    protected $fillable = [
        'hostel_id', 'room_number', 'floor', 'type', 'capacity',
        'current_occupancy', 'price_per_semester', 'status', 'amenities',
    ];

    protected function casts(): array
    {
        return ['amenities' => 'array', 'price_per_semester' => 'decimal:2'];
    }

    public function hostel(): BelongsTo
    {
        return $this->belongsTo(Hostel::class);
    }

    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class);
    }

    public function getSpacesAvailableAttribute(): int
    {
        return max(0, $this->capacity - $this->current_occupancy);
    }
}
