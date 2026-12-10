<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Event;
use App\Models\Group;
use App\Models\Student;
use App\Models\User;
use Illuminate\Http\Request;

class EventController extends Controller
{
    // Show all events of a managed group.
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
            'message' => 'Events retrieved successfully.',
            'events' => $group->events()
                ->orderBy('date')
                ->get()
        ], 200);
    }

    // Show events of a group joined by the student.
    public function studentIndex(Request $request, $groupId)
    {
        $student = $request->user();

        if (!$student instanceof Student) {
            return response()->json([
                'message' => 'Only students can view events.'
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
            'message' => 'Events retrieved successfully.',
            'events' => $group->events()
                ->orderBy('date')
                ->get()
        ], 200);
    }

    // Create a new event.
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
            'time' => 'required|date_format:H:i',
            'venue' => 'required|string|max:255',
        ]);

        $group = Group::find($validated['group_id']);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'Group not found or you cannot manage this group.'
            ], 403);
        }

        $event = $group->events()->create([
            'title' => $validated['title'],
            'description' => $validated['description'],
            'date' => $validated['date'],
            'time' => $validated['time'],
            'venue' => $validated['venue'],
        ]);

        return response()->json([
            'message' => 'Event created successfully.',
            'event' => $event
        ], 201);
    }

    // Update an existing event.
    public function update(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $event = Event::find($id);

        if (!$event) {
            return response()->json([
                'message' => 'Event not found.'
            ], 404);
        }

        $group = Group::find($event->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this event.'
            ], 403);
        }

        $validated = $request->validate([
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'date' => 'required|date',
            'time' => 'required|date_format:H:i',
            'venue' => 'required|string|max:255',
        ]);

        $event->update($validated);

        return response()->json([
            'message' => 'Event updated successfully.',
            'event' => $event
        ], 200);
    }

    // Delete an event.
    public function destroy(Request $request, $id)
    {
        $admin = $request->user();

        if (!$admin instanceof User || !$admin->is_admin) {
            return response()->json([
                'message' => 'Unauthorized access.'
            ], 403);
        }

        $event = Event::find($id);

        if (!$event) {
            return response()->json([
                'message' => 'Event not found.'
            ], 404);
        }

        $group = Group::find($event->group_id);

        if (!$group || !$group->isManagedBy($admin)) {
            return response()->json([
                'message' => 'You cannot manage this event.'
            ], 403);
        }

        $event->delete();

        return response()->json([
            'message' => 'Event deleted successfully.'
        ], 200);
    }
}