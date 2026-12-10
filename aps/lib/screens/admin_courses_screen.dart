import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminCoursesScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminCoursesScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminCoursesScreen> createState() => _AdminCoursesScreenState();
}

class _AdminCoursesScreenState extends State<AdminCoursesScreen> {
  // Store all courses.
  List<dynamic> courses = [];

  bool isLoading = true;

  // API URL for selected group's courses.
  String get coursesUrl =>
      'http://10.0.2.2:8000/api/admin/groups/${widget.group['id']}/courses';

  @override
  void initState() {
    super.initState();
    fetchCourses();
  }

  // Fetch courses from Laravel API.
  Future<void> fetchCourses() async {
    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse(coursesUrl),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        setState(() {
          courses = data['courses'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });

        showMessage(data['message'] ?? 'Failed to load courses.');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      showMessage('Could not connect to server.');
    }
  }

  // Show a message.
  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Add or edit a course.
  void showCourseDialog({Map<String, dynamic>? course}) {
    final codeController = TextEditingController(text: course?['code'] ?? '');

    final nameController = TextEditingController(text: course?['name'] ?? '');

    final creditController = TextEditingController(
      text: course?['credit']?.toString() ?? '',
    );

    final instructorController = TextEditingController(
      text: course?['instructor'] ?? '',
    );

    final isEditing = course != null;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit Course' : 'Add Course'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codeController,
                  decoration: const InputDecoration(
                    labelText: 'Course Code',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Course Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: creditController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Credit',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: instructorController,
                  decoration: const InputDecoration(
                    labelText: 'Instructor',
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
                if (codeController.text.trim().isEmpty ||
                    nameController.text.trim().isEmpty ||
                    creditController.text.trim().isEmpty ||
                    instructorController.text.trim().isEmpty) {
                  showMessage('Please fill all fields.');
                  return;
                }

                final credit = double.tryParse(creditController.text.trim());

                if (credit == null || credit < 0 || credit > 99.9) {
                  showMessage('Enter a valid credit value.');
                  return;
                }

                Navigator.pop(dialogContext);

                await saveCourse(
                  course: course,
                  code: codeController.text.trim(),
                  name: nameController.text.trim(),
                  credit: credit,
                  instructor: instructorController.text.trim(),
                );
              },
              child: Text(isEditing ? 'Update' : 'Add'),
            ),
          ],
        );
      },
    );
  }

  // Save a new course or update an existing course.
  Future<void> saveCourse({
    Map<String, dynamic>? course,
    required String code,
    required String name,
    required double credit,
    required String instructor,
  }) async {
    final isEditing = course != null;

    final url = isEditing
        ? 'http://10.0.2.2:8000/api/admin/courses/${course['id']}'
        : 'http://10.0.2.2:8000/api/admin/courses';

    final body = {
      'code': code,
      'name': name,
      'credit': credit,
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

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(data['message'] ?? 'Course saved successfully.');
        fetchCourses();
      } else {
        showMessage(data['message'] ?? 'Failed to save course.');
      }
    } catch (e) {
      showMessage('Could not connect to server.');
    }
  }

  // Delete a course.
  Future<void> deleteCourse(int courseId) async {
    try {
      final response = await http.delete(
        Uri.parse('http://10.0.2.2:8000/api/admin/courses/$courseId'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        showMessage(data['message'] ?? 'Course deleted successfully.');
        fetchCourses();
      } else {
        showMessage(data['message'] ?? 'Failed to delete course.');
      }
    } catch (e) {
      showMessage('Could not connect to server.');
    }
  }

  // Ask for confirmation before deleting.
  void confirmDelete(int courseId) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Course'),
          content: const Text('Are you sure you want to delete this course?'),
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
                deleteCourse(courseId);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Courses'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: fetchCourses,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : courses.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(
                    child: Text(
                      'No courses added yet.',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: courses.length,
                itemBuilder: (context, index) {
                  final course = courses[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.menu_book)),
                      title: Text('${course['code']} - ${course['name']}'),
                      subtitle: Text(
                        'Credit: ${course['credit']}\n'
                        'Instructor: ${course['instructor']}',
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            showCourseDialog(course: course);
                          } else if (value == 'delete') {
                            confirmDelete(course['id']);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showCourseDialog();
        },
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
