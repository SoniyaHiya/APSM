<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ClassRoutine;
use App\Models\Group;
use App\Models\User;
use App\Models\Student;
use Illuminate\Http\Request;

class ClassRoutineController extends Controller
{
    // View all class routines of a managed group.
    public function index(Request $request, $groupId)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can view class routines.',
            ], 403);
        }

        $group = Group::find($groupId);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.',
            ], 404);
        }

        return response()->json([
            'message' => 'Class routines retrieved successfully.',
            'class_routines' => $group->classRoutines()->get(),
        ], 200);
    }

    // View class routines of a group joined by the student.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!($student instanceof Student)) {
            return response()->json([
                'message' => 'Only students can view class schedules.',
            ], 403);
        }

        $group = $student->groups()
            ->where('groups.id', $groupId)
            ->first();

        if (!$group) {
            return response()->json([
                'message' => 'Group not found or you have not joined this group.',
            ], 404);
        }

        return response()->json([
            'message' => 'Class schedules retrieved successfully.',
            'class_routines' => $group->classRoutines()->get(),
        ], 200);
    }

    // Add a new class routine.
    public function store(Request $request)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can add class routines.',
            ], 403);
        }

        $request->validate([
            'group_id' => 'required|integer|exists:groups,id',
            'course_code' => 'required|string|max:50',
            'course_name' => 'required|string|max:255',
            'day' => 'required|in:Saturday,Sunday,Monday,Tuesday,Wednesday,Thursday,Friday',
            'start_time' => 'required|date_format:H:i',
            'end_time' => 'required|date_format:H:i|after:start_time',
            'room' => 'nullable|string|max:100',
            'instructor' => 'nullable|string|max:255',
        ]);

        $group = Group::find($request->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.',
            ], 403);
        }

        $routine = ClassRoutine::create([
            'group_id' => $group->id,
            'course_code' => strtoupper($request->course_code),
            'course_name' => $request->course_name,
            'day' => $request->day,
            'start_time' => $request->start_time,
            'end_time' => $request->end_time,
            'room' => $request->room,
            'instructor' => $request->instructor,
        ]);

        return response()->json([
            'message' => 'Class routine added successfully.',
            'class_routine' => $routine,
        ], 201);
    }

    // Update an existing class routine.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can update class routines.',
            ], 403);
        }

        $routine = ClassRoutine::find($id);

        if (!$routine) {
            return response()->json([
                'message' => 'Class routine not found.',
            ], 404);
        }

        $group = Group::find($routine->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this class routine.',
            ], 403);
        }

        $request->validate([
            'course_code' => 'required|string|max:50',
            'course_name' => 'required|string|max:255',
            'day' => 'required|in:Saturday,Sunday,Monday,Tuesday,Wednesday,Thursday,Friday',
            'start_time' => 'required|date_format:H:i',
            'end_time' => 'required|date_format:H:i|after:start_time',
            'room' => 'nullable|string|max:100',
            'instructor' => 'nullable|string|max:255',
        ]);

        $routine->update([
            'course_code' => strtoupper($request->course_code),
            'course_name' => $request->course_name,
            'day' => $request->day,
            'start_time' => $request->start_time,
            'end_time' => $request->end_time,
            'room' => $request->room,
            'instructor' => $request->instructor,
        ]);

        return response()->json([
            'message' => 'Class routine updated successfully.',
            'class_routine' => $routine,
        ], 200);
    }

    // Delete a class routine.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can delete class routines.',
            ], 403);
        }

        $routine = ClassRoutine::find($id);

        if (!$routine) {
            return response()->json([
                'message' => 'Class routine not found.',
            ], 404);
        }

        $group = Group::find($routine->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this class routine.',
            ], 403);
        }

        $routine->delete();

        return response()->json([
            'message' => 'Class routine deleted successfully.',
        ], 200);
    }
}