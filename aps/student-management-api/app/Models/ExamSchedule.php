<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ExamSchedule extends Model
{
    // Fields that can be inserted or updated.
    protected $fillable = [
        'group_id',
        'exam_name',
        'date',
        'time',
        'room',
        'details',
    ];

    // Each exam schedule belongs to one group.
    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }
}