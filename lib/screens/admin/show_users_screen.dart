import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class ShowUsersScreen extends StatefulWidget {
  const ShowUsersScreen({super.key});

  @override
  State<ShowUsersScreen> createState() => _ShowUsersScreenState();
}

class _ShowUsersScreenState extends State<ShowUsersScreen> {
  Future<void> _openFirebaseUsersPage() async {
    final Uri url = Uri.parse(
      "https://console.firebase.google.com/u/1/project/myproject-9da64/overview",
    );

    if (!await launchUrl(url, webOnlyWindowName: "_blank")) {
      throw Exception("Could not open Firebase Console");
    }
  }

  void _showAddUserInstructions(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.person_add_alt_1,
                color: Color(0xFF3498DB),
              ),
              SizedBox(width: 8),
              Text('User Management'),
            ],
          ),
          content: const SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'To create or delete a user:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),
                Text('1. Open Firebase Console'),
                Text('2. Go to Authentication > Users'),
                Text('3. Add or delete a user'),
                SizedBox(height: 10),
                Text(
                  'Then update Firestore collection "users"',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text('- name'),
                Text('- email'),
                Text('- role'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRoleBadge(String role) {
    final bool isAdmin = role.toLowerCase() == 'admin';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: isAdmin
            ? const Color(0xFFD6E9FF)
            : const Color(0xFFDFF3E4),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        role.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: isAdmin
              ? const Color(0xFF1E88E5)
              : const Color(0xFF43A047),
        ),
      ),
    );
  }

  Widget buildMobileCard({
    required String name,
    required String email,
    required String role,
  }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                const Icon(
                  Icons.email_outlined,
                  size: 18,
                  color: Colors.black54,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    email,
                    style: const TextStyle(
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            _buildRoleBadge(role),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF3498DB);
    const Color borderColor = Color(0xFFE3E7ED);
    const Color tableHeaderColor = Color(0xFFF7F9FC);
    const Color pageBg = Color(0xFFF3F5F8);

    final width = MediaQuery.of(context).size.width;

    final isMobile = width < 700;

    return Scaffold(
      backgroundColor: pageBg,
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 10 : 16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Container(
                height: 4,
                decoration: const BoxDecoration(
                  color: primaryBlue,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(8),
                  ),
                ),
              ),

              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(isMobile ? 12 : 16),
                  child: Column(
                    children: [

                      /// HEADER
                      isMobile
                          ? Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                              children: [
                                ElevatedButton.icon(
                                  onPressed:
                                      _openFirebaseUsersPage,
                                  icon: const Icon(
                                    Icons.person_add_alt_1,
                                  ),
                                  label:
                                      const Text("Manage Users"),
                                  style:
                                      ElevatedButton.styleFrom(
                                    backgroundColor:
                                        primaryBlue,
                                    foregroundColor:
                                        Colors.white,
                                  ),
                                ),

                                const SizedBox(height: 10),

                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _showAddUserInstructions(
                                          context),
                                  icon: const Icon(
                                    Icons.info_outline,
                                  ),
                                  label: const Text(
                                      "Instructions"),
                                ),
                              ],
                            )
                          : Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  tooltip:
                                      "Add user (Firebase Console)",
                                  icon: const Icon(
                                    Icons.person_add_alt_1,
                                    color: primaryBlue,
                                  ),
                                  onPressed:
                                      _openFirebaseUsersPage,
                                ),

                                IconButton(
                                  tooltip:
                                      "Delete user (Firebase Console)",
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed:
                                      _openFirebaseUsersPage,
                                ),

                                const SizedBox(width: 10),

                                ElevatedButton.icon(
                                  onPressed: () =>
                                      _showAddUserInstructions(
                                          context),
                                  icon: const Icon(
                                      Icons.info_outline),
                                  label:
                                      const Text('Instructions'),
                                  style:
                                      ElevatedButton.styleFrom(
                                    backgroundColor:
                                        primaryBlue,
                                    foregroundColor:
                                        Colors.white,
                                  ),
                                ),
                              ],
                            ),

                      const SizedBox(height: 16),

                      /// USERS LIST
                      Expanded(
                        child: StreamBuilder<
                            QuerySnapshot<
                                Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .orderBy('name')
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child:
                                    CircularProgressIndicator(),
                              );
                            }

                            if (snapshot.hasError) {
                              return Center(
                                child: Text(
                                  'Error: ${snapshot.error}',
                                  style: const TextStyle(
                                    color: Colors.red,
                                  ),
                                ),
                              );
                            }

                            final docs =
                                snapshot.data?.docs ?? [];

                            if (docs.isEmpty) {
                              return const Center(
                                child: Text('No users found'),
                              );
                            }

                            /// MOBILE CARDS
                            if (isMobile) {
                              return ListView.builder(
                                itemCount: docs.length,
                                itemBuilder:
                                    (context, index) {
                                  final data =
                                      docs[index].data();

                                  return buildMobileCard(
                                    name:
                                        (data['name'] ?? '')
                                            .toString(),
                                    email:
                                        (data['email'] ?? '')
                                            .toString(),
                                    role:
                                        (data['role'] ?? '')
                                            .toString(),
                                  );
                                },
                              );
                            }

                            /// DESKTOP TABLE
                            return Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: borderColor),
                                borderRadius:
                                    BorderRadius.circular(4),
                              ),
                              child: Column(
                                children: [

                                  /// TABLE HEADER
                                  Container(
                                    color: tableHeaderColor,
                                    padding:
                                        const EdgeInsets
                                            .symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    child: const Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            'Name',
                                            style: TextStyle(
                                              fontWeight:
                                                  FontWeight
                                                      .bold,
                                              color: Color(
                                                  0xFF2C7EC4),
                                            ),
                                          ),
                                        ),

                                        Expanded(
                                          flex: 4,
                                          child: Text(
                                            'Email',
                                            style: TextStyle(
                                              fontWeight:
                                                  FontWeight
                                                      .bold,
                                              color: Color(
                                                  0xFF2C7EC4),
                                            ),
                                          ),
                                        ),

                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            'Role',
                                            style: TextStyle(
                                              fontWeight:
                                                  FontWeight
                                                      .bold,
                                              color: Color(
                                                  0xFF2C7EC4),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  /// TABLE BODY
                                  Expanded(
                                    child:
                                        ListView.separated(
                                      itemCount:
                                          docs.length,
                                      separatorBuilder:
                                          (_, __) =>
                                              const Divider(
                                                  height: 1),
                                      itemBuilder:
                                          (context, index) {
                                        final data =
                                            docs[index]
                                                .data();

                                        final String name =
                                            (data['name'] ??
                                                    '')
                                                .toString();

                                        final String email =
                                            (data['email'] ??
                                                    '')
                                                .toString();

                                        final String role =
                                            (data['role'] ??
                                                    '')
                                                .toString();

                                        return Container(
                                          padding:
                                              const EdgeInsets
                                                  .symmetric(
                                            horizontal:
                                                16,
                                            vertical: 16,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                flex: 3,
                                                child: Text(
                                                    name),
                                              ),

                                              Expanded(
                                                flex: 4,
                                                child: Text(
                                                    email),
                                              ),

                                              Expanded(
                                                flex: 2,
                                                child:
                                                    _buildRoleBadge(
                                                        role),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
