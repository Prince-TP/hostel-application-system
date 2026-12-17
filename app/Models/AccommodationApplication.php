<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

class AccommodationApplication extends Model
{
    protected $table = 'applications';

    protected $fillable = [
        'user_id', 'hostel_id', 'room_id', 'academic_year', 'semester',
        'reason', 'special_needs', 'emergency_contact', 'emergency_phone',
        'status', 'reviewed_by', 'reviewed_at', 'admin_comments',
    ];

    protected function casts(): array
    {
        return ['reviewed_at' => 'datetime'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function hostel(): BelongsTo
    {
        return $this->belongsTo(Hostel::class);
    }

    public function room(): BelongsTo
    {
        return $this->belongsTo(Room::class);
    }

    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }

    public function booking(): HasOne
    {
        return $this->hasOne(Booking::class, 'application_id');
    }
}
