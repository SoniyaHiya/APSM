import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminEventsScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminEventsScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends State<AdminEventsScreen> {
  // API address.
  final String baseUrl = 'http://10.0.2.2:8000/api';

  // Store all events.
  List<dynamic> events = [];

  bool isLoading = true;

  // Form controllers.
  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController venueController = TextEditingController();

  // Selected date and time.
  DateTime? selectedDate;
  TimeOfDay? selectedTime;

  @override
  void initState() {
    super.initState();

    // Load events when screen opens.
    fetchEvents();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    venueController.dispose();
    super.dispose();
  }

  // Get all events from the server.
  Future<void> fetchEvents() async {
    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/admin/groups/${widget.group['id']}/events'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (!mounted) return;

        setState(() {
          events = data['events'] ?? [];
          isLoading = false;
        });
      } else {
        if (!mounted) return;

        setState(() {
          isLoading = false;
        });

        showMessage('Failed to load events.');
      }
    } catch (e) {
      if (!mounted) return;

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
  void showEventDialog({Map<String, dynamic>? event}) {
    final bool isEditing = event != null;

    titleController.text = event?['title'] ?? '';
    descriptionController.text = event?['description'] ?? '';
    venueController.text = event?['venue'] ?? '';

    selectedDate = event != null ? DateTime.parse(event['date']) : null;

    selectedTime = event != null
        ? TimeOfDay(
            hour: int.parse(event['time'].toString().split(':')[0]),
            minute: int.parse(event['time'].toString().split(':')[1]),
          )
        : null;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Event' : 'Add Event'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Event title.
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Event Title',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Event description.
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Event date.
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Event Date'),
                      subtitle: Text(
                        selectedDate == null
                            ? 'Select date'
                            : formatDate(selectedDate!),
                      ),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () => pickDate(setDialogState),
                    ),

                    const Divider(),

                    // Event time.
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Event Time'),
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

                    // Event venue.
                    TextField(
                      controller: venueController,
                      decoration: const InputDecoration(
                        labelText: 'Venue',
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
                    if (titleController.text.trim().isEmpty ||
                        descriptionController.text.trim().isEmpty ||
                        venueController.text.trim().isEmpty ||
                        selectedDate == null ||
                        selectedTime == null) {
                      showMessage('Please fill all required fields.');
                      return;
                    }

                    // Prepare event information.
                    final body = {
                      'title': titleController.text.trim(),
                      'description': descriptionController.text.trim(),
                      'date': formatDate(selectedDate!),
                      'time': formatTime(selectedTime!),
                      'venue': venueController.text.trim(),
                    };

                    try {
                      http.Response response;

                      if (isEditing) {
                        // Update existing event.
                        response = await http.put(
                          Uri.parse('$baseUrl/admin/events/${event['id']}'),
                          headers: {
                            'Accept': 'application/json',
                            'Content-Type': 'application/json',
                            'Authorization': 'Bearer ${widget.token}',
                          },
                          body: jsonEncode(body),
                        );
                      } else {
                        // Create a new event.
                        body['group_id'] = widget.group['id'].toString();

                        response = await http.post(
                          Uri.parse('$baseUrl/admin/events'),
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
                        if (!mounted) return;

                        Navigator.pop(dialogContext);

                        showMessage(
                          isEditing
                              ? 'Event updated successfully.'
                              : 'Event added successfully.',
                        );

                        fetchEvents();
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

  // Delete an event.
  Future<void> deleteEvent(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Event'),
          content: const Text('Are you sure you want to delete this event?'),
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
        Uri.parse('$baseUrl/admin/events/$id'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        showMessage('Event deleted successfully.');
        fetchEvents();
      } else {
        showMessage('Failed to delete event.');
      }
    } catch (e) {
      showMessage('Unable to connect to server.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Events')),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : events.isEmpty
          ? const Center(child: Text('No events added yet.'))
          : RefreshIndicator(
              onRefresh: fetchEvents,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: events.length,
                itemBuilder: (context, index) {
                  final event = events[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Event title.
                          Text(
                            event['title'] ?? '',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Event description.
                          Text(event['description'] ?? ''),

                          const SizedBox(height: 10),

                          // Event date.
                          Row(
                            children: [
                              const Icon(Icons.calendar_month),
                              const SizedBox(width: 8),
                              Text(event['date'] ?? ''),
                            ],
                          ),

                          const SizedBox(height: 6),

                          // Event time.
                          Row(
                            children: [
                              const Icon(Icons.access_time),
                              const SizedBox(width: 8),
                              Text(
                                event['time']?.toString().substring(0, 5) ?? '',
                              ),
                            ],
                          ),

                          const SizedBox(height: 6),

                          // Event venue.
                          Row(
                            children: [
                              const Icon(Icons.location_on),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('Venue: ${event['venue'] ?? ''}'),
                              ),
                            ],
                          ),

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
                                  showEventDialog(
                                    event: Map<String, dynamic>.from(event),
                                  );
                                },
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  deleteEvent(event['id']);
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

      // Add event button.
      floatingActionButton: FloatingActionButton(
        onPressed: () => showEventDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
