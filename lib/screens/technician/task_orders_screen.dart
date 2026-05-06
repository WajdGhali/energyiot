import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TaskOrdersScreen extends StatefulWidget {
  const TaskOrdersScreen({super.key});

  @override
  State<TaskOrdersScreen> createState() => _TaskOrdersScreenState();
}

class _TaskOrdersScreenState extends State<TaskOrdersScreen> {
  final CollectionReference tasksRef =
      FirebaseFirestore.instance.collection("task_orders");

  Future<void> _createTask({
    required String title,
    required String description,
    required String region,
    required String type,
  }) async {
    await tasksRef.add({
      "title": title,
      "description": description,
      "region": region,
      "type": type,
      "status": "pending",
      "createdAt": Timestamp.now(),
      "createdBy": "technician",
    });
  }

  Future<void> _updateStatus(String docId, String status) async {
    await tasksRef.doc(docId).update({
      "status": status,
      "updatedAt": Timestamp.now(),
    });
  }

  Future<void> _deleteTask(String docId) async {
    await tasksRef.doc(docId).delete();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Task deleted successfully")),
    );
  }

  Color _getColor(String status) {
    switch (status) {
      case "pending":
        return Colors.orange;
      case "in_progress":
        return Colors.blue;
      case "done":
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _getIcon(String status) {
    switch (status) {
      case "pending":
        return Icons.hourglass_empty;
      case "in_progress":
        return Icons.build;
      case "done":
        return Icons.check_circle;
      default:
        return Icons.task;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1000;
    final isMobile = width < 650;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),

      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF3498DB),
        onPressed: _showCreateTicket,
        child: const Icon(Icons.add, color: Colors.white),
      ),

      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: tasksRef.orderBy("createdAt", descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  "Error: ${snapshot.error}",
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return const Center(
                child: Text(
                  "No work orders found",
                  style: TextStyle(fontSize: 16),
                ),
              );
            }

            if (isDesktop) {
              return GridView.builder(
                padding: const EdgeInsets.all(24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 18,
                  mainAxisSpacing: 18,
                  childAspectRatio: 1.55,
                ),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  return _buildTaskCard(docs[index], isMobile);
                },
              );
            }

            return ListView.builder(
              padding: EdgeInsets.all(isMobile ? 12 : 20),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                return _buildTaskCard(docs[index], isMobile);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildTaskCard(QueryDocumentSnapshot doc, bool isMobile) {
    final data = doc.data() as Map<String, dynamic>;

    final String title = (data["title"] ?? "").toString();
    final String description = (data["description"] ?? "").toString();
    final String region = (data["region"] ?? "").toString();
    final String type = (data["type"] ?? "").toString();
    final String status = (data["status"] ?? "pending").toString();

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          _showTaskDetails(
            docId: doc.id,
            title: title,
            description: description,
            region: region,
            type: type,
            status: status,
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: _getColor(status).withOpacity(0.15),
                    child: Icon(
                      _getIcon(status),
                      color: _getColor(status),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title.isEmpty ? "Work Order" : title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == "delete") {
                        _deleteTask(doc.id);
                      } else {
                        _updateStatus(doc.id, value);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: "pending",
                        child: Text("Mark as Pending"),
                      ),
                      PopupMenuItem(
                        value: "in_progress",
                        child: Text("Mark as In Progress"),
                      ),
                      PopupMenuItem(
                        value: "done",
                        child: Text("Mark as Done"),
                      ),
                      PopupMenuDivider(),
                      PopupMenuItem(
                        value: "delete",
                        child: Text("Delete"),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Text(
                description.isEmpty ? "No description" : description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54),
              ),

              const SizedBox(height: 14),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildBadge(Icons.location_on, region),
                  _buildBadge(Icons.category, type),
                  _buildStatusBadge(status),
                ],
              ),

              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFF3498DB)),
          const SizedBox(width: 5),
          Text(
            text.isEmpty ? "Unknown" : text,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _getColor(status).withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: _getColor(status),
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  void _showCreateTicket() {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();

    String selectedRegion = "Tunis Nord";
    String selectedType = "Maintenance";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        final isMobile = MediaQuery.of(context).size.width < 650;

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: isMobile ? 16 : 40,
            right: isMobile ? 16 : 40,
            top: 20,
          ),
          child: StatefulBuilder(
            builder: (context, setStateModal) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Create Work Order",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: "Title",
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 16),

                    isMobile
                        ? Column(
                            children: [
                              _regionDropdown(
                                selectedRegion,
                                (value) {
                                  setStateModal(() {
                                    selectedRegion = value;
                                  });
                                },
                              ),
                              const SizedBox(height: 16),
                              _typeDropdown(
                                selectedType,
                                (value) {
                                  setStateModal(() {
                                    selectedType = value;
                                  });
                                },
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: _regionDropdown(
                                  selectedRegion,
                                  (value) {
                                    setStateModal(() {
                                      selectedRegion = value;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _typeDropdown(
                                  selectedType,
                                  (value) {
                                    setStateModal(() {
                                      selectedType = value;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: "Description",
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          if (titleController.text.trim().isEmpty) {
                            return;
                          }

                          await _createTask(
                            title: titleController.text.trim(),
                            description: descriptionController.text.trim(),
                            region: selectedRegion,
                            type: selectedType,
                          );

                          if (!mounted) return;

                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.save),
                        label: const Text("Submit"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3498DB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _regionDropdown(
    String selectedRegion,
    Function(String value) onChanged,
  ) {
    return DropdownButtonFormField<String>(
      value: selectedRegion,
      items: const [
        DropdownMenuItem(value: "Tunis Nord", child: Text("Tunis Nord")),
        DropdownMenuItem(value: "Tunis Centre", child: Text("Tunis Centre")),
        DropdownMenuItem(value: "Tunis Sud", child: Text("Tunis Sud")),
        DropdownMenuItem(value: "Sousse", child: Text("Sousse")),
        DropdownMenuItem(value: "Sfax", child: Text("Sfax")),
      ],
      onChanged: (value) {
        if (value != null) {
          onChanged(value);
        }
      },
      decoration: const InputDecoration(
        labelText: "Region",
        border: OutlineInputBorder(),
      ),
    );
  }

  Widget _typeDropdown(
    String selectedType,
    Function(String value) onChanged,
  ) {
    return DropdownButtonFormField<String>(
      value: selectedType,
      items: const [
        DropdownMenuItem(value: "Maintenance", child: Text("Maintenance")),
        DropdownMenuItem(value: "Repair", child: Text("Repair")),
        DropdownMenuItem(value: "Inspection", child: Text("Inspection")),
      ],
      onChanged: (value) {
        if (value != null) {
          onChanged(value);
        }
      },
      decoration: const InputDecoration(
        labelText: "Type",
        border: OutlineInputBorder(),
      ),
    );
  }

  void _showTaskDetails({
    required String docId,
    required String title,
    required String description,
    required String region,
    required String type,
    required String status,
  }) {
    String selectedStatus = status;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.isEmpty ? "Work Order" : title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text("ID: $docId"),
                    Text("Region: $region"),
                    Text("Type: $type"),

                    const SizedBox(height: 12),

                    Text(description.isEmpty ? "No description" : description),

                    const SizedBox(height: 20),

                    DropdownButtonFormField<String>(
                      value: selectedStatus,
                      items: const [
                        DropdownMenuItem(
                          value: "pending",
                          child: Text("Pending"),
                        ),
                        DropdownMenuItem(
                          value: "in_progress",
                          child: Text("In Progress"),
                        ),
                        DropdownMenuItem(
                          value: "done",
                          child: Text("Done"),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setStateModal(() {
                            selectedStatus = value;
                          });
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: "Status",
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              await _updateStatus(docId, selectedStatus);

                              if (!mounted) return;

                              Navigator.pop(context);
                            },
                            icon: const Icon(Icons.update),
                            label: const Text("Update"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF3498DB),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          onPressed: () async {
                            await _deleteTask(docId);

                            if (!mounted) return;

                            Navigator.pop(context);
                          },
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}