import 'package:flutter/material.dart';
import 'package:energyiot/models/meter.dart';
import 'package:energyiot/services/meters_service.dart';

class MetersScreen extends StatefulWidget {
  final Function(Meter meter) onMeterSelected;

  const MetersScreen({
    super.key,
    required this.onMeterSelected,
  });

  @override
  State<MetersScreen> createState() => _MetersScreenState();
}

class _MetersScreenState extends State<MetersScreen> {
  final MetersService _metersService = MetersService();

  void showAddMeterDialog() {
    final idController = TextEditingController();
    final regionController = TextEditingController();
    final addressController = TextEditingController();
    final latitudeController = TextEditingController();
    final longitudeController = TextEditingController();

    String status = "online";

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Add Meter"),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: idController,
                  decoration: const InputDecoration(labelText: "Meter ID"),
                ),
                TextField(
                  controller: regionController,
                  decoration: const InputDecoration(labelText: "Region"),
                ),
                TextField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: "Address"),
                ),
                TextField(
                  controller: latitudeController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Latitude"),
                ),
                TextField(
                  controller: longitudeController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Longitude"),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: status,
                  items: const [
                    DropdownMenuItem(value: "online", child: Text("Online")),
                    DropdownMenuItem(value: "offline", child: Text("Offline")),
                  ],
                  onChanged: (value) {
                    status = value!;
                  },
                  decoration: const InputDecoration(labelText: "Status"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text("Cancel"),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              child: const Text("Add"),
              onPressed: () async {
                final meter = Meter(
                  id: idController.text.trim(),
                  region: regionController.text.trim(),
                  address: addressController.text.trim(),
                  status: status,
                  latitude: double.tryParse(latitudeController.text) ?? 0,
                  longitude: double.tryParse(longitudeController.text) ?? 0,
                );

                await _metersService.addMeter(meter);

                if (!mounted) return;

                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Meter added successfully"),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> confirmDeleteMeter(String meterId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Delete Meter"),
          content: Text("Are you sure you want to delete $meterId ?"),
          actions: [
            TextButton(
              child: const Text("Cancel"),
              onPressed: () => Navigator.pop(context, false),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.delete),
              label: const Text("Delete"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await _metersService.deleteMeter(meterId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("$meterId deleted successfully"),
        ),
      );
    }
  }

  int getCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width >= 1200) return 4;
    if (width >= 900) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  double getChildAspectRatio(BuildContext context) {
  final width = MediaQuery.of(context).size.width;

  if (width >= 1200) return 1.15;
  if (width >= 900) return 1.05;
  if (width >= 600) return 1.0;
  return 0.95;
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 105, right: 8),
          child: FloatingActionButton(
            heroTag: "add_meter_btn",
            backgroundColor: const Color(0xFF1E88E5),
            elevation: 6,
            onPressed: showAddMeterDialog,
            child: const Icon(
              Icons.add,
              size: 32,
              color: Colors.white,
            ),
          ),
        ),
      body: StreamBuilder<List<Meter>>(
        stream: _metersService.getMeters(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                "Error: ${snapshot.error}",
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          final meters = snapshot.data ?? [];

          if (meters.isEmpty) {
            return const Center(
              child: Text(
                "No meters found",
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: meters.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: getCrossAxisCount(context),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: getChildAspectRatio(context),
            ),
            itemBuilder: (_, index) {
              final meter = meters[index];

              final bool isOnline = meter.status == "online";

              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  widget.onMeterSelected(meter);
                },
                child: Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: isOnline
                                  ? Colors.green.withOpacity(0.15)
                                  : Colors.red.withOpacity(0.15),
                              child: Icon(
                                Icons.electric_meter,
                                color: isOnline ? Colors.green : Colors.red,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 12),                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isOnline
                                    ? Colors.green.withOpacity(0.15)
                                    : Colors.red.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                meter.status.toUpperCase(),
                                style: TextStyle(
                                  color: isOnline ? Colors.green : Colors.red,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        Text(
                          meter.id,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Row(
                          children: [
                            const Icon(
                              Icons.location_city,
                              size: 18,
                              color: Colors.blueGrey,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                meter.region,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        Row(
                          children: [
                            const Icon(
                              Icons.place,
                              size: 18,
                              color: Colors.blueGrey,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                meter.address,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),

                        const Spacer(),

                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  widget.onMeterSelected(meter);
                                },
                                icon: const Icon(Icons.visibility),
                                label: const Text("Details"),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () {
                                confirmDeleteMeter(meter.id);
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}