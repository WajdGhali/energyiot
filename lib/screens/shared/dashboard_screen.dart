import 'package:flutter/material.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {

    List alerts = [
      {
        "type": "Overconsumption",
        "message": "Power consumption exceeds threshold",
        "color": Colors.orange
      },
      {
        "type": "Device Failure",
        "message": "Meter sensor malfunction",
        "color": Colors.red
      },
      {
        "type": "No Data",
        "message": "No data received for 10 minutes",
        "color": Colors.blue
      }
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("EnergyIoT"),
      ),

      body: Padding(
        padding: const EdgeInsets.all(12),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Text(
              "Welcome to EnergyIoT",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              "Alerts",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Expanded(
              child: ListView(
                children: alerts.map((alert) {
                  return Card(
                    color: alert["color"].withOpacity(0.1),

                    child: ListTile(
                      leading: Icon(
                        Icons.warning,
                        color: alert["color"],
                      ),

                      title: Text(alert["type"]),
                      subtitle: Text(alert["message"]),

                    ),
                  );
                }).toList(),
              ),
            ),

          ],
        ),
      ),
    );
  }
}