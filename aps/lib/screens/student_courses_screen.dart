import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StudentCoursesScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const StudentCoursesScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<StudentCoursesScreen> createState() => _StudentCoursesScreenState();
}

class _StudentCoursesScreenState extends State<StudentCoursesScreen> {
  List<dynamic> courses = [];
  bool isLoading = true;

  String get coursesUrl =>
      'http://10.0.2.2:8000/api/student/groups/${widget.group['id']}/courses';

  @override
  void initState() {
    super.initState();
    fetchCourses();
  }

  // Fetch courses from Laravel.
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

      if (!mounted) return;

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
      if (!mounted) return;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),

      appBar: AppBar(
        title: const Text('Courses'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: fetchCourses,
            icon: const Icon(Icons.refresh, color: Colors.deepPurpleAccent),
          ),
        ],
      ),

      body: RefreshIndicator(
        color: Colors.deepPurpleAccent,
        backgroundColor: const Color(0xFF24243A),
        onRefresh: fetchCourses,
        child: isLoading
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 250),
                  Center(
                    child: CircularProgressIndicator(
                      color: Colors.deepPurpleAccent,
                    ),
                  ),
                ],
              )
            : courses.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 180),
                  Center(
                    child: Text(
                      'No courses added yet.',
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                  ),
                ],
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount: courses.length,
                itemBuilder: (context, index) {
                  final course = courses[index];

                  return Card(
                    color: const Color(0xFF24243A),
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 3,
                    shadowColor: Colors.deepPurpleAccent.withValues(
                      alpha: 0.15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),

                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFF393052),
                        child: Icon(
                          Icons.menu_book,
                          color: Colors.deepPurpleAccent,
                        ),
                      ),

                      title: Text(
                        '${course['code']} - ${course['name']}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),

                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Credit: ${course['credit']}\n'
                          'Instructor: ${course['instructor']}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            height: 1.7,
                          ),
                        ),
                      ),

                      isThreeLine: true,
                    ),
                  );
                },
              ),
      ),
    );
  }
}
