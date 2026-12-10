import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/notification_service.dart';

class AdminAssignmentsScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminAssignmentsScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminAssignmentsScreen> createState() => _AdminAssignmentsScreenState();
}

class _AdminAssignmentsScreenState extends State<AdminAssignmentsScreen> {
  // Store all assignments.
  List<dynamic> assignments = [];

  // Store all courses.
  List<dynamic> courses = [];

  bool isLoading = true;

  // Fetch assignments and courses.
  Future<void> fetchData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final headers = {
        'Accept': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      };

      final assignmentResponse = await http.get(
        Uri.parse(
          'http://10.0.2.2:8000/api/admin/groups/'
          '${widget.group['id']}/assignments',
        ),
        headers: headers,
      );

      final courseResponse = await http.get(
        Uri.parse(
          'http://10.0.2.2:8000/api/admin/groups/'
          '${widget.group['id']}/courses',
        ),
        headers: headers,
      );

      final assignmentData = jsonDecode(assignmentResponse.body);
      final courseData = jsonDecode(courseResponse.body);

      if (assignmentResponse.statusCode == 200 &&
          courseResponse.statusCode == 200) {
        final loadedAssignments = List<dynamic>.from(
          assignmentData['assignments'] ?? [],
        );

        // Show the latest assignment first.
        loadedAssignments.sort((a, b) {
          return (b['id'] as num).compareTo(a['id'] as num);
        });

        // Schedule or cancel notifications for assignments.
        for (final item in loadedAssignments) {
          final assignment = Map<String, dynamic>.from(item);

          final assignmentId = (assignment['id'] as num).toInt();

          final deadlineValue = assignment['deadline'];

          try {
            if (deadlineValue == null) {
              // Cancel reminders if deadline is removed.
              await NotificationService.cancelAssignmentReminders(assignmentId);
            } else {
              final parsedDeadline = DateTime.tryParse(
                deadlineValue.toString(),
              );

              if (parsedDeadline == null) {
                await NotificationService.cancelAssignmentReminders(
                  assignmentId,
                );
              } else {
                // Schedule 12, 6 and 2 hour reminders.
                await NotificationService.scheduleAssignmentReminders(
                  assignmentId: assignmentId,
                  assignmentTitle: assignment['title'] ?? 'Assignment',
                  deadline: parsedDeadline.toLocal(),
                );
              }
            }
          } catch (e) {
            // Keep the assignment list usable if notification fails.
            debugPrint('Notification scheduling error: $e');
          }
        }

        // Check pending notifications.
        try {
          final pendingNotifications = await NotificationService.notifications
              .pendingNotificationRequests();

          debugPrint('Pending notifications: ${pendingNotifications.length}');

          for (final notification in pendingNotifications) {
            debugPrint(
              'Notification ID: ${notification.id}, '
              'Title: ${notification.title}',
            );
          }
        } catch (e) {
          debugPrint('Could not check pending notifications: $e');
        }

        if (!mounted) return;

        setState(() {
          assignments = loadedAssignments;
          courses = courseData['courses'] ?? [];
          isLoading = false;
        });
      } else {
        if (!mounted) return;

        setState(() {
          isLoading = false;
        });

        showMessage(
          assignmentData['message'] ??
              courseData['message'] ??
              'Failed to load data.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage('Could not connect to server.');
    }
  }

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  // Show a message.
  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Format selected deadline.
  String formatDeadline(DateTime deadline) {
    final year = deadline.year.toString();
    final month = deadline.month.toString().padLeft(2, '0');
    final day = deadline.day.toString().padLeft(2, '0');
    final hour = deadline.hour.toString().padLeft(2, '0');
    final minute = deadline.minute.toString().padLeft(2, '0');

    return '$day-$month-$year  $hour:$minute';
  }

  // Add or edit assignment.
  void showAssignmentDialog({Map<String, dynamic>? assignment}) {
    if (courses.isEmpty) {
      showMessage('Please add a course first.');
      return;
    }

    final titleController = TextEditingController(
      text: assignment?['title'] ?? '',
    );

    final descriptionController = TextEditingController(
      text: assignment?['description'] ?? '',
    );

    final attachmentController = TextEditingController(
      text: assignment?['attachment'] ?? '',
    );

    int selectedCourseId = assignment != null
        ? (assignment['course_id'] as num).toInt()
        : (courses.first['id'] as num).toInt();

    // Load existing deadline while editing.
    DateTime? selectedDeadline;

    if (assignment?['deadline'] != null) {
      selectedDeadline = DateTime.tryParse(assignment!['deadline'].toString())
          ?.toLocal();
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                assignment == null ? 'Add Assignment' : 'Edit Assignment',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Assignment title.
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Assignment Title',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Select course.
                    DropdownButtonFormField<int>(
                      value: selectedCourseId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Course',
                        border: OutlineInputBorder(),
                      ),
                      items: courses.map((course) {
                        return DropdownMenuItem<int>(
                          value: (course['id'] as num).toInt(),
                          child: Text(
                            '${course['code']} - ${course['name']}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedCourseId = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 12),

                    // Assignment description.
                    TextField(
                      controller: descriptionController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Optional attachment URL.
                    TextField(
                      controller: attachmentController,
                      decoration: const InputDecoration(
                        labelText: 'Attachment URL (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Select assignment deadline.
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Assignment Deadline (Optional)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Date picker.
                    OutlinedButton.icon(
                      onPressed: () async {
                        final now = DateTime.now();

                        final pickedDate = await showDatePicker(
                          context: context,
                          initialDate: selectedDeadline ?? now,
                          firstDate: DateTime(now.year, now.month, now.day),
                          lastDate: DateTime(now.year + 10),
                        );

                        if (pickedDate != null) {
                          setDialogState(() {
                            final oldTime = selectedDeadline ?? now;

                            selectedDeadline = DateTime(
                              pickedDate.year,
                              pickedDate.month,
                              pickedDate.day,
                              oldTime.hour,
                              oldTime.minute,
                            );
                          });
                        }
                      },
                      icon: const Icon(Icons.calendar_month),
                      label: Text(
                        selectedDeadline == null
                            ? 'Select Deadline Date'
                            : '${selectedDeadline!.day.toString().padLeft(2, '0')}-'
                                  '${selectedDeadline!.month.toString().padLeft(2, '0')}-'
                                  '${selectedDeadline!.year}',
                      ),
                    ),

                    // Time picker.
                    OutlinedButton.icon(
                      onPressed: () async {
                        final now = TimeOfDay.now();

                        final pickedTime = await showTimePicker(
                          context: context,
                          initialTime: selectedDeadline != null
                              ? TimeOfDay.fromDateTime(selectedDeadline!)
                              : now,
                        );

                        if (pickedTime != null) {
                          setDialogState(() {
                            final oldDate = selectedDeadline ?? DateTime.now();

                            selectedDeadline = DateTime(
                              oldDate.year,
                              oldDate.month,
                              oldDate.day,
                              pickedTime.hour,
                              pickedTime.minute,
                            );
                          });
                        }
                      },
                      icon: const Icon(Icons.access_time),
                      label: Text(
                        selectedDeadline == null
                            ? 'Select Deadline Time'
                            : 'Time: ${selectedDeadline!.hour.toString().padLeft(2, '0')}:'
                                  '${selectedDeadline!.minute.toString().padLeft(2, '0')}',
                      ),
                    ),

                    // Remove selected deadline.
                    if (selectedDeadline != null)
                      TextButton.icon(
                        onPressed: () {
                          setDialogState(() {
                            selectedDeadline = null;
                          });
                        },
                        icon: const Icon(Icons.clear),
                        label: const Text('Remove Deadline'),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: () async {
                    if (titleController.text.trim().isEmpty ||
                        descriptionController.text.trim().isEmpty) {
                      showMessage('Enter title and description.');
                      return;
                    }

                    if (selectedDeadline != null &&
                        !selectedDeadline!.isAfter(DateTime.now())) {
                      showMessage('Deadline must be in the future.');
                      return;
                    }

                    final deadline = selectedDeadline;

                    Navigator.pop(dialogContext);

                    await saveAssignment(
                      assignment: assignment,
                      courseId: selectedCourseId,
                      title: titleController.text.trim(),
                      description: descriptionController.text.trim(),
                      attachment: attachmentController.text.trim(),
                      deadline: deadline,
                    );
                  },
                  child: Text(assignment == null ? 'Add' : 'Update'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Add or update assignment.
  Future<void> saveAssignment({
    Map<String, dynamic>? assignment,
    required int courseId,
    required String title,
    required String description,
    required String attachment,
    DateTime? deadline,
  }) async {
    final isEditing = assignment != null;

    final url = isEditing
        ? 'http://10.0.2.2:8000/api/admin/assignments/${assignment['id']}'
        : 'http://10.0.2.2:8000/api/admin/assignments';

    final body = {
      'course_id': courseId,
      'title': title,
      'description': description,
      'deadline': deadline?.toIso8601String(),
      'attachment': attachment.isEmpty ? null : attachment,
      if (!isEditing) 'group_id': widget.group['id'],
    };

    try {
      final response = isEditing
          ? await http.put(
              Uri.parse(url),
              headers: {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
                'Authorization': 'Bearer ${widget.token}',
              },
              body: jsonEncode(body),
            )
          : await http.post(
              Uri.parse(url),
              headers: {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
                'Authorization': 'Bearer ${widget.token}',
              },
              body: jsonEncode(body),
            );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;

        showMessage(data['message'] ?? 'Assignment saved successfully.');

        await fetchData();
      } else {
        if (!mounted) return;

        showMessage(data['message'] ?? 'Failed to save assignment.');
      }
    } catch (e) {
      if (!mounted) return;

      showMessage('Could not connect to server.');
    }
  }

  // Delete assignment.
  Future<void> deleteAssignment(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('http://10.0.2.2:8000/api/admin/assignments/$id'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Cancel all reminders for the deleted assignment.
        try {
          await NotificationService.cancelAssignmentReminders(id);
        } catch (e) {
          debugPrint('Notification cancellation error: $e');
        }

        if (!mounted) return;

        showMessage(data['message'] ?? 'Assignment deleted successfully.');

        await fetchData();
      } else {
        if (!mounted) return;

        showMessage(data['message'] ?? 'Failed to delete assignment.');
      }
    } catch (e) {
      if (!mounted) return;

      showMessage('Could not connect to server.');
    }
  }

  // Confirm before deleting.
  void confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Assignment'),
          content: const Text(
            'Are you sure you want to delete this assignment?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                deleteAssignment(id);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  // Build assignment card.
  Widget assignmentCard(Map<String, dynamic> assignment) {
    final course = assignment['course'];

    final deadline = assignment['deadline'] != null
        ? DateTime.tryParse(assignment['deadline'].toString())?.toLocal()
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(child: Icon(Icons.assignment_rounded)),

            const SizedBox(width: 10),

            // Assignment information.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    assignment['title'] ?? 'Assignment',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text('Course: ${course?['code'] ?? 'Unknown'}'),

                  const SizedBox(height: 4),

                  Text(
                    assignment['description'] ?? '',
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),

                  if (deadline != null) ...[
                    const SizedBox(height: 8),

                    Text(
                      'Deadline: ${formatDeadline(deadline)}',
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Edit and Delete menu.
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              onSelected: (value) {
                if (value == 'edit') {
                  showAssignmentDialog(assignment: assignment);
                } else if (value == 'delete') {
                  confirmDelete((assignment['id'] as num).toInt());
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assignments'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: fetchData,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : assignments.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(
                    child: Text(
                      'No assignments added yet.',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: assignments.length,
                itemBuilder: (context, index) {
                  return assignmentCard(
                    Map<String, dynamic>.from(assignments[index]),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showAssignmentDialog();
        },
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
