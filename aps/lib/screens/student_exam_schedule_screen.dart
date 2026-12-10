import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StudentExamScheduleScreen extends StatefulWidget {
  final Map<String, dynamic> group;
  final String token;

  const StudentExamScheduleScreen({
    super.key,
    required this.group,
    required this.token,
  });

  @override
  State<StudentExamScheduleScreen> createState() =>
      _StudentExamScheduleScreenState();
}

class _StudentExamScheduleScreenState extends State<StudentExamScheduleScreen> {
  List<dynamic> examSchedules = [];
  bool isLoading = true;

  // Fetch exam schedules from Laravel API.
  Future<void> fetchExamSchedules() async {
    try {
      final response = await http.get(
        Uri.parse(
          'http://10.0.2.2:8000/api/student/groups/${widget.group['id']}/exam-schedules',
        ),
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

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load exam schedules.')),
        );
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to connect to server.')),
      );
    }
  }

  // Format exam date.
  String formatDate(dynamic date) {
    if (date == null) return 'Not specified';

    try {
      final parsedDate = DateTime.parse(date.toString());

      return '${parsedDate.day.toString().padLeft(2, '0')}-'
          '${parsedDate.month.toString().padLeft(2, '0')}-'
          '${parsedDate.year}';
    } catch (e) {
      return date.toString();
    }
  }

  // Display exam information.
  Widget detailRow(String title, dynamic value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.deepPurpleAccent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '$title: ',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: value?.toString().isNotEmpty == true
                        ? value.toString()
                        : 'Not specified',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    fetchExamSchedules();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171727),

      appBar: AppBar(
        title: const Text('Exam Schedule'),
        backgroundColor: const Color(0xFF24243A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: fetchExamSchedules,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
            )
          : examSchedules.isEmpty
          ? const Center(
              child: Text(
                'No exam schedules available.',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            )
          : RefreshIndicator(
              color: Colors.deepPurpleAccent,
              onRefresh: fetchExamSchedules,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: examSchedules.length,
                itemBuilder: (context, index) {
                  final exam = examSchedules[index];

                  return Card(
                    color: const Color(0xFF24243A),
                    margin: const EdgeInsets.only(bottom: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exam['exam_name']?.toString() ?? 'Exam Name',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 15),

                          detailRow(
                            'Date',
                            formatDate(exam['date']),
                            Icons.calendar_today,
                          ),

                          detailRow('Time', exam['time'], Icons.access_time),

                          detailRow('Room', exam['room'], Icons.room),

                          if (exam['details'] != null &&
                              exam['details'].toString().isNotEmpty)
                            detailRow(
                              'Details',
                              exam['details'],
                              Icons.info_outline,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
