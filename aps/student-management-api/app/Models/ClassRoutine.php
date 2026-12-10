<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ClassRoutine extends Model
{
    // Fields that can be inserted or updated.
    protected $fillable = [
        'group_id',
        'course_code',
        'course_name',
        'day',
        'start_time',
        'end_time',
        'room',
        'instructor',
    ];

    // Each class routine belongs to one group.
    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }
}