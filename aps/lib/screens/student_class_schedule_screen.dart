import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StudentClassScheduleScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const StudentClassScheduleScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<StudentClassScheduleScreen> createState() =>
      _StudentClassScheduleScreenState();
}

class _StudentClassScheduleScreenState
    extends State<StudentClassScheduleScreen> {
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
          'http://10.0.2.2:8000/api/student/groups/'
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

  // Build class schedule card.
  Widget routineCard(Map<String, dynamic> routine) {
    return Card(
      color: const Color(0xFF24243A),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 3,
      shadowColor: Colors.deepPurpleAccent.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),

        leading: const CircleAvatar(
          backgroundColor: Color(0xFF393052),
          child: Icon(Icons.calendar_month, color: Colors.deepPurpleAccent),
        ),

        title: Text(
          '${routine['course_code']} - ${routine['course_name']}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.white,
          ),
        ),

        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            '${routine['day']}\n'
            '${routine['start_time']} - ${routine['end_time']}\n'
            'Room: ${routine['room'] ?? 'Not assigned'}\n'
            'Instructor: ${routine['instructor'] ?? 'Not assigned'}',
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),

      appBar: AppBar(
        title: const Text('Class Schedule'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: fetchRoutines,
            icon: const Icon(Icons.refresh, color: Colors.deepPurpleAccent),
          ),
        ],
      ),

      body: RefreshIndicator(
        color: Colors.deepPurpleAccent,
        backgroundColor: const Color(0xFF24243A),
        onRefresh: fetchRoutines,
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
            : routines.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 180),
                  Center(
                    child: Text(
                      'No class schedules added yet.',
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                  ),
                ],
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount: routines.length,
                itemBuilder: (context, index) {
                  return routineCard(
                    Map<String, dynamic>.from(routines[index]),
                  );
                },
              ),
      ),
    );
  }
}
