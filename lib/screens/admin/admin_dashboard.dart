import 'package:flutter/material.dart';

import '/widgets/app_menu.dart';
import 'package:energyiot/screens/shared/alerts_screen.dart';
import 'package:energyiot/screens/shared/meter_details_screen.dart';
import 'package:energyiot/screens/shared/analytics_screen.dart';
import 'package:energyiot/screens/shared/meters_screen.dart';
import 'package:energyiot/screens/admin/show_users_screen.dart';
import 'package:energyiot/screens/admin/upload_files_screen.dart';
import 'package:energyiot/widgets/widget_floating_button.dart';

class AdminDashboard extends StatefulWidget {
  final String role;

  const AdminDashboard({super.key, required this.role});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int selectedMenu = 0;

  bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < 600;
  }

  bool isTablet(BuildContext context) {
    return MediaQuery.of(context).size.width >= 600 &&
        MediaQuery.of(context).size.width < 1024;
  }

  bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= 1024;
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
          role: "admin",
          onMenuSelected: (index) {
            setState(() {
              selectedMenu = index;
            });
            Navigator.pop(context);
          },
        ),
      ),
      body: Stack(
        children: [
          Container(
            color: const Color(0xFFF5F7FB),
            child: getPage(),
          ),

          const ChatbotFloatingButton(),
        ],
      ),
    );
  }

  return Scaffold(
    body: Stack(
      children: [
        Row(
          children: [
            SizedBox(
              width: isTablet(context) ? 90 : 250,
              child: AppSidebar(
                selectedMenu: selectedMenu,
                role: "admin",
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

        const ChatbotFloatingButton(),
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
      case 4:
        return "Utilisateurs";
      case 5:
        return "Fichiers";
      default:
        return "Admin Dashboard";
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
        return const AlertsScreen(role: "admin");

      case 4:
        return const ShowUsersScreen();

      case 5:
        return const UploadFileScreen();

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