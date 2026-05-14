import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TaskOrdersScreen extends StatelessWidget {
  const TaskOrdersScreen({super.key});

  Future<void> _updateStatus(String orderId, String status) async {
    await FirebaseFirestore.instance
        .collection("work_orders")
        .doc(orderId)
        .update({
      "status": status,
      "updatedAt": FieldValue.serverTimestamp(),
    });
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case "high":
        return Colors.red;
      case "medium":
        return Colors.orange;
      case "low":
        return Colors.green;
      default:
        return Colors.blueGrey;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case "completed":
        return Colors.green;
      case "in_progress":
        return Colors.orange;
      case "pending":
        return Colors.blue;
      default:
        return Colors.blueGrey;
    }
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    int crossAxisCount = 1;
    double childAspectRatio = 1.25;

    if (width >= 1200) {
      crossAxisCount = 3;
      childAspectRatio = 1.45;
    } else if (width >= 800) {
      crossAxisCount = 2;
      childAspectRatio = 1.35;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection("work_orders")
              .where("assignedToRole", isEqualTo: "technician")
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  "Erreur : ${snapshot.error}",
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(
                child: Text(
                  "Aucun ordre de maintenance",
                  style: TextStyle(fontSize: 16),
                ),
              );
            }

            final orders = snapshot.data!.docs;

            return GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: childAspectRatio,
              ),
              itemBuilder: (context, index) {
                final doc = orders[index];

                final data = doc.data() as Map<String, dynamic>;

                final priority = data["priority"] ?? "medium";
                final status = data["status"] ?? "pending";

                final priorityColor = _priorityColor(priority);
                final statusColor = _statusColor(status);

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: status == "completed"
                        ? Colors.green.withOpacity(0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: status == "completed"
                          ? Colors.green
                          : Colors.grey.shade300,
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            status == "completed"
                                ? Icons.check_circle
                                : Icons.build_circle_rounded,
                            color: status == "completed"
                                ? Colors.green
                                : const Color(0xFF0D5EA6),
                            size: 28,
                          ),

                          const SizedBox(width: 8),

                          Expanded(
                            child: Text(
                              data["title"] ??
                                  "Ordre de maintenance",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF202124),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Text(
                        "Compteur : ${data["meterId"] ?? ""}",
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        "Alerte : ${data["alertType"] ?? ""}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF555555),
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        data["description"] ?? "",
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF444444),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Row(
                        children: [
                          _chip(
                            priority.toUpperCase(),
                            priorityColor,
                          ),

                          const SizedBox(width: 8),

                          _chip(
                            status.toUpperCase(),
                            statusColor,
                          ),
                        ],
                      ),

                      const Spacer(),

                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: status == "pending"
                                  ? () {
                                      _updateStatus(
                                        doc.id,
                                        "in_progress",
                                      );
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFF0D5EA6),
                                disabledBackgroundColor:
                                    Colors.grey.shade300,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                "Commencer",
                                style: TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: ElevatedButton(
                              onPressed: status == "in_progress"
                                  ? () {
                                      _updateStatus(
                                        doc.id,
                                        "completed",
                                      );
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    status == "completed"
                                        ? Colors.green
                                        : Colors.blue,
                                disabledBackgroundColor:
                                    status == "completed"
                                        ? Colors.green
                                        : Colors.grey.shade300,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                status == "completed"
                                    ? "Terminé"
                                    : "Terminer",
                                style: const TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}