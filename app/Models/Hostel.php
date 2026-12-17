<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Hostel extends Model
{
    protected $fillable = [
        'name', 'type', 'location', 'description', 'warden_name',
        'warden_phone', 'total_capacity', 'amenities', 'status',
    ];

    protected function casts(): array
    {
        return ['amenities' => 'array'];
    }

    public function rooms(): HasMany
    {
        return $this->hasMany(Room::class);
    }

    public function managers(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'hostel_managers');
    }
}
