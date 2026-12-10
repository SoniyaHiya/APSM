import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminExamScheduleScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminExamScheduleScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminExamScheduleScreen> createState() =>
      _AdminExamScheduleScreenState();
}

class _AdminExamScheduleScreenState extends State<AdminExamScheduleScreen> {
  // API address.
  final String baseUrl = 'http://10.0.2.2:8000/api';

  // Store exam schedules.
  List<dynamic> examSchedules = [];

  // Loading status.
  bool isLoading = true;

  // Form controllers.
  final TextEditingController examNameController = TextEditingController();
  final TextEditingController roomController = TextEditingController();
  final TextEditingController detailsController = TextEditingController();

  // Selected date and time.
  DateTime? selectedDate;
  TimeOfDay? selectedTime;

  @override
  void initState() {
    super.initState();

    // Load exam schedules when screen opens.
    fetchExamSchedules();
  }

  @override
  void dispose() {
    examNameController.dispose();
    roomController.dispose();
    detailsController.dispose();
    super.dispose();
  }

  // Get all exam schedules from the server.
  Future<void> fetchExamSchedules() async {
    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/admin/groups/${widget.group['id']}/exam-schedules'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          examSchedules = data['exam_schedules'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });

        showMessage('Failed to load exam schedules.');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      showMessage('Unable to connect to server.');
    }
  }

  // Show a message.
  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Format date for API.
  String formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // Format time for API.
  String formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  // Show date picker.
  Future<void> pickDate(StateSetter setDialogState) async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      setDialogState(() {
        selectedDate = date;
      });
    }
  }

  // Show time picker.
  Future<void> pickTime(StateSetter setDialogState) async {
    final time = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
    );

    if (time != null) {
      setDialogState(() {
        selectedTime = time;
      });
    }
  }

  // Open add or edit dialog.
  void showExamDialog({Map<String, dynamic>? exam}) {
    final bool isEditing = exam != null;

    examNameController.text = exam?['exam_name'] ?? '';
    roomController.text = exam?['room'] ?? '';
    detailsController.text = exam?['details'] ?? '';

    selectedDate = exam != null ? DateTime.parse(exam['date']) : null;

    selectedTime = exam != null
        ? TimeOfDay(
            hour: int.parse(exam['time'].toString().split(':')[0]),
            minute: int.parse(exam['time'].toString().split(':')[1]),
          )
        : null;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                isEditing ? 'Edit Exam Schedule' : 'Add Exam Schedule',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Exam name.
                    TextField(
                      controller: examNameController,
                      decoration: const InputDecoration(
                        labelText: 'Exam Name',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Exam date.
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Exam Date'),
                      subtitle: Text(
                        selectedDate == null
                            ? 'Select date'
                            : formatDate(selectedDate!),
                      ),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () => pickDate(setDialogState),
                    ),

                    const Divider(),

                    // Exam time.
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Exam Time'),
                      subtitle: Text(
                        selectedTime == null
                            ? 'Select time'
                            : selectedTime!.format(context),
                      ),
                      trailing: const Icon(Icons.access_time),
                      onTap: () => pickTime(setDialogState),
                    ),

                    const Divider(),

                    const SizedBox(height: 12),

                    // Exam room.
                    TextField(
                      controller: roomController,
                      decoration: const InputDecoration(
                        labelText: 'Room',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Additional details.
                    TextField(
                      controller: detailsController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Details (Optional)',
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
                    // Check required fields.
                    if (examNameController.text.trim().isEmpty ||
                        roomController.text.trim().isEmpty ||
                        selectedDate == null ||
                        selectedTime == null) {
                      showMessage('Please fill all required fields.');
                      return;
                    }

                    // Prepare exam information.
                    final body = {
                      'exam_name': examNameController.text.trim(),
                      'date': formatDate(selectedDate!),
                      'time': formatTime(selectedTime!),
                      'room': roomController.text.trim(),
                      'details': detailsController.text.trim(),
                    };

                    try {
                      http.Response response;

                      if (isEditing) {
                        // Update existing exam schedule.
                        response = await http.put(
                          Uri.parse(
                            '$baseUrl/admin/exam-schedules/${exam['id']}',
                          ),
                          headers: {
                            'Accept': 'application/json',
                            'Content-Type': 'application/json',
                            'Authorization': 'Bearer ${widget.token}',
                          },
                          body: jsonEncode(body),
                        );
                      } else {
                        // Create a new exam schedule.
                        body['group_id'] = widget.group['id'].toString();

                        response = await http.post(
                          Uri.parse('$baseUrl/admin/exam-schedules'),
                          headers: {
                            'Accept': 'application/json',
                            'Content-Type': 'application/json',
                            'Authorization': 'Bearer ${widget.token}',
                          },
                          body: jsonEncode(body),
                        );
                      }

                      if (response.statusCode == 200 ||
                          response.statusCode == 201) {
                        Navigator.pop(dialogContext);

                        showMessage(
                          isEditing
                              ? 'Exam schedule updated successfully.'
                              : 'Exam schedule added successfully.',
                        );

                        fetchExamSchedules();
                      } else {
                        showMessage('Operation failed: ${response.body}');
                      }
                    } catch (e) {
                      showMessage('Unable to connect to server.');
                    }
                  },
                  child: Text(isEditing ? 'Update' : 'Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Delete an exam schedule.
  Future<void> deleteExam(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Exam Schedule'),
          content: const Text(
            'Are you sure you want to delete this exam schedule?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/exam-schedules/$id'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        showMessage('Exam schedule deleted successfully.');
        fetchExamSchedules();
      } else {
        showMessage('Failed to delete exam schedule.');
      }
    } catch (e) {
      showMessage('Unable to connect to server.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Exam Schedule')),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : examSchedules.isEmpty
          ? const Center(child: Text('No exam schedules added yet.'))
          : RefreshIndicator(
              onRefresh: fetchExamSchedules,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: examSchedules.length,
                itemBuilder: (context, index) {
                  final exam = examSchedules[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Exam name.
                          Text(
                            exam['exam_name'] ?? '',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Exam date.
                          Row(
                            children: [
                              const Icon(Icons.calendar_month),
                              const SizedBox(width: 8),
                              Text(exam['date'] ?? ''),
                            ],
                          ),

                          const SizedBox(height: 6),

                          // Exam time.
                          Row(
                            children: [
                              const Icon(Icons.access_time),
                              const SizedBox(width: 8),
                              Text(
                                exam['time']?.toString().substring(0, 5) ?? '',
                              ),
                            ],
                          ),

                          const SizedBox(height: 6),

                          // Exam room.
                          Row(
                            children: [
                              const Icon(Icons.room),
                              const SizedBox(width: 8),
                              Text('Room: ${exam['room'] ?? ''}'),
                            ],
                          ),

                          // Exam details.
                          if (exam['details'] != null &&
                              exam['details'].toString().isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text('Details: ${exam['details']}'),
                          ],

                          const SizedBox(height: 8),

                          // Edit and delete buttons.
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: Colors.indigo,
                                ),
                                onPressed: () {
                                  showExamDialog(
                                    exam: Map<String, dynamic>.from(exam),
                                  );
                                },
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  deleteExam(exam['id']);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

      // Add exam schedule button.
      floatingActionButton: FloatingActionButton(
        onPressed: () => showExamDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
