import 'package:flutter/material.dart';
import '/widgets/app_menu.dart';

import 'package:energyiot/screens/shared/meters_screen.dart';
import 'package:energyiot/screens/shared/meter_details_screen.dart';
import 'package:energyiot/screens/shared/analytics_screen.dart';
import 'package:energyiot/screens/shared/alerts_screen.dart';
import 'package:energyiot/screens/technician/task_orders_screen.dart';

class TechDashboard extends StatefulWidget {
  final String role;

  const TechDashboard({super.key, required this.role});

  @override
  State<TechDashboard> createState() => _TechDashboardState();
}

class _TechDashboardState extends State<TechDashboard> {
  int selectedMenu = 0;

  bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < 600;
  }

  bool isTablet(BuildContext context) {
    return MediaQuery.of(context).size.width >= 600 &&
        MediaQuery.of(context).size.width < 1024;
  }

  @override
  Widget build(BuildContext context) {
    if (isMobile(context)) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_getTitle()),
        ),
        drawer: Drawer(
          child: AppSidebar(
            selectedMenu: selectedMenu,
            role: "technician",
            onMenuSelected: (index) {
              setState(() {
                selectedMenu = index;
              });
              Navigator.pop(context);
            },
          ),
        ),
        body: Container(
          color: const Color(0xFFF5F7FB),
          child: getPage(),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          SizedBox(
            width: isTablet(context) ? 90 : 250,
            child: AppSidebar(
              selectedMenu: selectedMenu,
              role: "technician",
              onMenuSelected: (index) {
                setState(() {
                  selectedMenu = index;
                });
              },
            ),
          ),
          Expanded(
            child: Container(
              color: const Color(0xFFF5F7FB),
              child: getPage(),
            ),
          ),
        ],
      ),
    );
  }

  String _getTitle() {
    switch (selectedMenu) {
      case 0:
        return "Compteurs";
      case 1:
        return "Analyses";
      case 2:
        return "Alertes";
      case 3:
        return "Maintenance";
      default:
        return "Technician Dashboard";
    }
  }

  Widget getPage() {
    switch (selectedMenu) {
      case 0:
        return MetersScreen(
          onMeterSelected: (meter) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MeterDetailsScreen(meter: meter),
              ),
            );
          },
        );

      case 1:
        return const AnalyticsScreen();

      case 2:
        return const AlertsScreen();

      case 3:
        return const TaskOrdersScreen();

      default:
        return MetersScreen(
          onMeterSelected: (meter) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MeterDetailsScreen(meter: meter),
              ),
            );
          },
        );
    }
  }
}