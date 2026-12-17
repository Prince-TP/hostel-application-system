<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class HostelNotification extends Model
{
    protected $table = 'notifications';

    public $timestamps = false;

    protected $fillable = ['user_id', 'admin_id', 'title', 'message', 'type', 'is_read', 'is_broadcast', 'action_url', 'created_at', 'read_at'];

    protected function casts(): array
    {
        return ['is_read' => 'boolean', 'created_at' => 'datetime', 'read_at' => 'datetime'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
