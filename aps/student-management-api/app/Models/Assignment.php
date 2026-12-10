<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Assignment extends Model
{
    // Fields that can be inserted or updated.
    protected $fillable = [
        'group_id',
        'course_id',
        'title',
        'description',
        'deadline',
        'attachment',
    ];

    // Each assignment belongs to one group.
    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }

    // Each assignment belongs to one course.
    public function course(): BelongsTo
    {
        return $this->belongsTo(Course::class);
    }
}