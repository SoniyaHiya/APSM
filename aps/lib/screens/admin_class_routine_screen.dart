import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminClassRoutineScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminClassRoutineScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminClassRoutineScreen> createState() =>
      _AdminClassRoutineScreenState();
}

class _AdminClassRoutineScreenState extends State<AdminClassRoutineScreen> {
  // Store all class schedules.
  List<dynamic> routines = [];

  bool isLoading = true;

  // Available days.
  final List<String> days = [
    'Saturday',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  // Fetch class schedules from Laravel.
  Future<void> fetchRoutines() async {
    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse(
          'http://10.0.2.2:8000/api/admin/groups/'
          '${widget.group['id']}/class-routines',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          routines = data['class_routines'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });

        showMessage(data['message'] ?? 'Failed to load class schedules.');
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
    fetchRoutines();
  }

  // Show a message.
  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Add or edit a class schedule.
  void showRoutineDialog({Map<String, dynamic>? routine}) {
    final courseCodeController = TextEditingController(
      text: routine?['course_code'] ?? '',
    );

    final courseNameController = TextEditingController(
      text: routine?['course_name'] ?? '',
    );

    final roomController = TextEditingController(text: routine?['room'] ?? '');

    final instructorController = TextEditingController(
      text: routine?['instructor'] ?? '',
    );

    String selectedDay = routine?['day'] ?? 'Saturday';

    TimeOfDay selectedStartTime = routine?['start_time'] != null
        ? TimeOfDay(
            hour: int.parse(routine!['start_time'].split(':')[0]),
            minute: int.parse(routine['start_time'].split(':')[1]),
          )
        : const TimeOfDay(hour: 9, minute: 0);

    TimeOfDay selectedEndTime = routine?['end_time'] != null
        ? TimeOfDay(
            hour: int.parse(routine!['end_time'].split(':')[0]),
            minute: int.parse(routine['end_time'].split(':')[1]),
          )
        : const TimeOfDay(hour: 10, minute: 0);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                routine == null ? 'Add Class Schedule' : 'Edit Class Schedule',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: courseCodeController,
                      decoration: const InputDecoration(
                        labelText: 'Course Code',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: courseNameController,
                      decoration: const InputDecoration(
                        labelText: 'Course Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Select class day.
                    DropdownButtonFormField<String>(
                      value: selectedDay,
                      decoration: const InputDecoration(
                        labelText: 'Day',
                        border: OutlineInputBorder(),
                      ),
                      items: days.map((day) {
                        return DropdownMenuItem(value: day, child: Text(day));
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedDay = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),

                    // Select start time.
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Start Time'),
                      subtitle: Text(selectedStartTime.format(context)),
                      trailing: const Icon(Icons.access_time),
                      onTap: () async {
                        final time = await showTimePicker(
                          context: dialogContext,
                          initialTime: selectedStartTime,
                        );

                        if (time != null) {
                          setDialogState(() {
                            selectedStartTime = time;
                          });
                        }
                      },
                    ),

                    // Select end time.
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('End Time'),
                      subtitle: Text(selectedEndTime.format(context)),
                      trailing: const Icon(Icons.access_time),
                      onTap: () async {
                        final time = await showTimePicker(
                          context: dialogContext,
                          initialTime: selectedEndTime,
                        );

                        if (time != null) {
                          setDialogState(() {
                            selectedEndTime = time;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: roomController,
                      decoration: const InputDecoration(
                        labelText: 'Room (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: instructorController,
                      decoration: const InputDecoration(
                        labelText: 'Instructor (Optional)',
                        border: OutlineInputBorder(),
                      ),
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
                    if (courseCodeController.text.trim().isEmpty ||
                        courseNameController.text.trim().isEmpty) {
                      showMessage('Enter course code and name.');
                      return;
                    }

                    final startMinutes =
                        selectedStartTime.hour * 60 + selectedStartTime.minute;

                    final endMinutes =
                        selectedEndTime.hour * 60 + selectedEndTime.minute;

                    if (endMinutes <= startMinutes) {
                      showMessage('End time must be after start time.');
                      return;
                    }

                    Navigator.pop(dialogContext);

                    await saveRoutine(
                      routine: routine,
                      courseCode: courseCodeController.text.trim(),
                      courseName: courseNameController.text.trim(),
                      day: selectedDay,
                      startTime:
                          '${selectedStartTime.hour.toString().padLeft(2, '0')}:'
                          '${selectedStartTime.minute.toString().padLeft(2, '0')}',
                      endTime:
                          '${selectedEndTime.hour.toString().padLeft(2, '0')}:'
                          '${selectedEndTime.minute.toString().padLeft(2, '0')}',
                      room: roomController.text.trim(),
                      instructor: instructorController.text.trim(),
                    );
                  },
                  child: Text(routine == null ? 'Add' : 'Update'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Add a new schedule or update an existing schedule.
  Future<void> saveRoutine({
    Map<String, dynamic>? routine,
    required String courseCode,
    required String courseName,
    required String day,
    required String startTime,
    required String endTime,
    required String room,
    required String instructor,
  }) async {
    final isEditing = routine != null;

    final url = isEditing
        ? 'http://10.0.2.2:8000/api/admin/class-routines/${routine['id']}'
        : 'http://10.0.2.2:8000/api/admin/class-routines';

    final body = {
      'course_code': courseCode,
      'course_name': courseName,
      'day': day,
      'start_time': startTime,
      'end_time': endTime,
      'room': room,
      'instructor': instructor,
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

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(data['message'] ?? 'Class schedule saved successfully.');
        fetchRoutines();
      } else {
        showMessage(data['message'] ?? 'Failed to save class schedule.');
      }
    } catch (e) {
      if (!mounted) return;
      showMessage('Could not connect to server.');
    }
  }

  // Delete a class schedule.
  Future<void> deleteRoutine(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('http://10.0.2.2:8000/api/admin/class-routines/$id'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage(data['message'] ?? 'Class schedule deleted successfully.');
        fetchRoutines();
      } else {
        showMessage(data['message'] ?? 'Failed to delete class schedule.');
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
          title: const Text('Delete Class Schedule'),
          content: const Text(
            'Are you sure you want to delete this class schedule?',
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
                deleteRoutine(id);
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

  // Build class schedule card.
  Widget routineCard(Map<String, dynamic> routine) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.calendar_month)),
        title: Text('${routine['course_code']} - ${routine['course_name']}'),
        subtitle: Text(
          '${routine['day']}\n'
          '${routine['start_time']} - ${routine['end_time']}\n'
          'Room: ${routine['room'] ?? 'Not assigned'}\n'
          'Instructor: ${routine['instructor'] ?? 'Not assigned'}',
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              showRoutineDialog(routine: routine);
            } else if (value == 'delete') {
              confirmDelete(routine['id']);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            const PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Class Schedule'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: fetchRoutines,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : routines.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(
                    child: Text(
                      'No class schedules added yet.',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: routines.length,
                itemBuilder: (context, index) {
                  return routineCard(
                    Map<String, dynamic>.from(routines[index]),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showRoutineDialog();
        },
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
