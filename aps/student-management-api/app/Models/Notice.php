<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Notice extends Model
{
    // Fields that can be inserted or updated.
    protected $fillable = [
        'group_id',
        'title',
        'description',
        'date',
    ];

    // Each notice belongs to one group.
    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }
}