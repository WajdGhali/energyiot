import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AlertsScreen extends StatefulWidget {
  final String role;

  const AlertsScreen({
    super.key,
    required this.role,
  });

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final DatabaseReference metersRef = FirebaseDatabase.instance.ref("meters");

  Color _getAlertColor(String type) {
    switch (type.toLowerCase()) {
      case "device offline":
        return Colors.red;
      case "overconsumption":
        return Colors.orange;
      case "lack of data":
        return Colors.blue;
      case "information":
        return Colors.green;
      default:
        return Colors.blueGrey;
    }
  }

  IconData _getAlertIcon(String type) {
    switch (type.toLowerCase()) {
      case "device offline":
        return Icons.error_rounded;
      case "overconsumption":
        return Icons.warning_amber_rounded;
      case "lack of data":
        return Icons.warning_rounded;
      case "information":
        return Icons.info_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }

  Future<void> _openLocation(dynamic latitude, dynamic longitude) async {
    if (latitude == null || longitude == null) return;

    final lat = double.tryParse(latitude.toString());
    final lng = double.tryParse(longitude.toString());

    if (lat == null || lng == null) return;

    final Uri url = Uri.parse(
      "https://www.google.com/maps/search/?api=1&query=$lat,$lng",
    );

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _createWorkOrder(Map<String, dynamic> alert) async {
    final titleController = TextEditingController(
      text: "Maintenance - ${alert["type"]}",
    );

    final descriptionController = TextEditingController(
      text: alert["message"],
    );

    String priority = "medium";

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Créer un ordre de maintenance"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Compteur : ${alert["meterId"]}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: "Titre",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: "Description",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: priority,
                  decoration: const InputDecoration(
                    labelText: "Priorité",
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: "low",
                      child: Text("Faible"),
                    ),
                    DropdownMenuItem(
                      value: "medium",
                      child: Text("Moyenne"),
                    ),
                    DropdownMenuItem(
                      value: "high",
                      child: Text("Élevée"),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      priority = value;
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Annuler"),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.add_task),
              label: const Text("Créer"),
              onPressed: () async {
                await FirebaseFirestore.instance
                    .collection("work_orders")
                    .add({
                  "meterId": alert["meterId"],
                  "alertId": alert["alertId"],
                  "alertType": alert["type"],
                  "title": titleController.text.trim(),
                  "description": descriptionController.text.trim(),
                  "priority": priority,
                  "status": "pending",
                  "assignedToRole": "technician",
                  "createdBy": "admin",
                  "createdAt": FieldValue.serverTimestamp(),
                });

                if (!mounted) return;

                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Ordre de maintenance créé avec succès"),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  List<Map<String, dynamic>> _extractAlerts(dynamic value) {
    final List<Map<String, dynamic>> alerts = [];

    if (value == null) return alerts;

    final metersData = Map<dynamic, dynamic>.from(value as Map);

    metersData.forEach((meterId, meterValue) {
      final meter = Map<dynamic, dynamic>.from(meterValue);

      final info = meter["info"] != null
          ? Map<dynamic, dynamic>.from(meter["info"])
          : {};

      if (meter["alerts"] != null) {
        final alertsMap = Map<dynamic, dynamic>.from(meter["alerts"]);

        alertsMap.forEach((alertId, alertValue) {
          final alert = Map<dynamic, dynamic>.from(alertValue);

          alerts.add({
            "alertId": alertId.toString(),
            "meterId": meterId.toString(),
            "type": alert["type"]?.toString() ?? "Unknown",
            "message": alert["message"]?.toString() ?? "No description",
            "status": alert["status"]?.toString() ?? "inactive",
            "timestamp": alert["timestamp"] ?? 0,
            "latitude": info["latitude"],
            "longitude": info["longitude"],
          });
        });
      }
    });

    alerts.sort((a, b) {
      final aTime = int.tryParse(a["timestamp"].toString()) ?? 0;
      final bTime = int.tryParse(b["timestamp"].toString()) ?? 0;
      return bTime.compareTo(aTime);
    });

    return alerts;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    int crossAxisCount = 1;

    if (width >= 1100) {
      crossAxisCount = 4;
    } else if (width >= 800) {
      crossAxisCount = 3;
    } else if (width >= 550) {
      crossAxisCount = 2;
    }

    final double childAspectRatio = width >= 1100
        ? 1.25
        : width >= 800
            ? 1.15
            : width >= 550
                ? 1.05
                : 0.82;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: StreamBuilder<DatabaseEvent>(
          stream: metersRef.onValue,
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

            final value = snapshot.data?.snapshot.value;

            final alerts = _extractAlerts(value)
                .where((alert) => alert["status"] == "active")
                .toList();

            if (alerts.isEmpty) {
              return const Center(
                child: Text(
                  "Aucune alerte active trouvée",
                  style: TextStyle(fontSize: 16),
                ),
              );
            }

            return GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: alerts.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: childAspectRatio,
              ),
              itemBuilder: (context, index) {
                final alert = alerts[index];

                final String meterId = alert["meterId"];
                final String type = alert["type"];
                final String message = alert["message"];
                final String status = alert["status"];

                final color = _getAlertColor(type);

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: color,
                      width: 1.3,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            _getAlertIcon(type),
                            color: color,
                            size: 26,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              type,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: color,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (widget.role == "admin")
                            IconButton(
                              tooltip: "Créer un ordre",
                              icon: Icon(
                                Icons.add_task_rounded,
                                color: color,
                                size: 24,
                              ),
                              onPressed: () {
                                _createWorkOrder(alert);
                              },
                            ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Text(
                        "Meter ID: $meterId",
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF202124),
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF333333),
                        ),
                      ),

                      const SizedBox(height: 10),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            color: color,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const Spacer(),

                      SizedBox(
                        width: double.infinity,
                        height: 45,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            _openLocation(
                              alert["latitude"],
                              alert["longitude"],
                            );
                          },
                          icon: const Icon(
                            Icons.location_on_outlined,
                            size: 20,
                            color: Colors.white,
                          ),
                          label: const Text(
                            "Voir localisation",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: color,
                            elevation: 3,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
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