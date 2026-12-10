
<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

// Import Controllers
use App\Http\Controllers\Api\CourseController;
use App\Http\Controllers\Api\StudentController;
use App\Http\Controllers\Api\StudentAuthController;
use App\Http\Controllers\Api\AdminAuthController;
use App\Http\Controllers\Api\PromoteStudentController;
use App\Http\Controllers\Api\GroupController;
use App\Http\Controllers\Api\GroupJoinController;
use App\Http\Controllers\Api\MyGroupsController;
use App\Http\Controllers\Api\AdminMyGroupsController;
use App\Http\Controllers\Api\AdminGroupController;
use App\Http\Controllers\Api\ClassRoutineController;
use App\Http\Controllers\Api\AssignmentController;
use App\Http\Controllers\Api\NoticeController;
use App\Http\Controllers\Api\ExamScheduleController;
use App\Http\Controllers\Api\EventController;
use App\Http\Controllers\Api\StudentGroupMembersController;
use App\Http\Controllers\Api\StudentProfileController;

// Get Logged-in User Information
Route::get('/user', function (Request $request) {
    return $request->user();
})->middleware('auth:sanctum');

// Admin Registration API
Route::post('/admin/register', [AdminAuthController::class, 'register']);

// Admin Login API
Route::post('/admin/login', [AdminAuthController::class, 'login']);

// Student Registration API
Route::post('/register', [StudentAuthController::class, 'register']);

// Student Login API
Route::post('/login', [StudentAuthController::class, 'login']);

// Student CRUD API
Route::apiResource('students', StudentController::class);

// Protected APIs
Route::middleware('auth:sanctum')->group(function () {

    // Student Profile Update
    Route::put('/student/profile', [StudentProfileController::class, 'update']);

    // Group Members and Group-specific Admin Promotion
    Route::get(
        '/admin/groups/{groupId}/members',
        [PromoteStudentController::class, 'members']
    );

    Route::post(
        '/admin/groups/{groupId}/promote-student',
        [PromoteStudentController::class, 'promote']
    );

    // Student Group Members
    Route::get(
        '/student/groups/{groupId}/members',
        [StudentGroupMembersController::class, 'index']
    );

    // Group management routes
    Route::post('/groups', [GroupController::class, 'store']);
    Route::get('/admin/my-groups', [AdminMyGroupsController::class, 'index']);
    Route::put('/admin/groups/{id}', [AdminGroupController::class, 'update']);
    Route::delete('/admin/groups/{id}', [AdminGroupController::class, 'destroy']);

    // Student group routes
    Route::post('/groups/join', [GroupJoinController::class, 'join']);
    Route::get('/my-groups', [MyGroupsController::class, 'index']);
    Route::delete('/groups/{groupId}/leave', [GroupJoinController::class, 'leave']);

    // Course management routes
    Route::get('/admin/groups/{groupId}/courses', [CourseController::class, 'index']);
    Route::get('/student/groups/{groupId}/courses', [CourseController::class, 'studentIndex']);
    Route::post('/admin/courses', [CourseController::class, 'store']);
    Route::put('/admin/courses/{id}', [CourseController::class, 'update']);
    Route::delete('/admin/courses/{id}', [CourseController::class, 'destroy']);

    // Class routine management routes
    Route::get('/admin/groups/{groupId}/class-routines', [ClassRoutineController::class, 'index']);
    Route::get('/student/groups/{groupId}/class-routines', [ClassRoutineController::class, 'studentIndex']);
    Route::post('/admin/class-routines', [ClassRoutineController::class, 'store']);
    Route::put('/admin/class-routines/{id}', [ClassRoutineController::class, 'update']);
    Route::delete('/admin/class-routines/{id}', [ClassRoutineController::class, 'destroy']);

    // Assignment management routes
    Route::get('/admin/groups/{groupId}/assignments', [AssignmentController::class, 'index']);
    Route::get('/student/groups/{groupId}/assignments', [AssignmentController::class, 'studentIndex']);
    Route::post('/admin/assignments', [AssignmentController::class, 'store']);
    Route::put('/admin/assignments/{id}', [AssignmentController::class, 'update']);
    Route::delete('/admin/assignments/{id}', [AssignmentController::class, 'destroy']);

    // Notice management routes
    Route::get('/admin/groups/{groupId}/notices', [NoticeController::class, 'index']);
    Route::get('/student/groups/{groupId}/notices', [NoticeController::class, 'studentIndex']);
    Route::post('/admin/notices', [NoticeController::class, 'store']);
    Route::put('/admin/notices/{id}', [NoticeController::class, 'update']);
    Route::delete('/admin/notices/{id}', [NoticeController::class, 'destroy']);

    // Exam schedule management routes
    Route::get('/admin/groups/{groupId}/exam-schedules', [ExamScheduleController::class, 'index']);
    Route::get('/student/groups/{groupId}/exam-schedules', [ExamScheduleController::class, 'studentIndex']);
    Route::post('/admin/exam-schedules', [ExamScheduleController::class, 'store']);
    Route::put('/admin/exam-schedules/{id}', [ExamScheduleController::class, 'update']);
    Route::delete('/admin/exam-schedules/{id}', [ExamScheduleController::class, 'destroy']);

    // Event management routes
    Route::get('/admin/groups/{groupId}/events', [EventController::class, 'index']);
    Route::get('/student/groups/{groupId}/events', [EventController::class, 'studentIndex']);
    Route::post('/admin/events', [EventController::class, 'store']);
    Route::put('/admin/events/{id}', [EventController::class, 'update']);
    Route::delete('/admin/events/{id}', [EventController::class, 'destroy']);

});
