import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StudentEventsScreen extends StatefulWidget {
  final Map<String, dynamic> group;
  final String token;

  const StudentEventsScreen({
    super.key,
    required this.group,
    required this.token,
  });

  @override
  State<StudentEventsScreen> createState() => _StudentEventsScreenState();
}

class _StudentEventsScreenState extends State<StudentEventsScreen> {
  List events = [];
  bool isLoading = true;

  final Color backgroundColor = const Color(0xFF171727);
  final Color cardColor = const Color(0xFF24243A);
  final Color accentColor = Colors.deepPurpleAccent;

  @override
  void initState() {
    super.initState();
    fetchEvents();
  }

  // Fetch events from the Laravel API.
  Future<void> fetchEvents() async {
    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse(
          'http://10.0.2.2:8000/api/student/groups/${widget.group['id']}/events',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          events = data['events'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to load events: ${response.statusCode}'),
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // Format event date.
  String formatDate(dynamic date) {
    if (date == null || date.toString().isEmpty) {
      return 'Not specified';
    }

    try {
      final parsedDate = DateTime.parse(date.toString());

      return '${parsedDate.day.toString().padLeft(2, '0')}-'
          '${parsedDate.month.toString().padLeft(2, '0')}-'
          '${parsedDate.year}';
    } catch (e) {
      return date.toString();
    }
  }

  // Display one event information row.
  Widget detailRow(String title, dynamic value, IconData icon) {
    if (value == null || value.toString().trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 3),
                Text(
                  value.toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Build one event card.
  Widget eventCard(Map<String, dynamic> event) {
    return Card(
      color: cardColor,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.event, color: accentColor, size: 25),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    event['title'] ?? 'Untitled Event',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (event['description'] != null &&
                event['description'].toString().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                event['description'].toString(),
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
            detailRow('Date', formatDate(event['date']), Icons.calendar_month),
            detailRow('Time', event['time'], Icons.access_time),
            detailRow('Venue', event['venue'], Icons.location_on),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Events',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: cardColor,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: fetchEvents,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: fetchEvents,
        color: accentColor,
        backgroundColor: cardColor,
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: Colors.deepPurpleAccent,
                ),
              )
            : events.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(
                    child: Text(
                      'No events available.',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: events.length,
                itemBuilder: (context, index) {
                  return eventCard(events[index] as Map<String, dynamic>);
                },
              ),
      ),
    );
  }
}
