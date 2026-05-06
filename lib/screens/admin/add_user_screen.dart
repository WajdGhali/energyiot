import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddUserScreen extends StatefulWidget {
  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {

  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();

  String role = "technician";

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(20),
        color: Colors.white,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            const Text("Add User",
                style: TextStyle(fontSize: 20)),

            const SizedBox(height: 20),

            TextField(controller: name, decoration: const InputDecoration(hintText: "username")),
            TextField(controller: email, decoration: const InputDecoration(hintText: "email")),
            TextField(controller: password, decoration: const InputDecoration(hintText: "password")),

            const SizedBox(height: 10),

            DropdownButton<String>(
              value: role,
              items: const [
                DropdownMenuItem(value: "admin", child: Text("Admin")),
                DropdownMenuItem(value: "technician", child: Text("Technician")),
              ],
              onChanged: (value) {
                setState(() {
                  role = value!;
                });
              },
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () async {
                await FirebaseFirestore.instance.collection('users').add({
                  'name': name.text,
                  'email': email.text,
                  'role': role,
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("User Added")),
                );
              },
              child: const Text("Add New User"),
            )
          ],
        ),
      ),
    );
  }
}