<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Notice;
use App\Models\Group;
use App\Models\User;
use App\Models\Student;
use Illuminate\Http\Request;

class NoticeController extends Controller
{
    // Show all notices of a managed group.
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
            'message' => 'Notices retrieved successfully.',
            'notices' => $group->notices()
                ->orderByDesc('date')
                ->get()
        ], 200);
    }

    // Show notices of a group joined by the student.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!$student instanceof Student) {
            return response()->json([
                'message' => 'Only students can view notices.'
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
            'message' => 'Notices retrieved successfully.',
            'notices' => $group->notices()
                ->orderByDesc('date')
                ->get()
        ], 200);
    }

    // Create a new notice.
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
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'date' => 'required|date',
        ]);

        $group = Group::find($validated['group_id']);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.'
            ], 403);
        }

        $notice = $group->notices()->create([
            'title' => $validated['title'],
            'description' => $validated['description'],
            'date' => $validated['date'],
        ]);

        return response()->json([
            'message' => 'Notice created successfully.',
            'notice' => $notice
        ], 201);
    }

    // Update an existing notice.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $notice = Notice::find($id);

        if (!$notice) {
            return response()->json([
                'message' => 'Notice not found.'
            ], 404);
        }

        $group = Group::find($notice->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this notice.'
            ], 403);
        }

        $validated = $request->validate([
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'date' => 'required|date',
        ]);

        $notice->update($validated);

        return response()->json([
            'message' => 'Notice updated successfully.',
            'notice' => $notice
        ], 200);
    }

    // Delete a notice.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $notice = Notice::find($id);

        if (!$notice) {
            return response()->json([
                'message' => 'Notice not found.'
            ], 404);
        }

        $group = Group::find($notice->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this notice.'
            ], 403);
        }

        $notice->delete();

        return response()->json([
            'message' => 'Notice deleted successfully.'
        ], 200);
    }
}