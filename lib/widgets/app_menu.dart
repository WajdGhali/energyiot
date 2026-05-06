import 'package:flutter/material.dart';

class AppSidebar extends StatelessWidget {
  final int selectedMenu;
  final Function(int) onMenuSelected;
  final String role;

  const AppSidebar({
    super.key,
    required this.selectedMenu,
    required this.onMenuSelected,
    required this.role,
  });

  bool isCompact(BuildContext context) {
    return MediaQuery.of(context).size.width >= 600 &&
        MediaQuery.of(context).size.width < 1024;
  }

  @override
  Widget build(BuildContext context) {
    final compact = isCompact(context);

    return Container(
      width: compact ? 90 : 230,
      color: const Color(0xFF0057A3),
      child: Column(
        crossAxisAlignment:
            compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 30),

          Padding(
            padding: const EdgeInsets.all(16),
            child: compact
                ? const Icon(
                    Icons.energy_savings_leaf,
                    color: Colors.white,
                    size: 32,
                  )
                : Text(
                    role == "admin"
                        ? "Admin Dashboard"
                        : "Technician Dashboard",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),

          const Divider(color: Colors.white30),

          buildMenuItem(context, Icons.storage, "Meters", 0),
          buildMenuItem(context, Icons.analytics, "Analytics", 1),
          buildMenuItem(context, Icons.warning, "Alerts", 2),

          if (role == "admin") ...[
            buildMenuItem(context, Icons.verified_user, "Show users", 4),
            buildMenuItem(context, Icons.file_download_sharp, "Upload file", 5),
          ],

          if (role == "technician")
            buildMenuItem(context, Icons.build, "Maintenance Tasks", 3),

          const Spacer(),

          buildMenuItem(context, Icons.logout, "Logout", 99),
        ],
      ),
    );
  }

  Widget buildMenuItem(
    BuildContext context,
    IconData icon,
    String title,
    int index,
  ) {
    final compact = isCompact(context);
    final bool isSelected = selectedMenu == index;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: 5,
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(
          horizontal: compact ? 0 : 12,
        ),
        leading: compact
            ? null
            : Icon(
                icon,
                color: Colors.white,
              ),
        title: compact
            ? Tooltip(
                message: title,
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 26,
                ),
              )
            : Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight:
                      isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
        tileColor: isSelected
            ? Colors.blue.withOpacity(0.3)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        onTap: () {
          if (index == 99) {
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/',
              (route) => false,
            );
          } else {
            onMenuSelected(index);
          }
        },
      ),
    );
  }
}