import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminNoticesScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> group;

  const AdminNoticesScreen({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<AdminNoticesScreen> createState() => _AdminNoticesScreenState();
}

class _AdminNoticesScreenState extends State<AdminNoticesScreen> {
  // Store all notices.
  List<dynamic> notices = [];

  // Loading status.
  bool isLoading = true;

  // API base URL.
  final String baseUrl = 'http://10.0.2.2:8000/api';

  @override
  void initState() {
    super.initState();
    fetchNotices();
  }

  // Common API headers.
  Map<String, String> get headers => {
    'Accept': 'application/json',
    'Authorization': 'Bearer ${widget.token}',
    'Content-Type': 'application/json',
  };

  // Fetch notices from the backend.
  Future<void> fetchNotices() async {
    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/admin/groups/${widget.group['id']}/notices'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          notices = data['notices'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });

        showMessage('Failed to load notices.');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      showMessage('Could not connect to server.');
    }
  }

  // Display a message.
  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Format date as YYYY-MM-DD.
  String formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // Show Add/Edit Notice dialog.
  void showNoticeDialog({Map<String, dynamic>? notice}) {
    final bool isEditing = notice != null;

    final titleController = TextEditingController(
      text: notice?['title']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: notice?['description']?.toString() ?? '',
    );

    DateTime selectedDate = notice != null
        ? DateTime.tryParse(notice['date'].toString()) ?? DateTime.now()
        : DateTime.now();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Notice' : 'Add Notice'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Notice title.
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Notice Title',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Notice description.
                    TextField(
                      controller: descriptionController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Publication date.
                    Row(
                      children: [
                        const Icon(Icons.calendar_today),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Date: ${formatDate(selectedDate)}'),
                        ),
                        TextButton(
                          onPressed: () async {
                            final pickedDate = await showDatePicker(
                              context: dialogContext,
                              initialDate: selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );

                            if (pickedDate != null) {
                              setDialogState(() {
                                selectedDate = pickedDate;
                              });
                            }
                          },
                          child: const Text('Select'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                // Close dialog.
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),

                // Save notice.
                ElevatedButton(
                  onPressed: () async {
                    final title = titleController.text.trim();
                    final description = descriptionController.text.trim();

                    if (title.isEmpty || description.isEmpty) {
                      showMessage('Please fill in all fields.');
                      return;
                    }

                    Navigator.pop(dialogContext);

                    await saveNotice(
                      title: title,
                      description: description,
                      date: formatDate(selectedDate),
                      noticeId: notice?['id'],
                    );
                  },
                  child: Text(isEditing ? 'Update' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Add or update a notice.
  Future<void> saveNotice({
    required String title,
    required String description,
    required String date,
    dynamic noticeId,
  }) async {
    try {
      final bool isEditing = noticeId != null;

      final url = isEditing
          ? '$baseUrl/admin/notices/$noticeId'
          : '$baseUrl/admin/notices';

      final body = {
        'title': title,
        'description': description,
        'date': date,
        if (!isEditing) 'group_id': widget.group['id'],
      };

      final response = isEditing
          ? await http.put(
              Uri.parse(url),
              headers: headers,
              body: jsonEncode(body),
            )
          : await http.post(
              Uri.parse(url),
              headers: headers,
              body: jsonEncode(body),
            );

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(
          isEditing
              ? 'Notice updated successfully.'
              : 'Notice added successfully.',
        );

        fetchNotices();
      } else {
        showMessage('Failed to save notice.');
      }
    } catch (e) {
      showMessage('Could not connect to server.');
    }
  }

  // Delete a notice.
  Future<void> deleteNotice(dynamic noticeId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Notice'),
          content: const Text('Are you sure you want to delete this notice?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/notices/$noticeId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        showMessage('Notice deleted successfully.');
        fetchNotices();
      } else {
        showMessage('Failed to delete notice.');
      }
    } catch (e) {
      showMessage('Could not connect to server.');
    }
  }

  // Build one notice card.
  Widget noticeCard(Map<String, dynamic> notice) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Colors.indigo,
          child: Icon(Icons.campaign, color: Colors.white),
        ),
        title: Text(
          notice['title']?.toString() ?? '',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(notice['description']?.toString() ?? ''),
              const SizedBox(height: 6),
              Text(
                'Date: ${notice['date'] ?? ''}',
                style: const TextStyle(color: Colors.indigo),
              ),
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              showNoticeDialog(notice: notice);
            } else if (value == 'delete') {
              deleteNotice(notice['id']);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, color: Colors.indigo),
                  SizedBox(width: 8),
                  Text('Edit'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Delete'),
                ],
              ),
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
        title: const Text('Notices'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),

      // Display notices.
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: fetchNotices,
              child: notices.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 180),
                        Center(child: Text('No notices added yet.')),
                      ],
                    )
                  : ListView.builder(
                      itemCount: notices.length,
                      itemBuilder: (context, index) {
                        return noticeCard(
                          notices[index] as Map<String, dynamic>,
                        );
                      },
                    ),
            ),

      // Add notice button.
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        onPressed: () {
          showNoticeDialog();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
