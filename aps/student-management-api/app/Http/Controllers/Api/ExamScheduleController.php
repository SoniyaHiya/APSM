<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ExamSchedule;
use App\Models\Group;
use App\Models\Student;
use App\Models\User;
use Illuminate\Http\Request;

class ExamScheduleController extends Controller
{
    // Show all exam schedules of a managed group.
    public function index(Request $request, $groupId)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $group = Group::find($groupId);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.'
            ], 404);
        }

        return response()->json([
            'message' => 'Exam schedules retrieved successfully.',
            'exam_schedules' => $group->examSchedules()
                ->orderBy('date')
                ->get()
        ], 200);
    }

    // Show exam schedules of a group joined by the student.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!$student instanceof Student) {
            return response()->json([
                'message' => 'Only students can view exam schedules.'
            ], 403);
        }

        $group = $student->groups()
            ->where('groups.id', $groupId)
            ->first();

        if (!$group) {
            return response()->json([
                'message' => 'Group not found or you have not joined this group.'
            ], 404);
        }

        return response()->json([
            'message' => 'Exam schedules retrieved successfully.',
            'exam_schedules' => $group->examSchedules()
                ->orderBy('date')
                ->get()
        ], 200);
    }

    // Create a new exam schedule.
    public function store(Request $request)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $validated = $request->validate([
            'group_id' => 'required|exists:groups,id',
            'exam_name' => 'required|string|max:255',
            'date' => 'required|date',
            'time' => 'required|date_format:H:i',
            'room' => 'required|string|max:255',
            'details' => 'nullable|string',
        ]);

        $group = Group::find($validated['group_id']);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.'
            ], 403);
        }

        $examSchedule = $group->examSchedules()->create([
            'exam_name' => $validated['exam_name'],
            'date' => $validated['date'],
            'time' => $validated['time'],
            'room' => $validated['room'],
            'details' => $validated['details'] ?? null,
        ]);

        return response()->json([
            'message' => 'Exam schedule created successfully.',
            'exam_schedule' => $examSchedule
        ], 201);
    }

    // Update an existing exam schedule.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $examSchedule = ExamSchedule::find($id);

        if (!$examSchedule) {
            return response()->json([
                'message' => 'Exam schedule not found.'
            ], 404);
        }

        $group = Group::find($examSchedule->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this exam schedule.'
            ], 403);
        }

        $validated = $request->validate([
            'exam_name' => 'required|string|max:255',
            'date' => 'required|date',
            'time' => 'required|date_format:H:i',
            'room' => 'required|string|max:255',
            'details' => 'nullable|string',
        ]);

        $examSchedule->update($validated);

        return response()->json([
            'message' => 'Exam schedule updated successfully.',
            'exam_schedule' => $examSchedule
        ], 200);
    }

    // Delete an exam schedule.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $examSchedule = ExamSchedule::find($id);

        if (!$examSchedule) {
            return response()->json([
                'message' => 'Exam schedule not found.'
            ], 404);
        }

        $group = Group::find($examSchedule->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this exam schedule.'
            ], 403);
        }

        $examSchedule->delete();

        return response()->json([
            'message' => 'Exam schedule deleted successfully.'
        ], 200);
    }
}