<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Assignment;
use App\Models\Course;
use App\Models\Group;
use App\Models\User;
use App\Models\Student;
use Illuminate\Http\Request;

class AssignmentController extends Controller
{
    // View all assignments of a managed group.
    public function index(Request $request, $groupId)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can view assignments.',
            ], 403);
        }

        $group = Group::find($groupId);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.',
            ], 404);
        }

        return response()->json([
            'message' => 'Assignments retrieved successfully.',
            'assignments' => $group->assignments()
                ->with('course')
                ->get(),
        ], 200);
    }

    // View assignments of a group joined by the student.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!($student instanceof Student)) {
            return response()->json([
                'message' => 'Only students can view assignments.',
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
            'message' => 'Assignments retrieved successfully.',
            'assignments' => $group->assignments()
                ->with('course')
                ->get(),
        ], 200);
    }

    // Add a new assignment.
    public function store(Request $request)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can add assignments.',
            ], 403);
        }

        $request->validate([
            'group_id' => 'required|integer|exists:groups,id',
            'course_id' => 'required|integer|exists:courses,id',
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'deadline' => 'nullable|date',
            'attachment' => 'nullable|string|max:255',
        ]);

        $group = Group::find($request->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.',
            ], 403);
        }

        $course = Course::where('id', $request->course_id)
            ->where('group_id', $group->id)
            ->first();

        if (!$course) {
            return response()->json([
                'message' => 'Course not found in this group.',
            ], 404);
        }

        $assignment = Assignment::create([
            'group_id' => $group->id,
            'course_id' => $course->id,
            'title' => $request->title,
            'description' => $request->description,
            'deadline' => $request->deadline,
            'attachment' => $request->attachment,
        ]);

        return response()->json([
            'message' => 'Assignment added successfully.',
            'assignment' => $assignment->load('course'),
        ], 201);
    }

    // Update an existing assignment.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can update assignments.',
            ], 403);
        }

        $assignment = Assignment::find($id);

        if (!$assignment) {
            return response()->json([
                'message' => 'Assignment not found.',
            ], 404);
        }

        $group = Group::find($assignment->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this assignment.',
            ], 403);
        }

        $request->validate([
            'course_id' => 'required|integer|exists:courses,id',
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'deadline' => 'nullable|date',
            'attachment' => 'nullable|string|max:255',
        ]);

        $course = Course::where('id', $request->course_id)
            ->where('group_id', $assignment->group_id)
            ->first();

        if (!$course) {
            return response()->json([
                'message' => 'Course not found in this group.',
            ], 404);
        }

        $assignment->update([
            'course_id' => $course->id,
            'title' => $request->title,
            'description' => $request->description,
            'deadline' => $request->deadline,
            'attachment' => $request->attachment,
        ]);

        return response()->json([
            'message' => 'Assignment updated successfully.',
            'assignment' => $assignment->load('course'),
        ], 200);
    }

    // Delete an assignment.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!($admin instanceof User) || !$admin->is_admin) {
            return response()->json([
                'message' => 'Only admin can delete assignments.',
            ], 403);
        }

        $assignment = Assignment::find($id);

        if (!$assignment) {
            return response()->json([
                'message' => 'Assignment not found.',
            ], 404);
        }

        $group = Group::find($assignment->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this assignment.',
            ], 403);
        }

        $assignment->delete();

        return response()->json([
            'message' => 'Assignment deleted successfully.',
        ], 200);
    }
}