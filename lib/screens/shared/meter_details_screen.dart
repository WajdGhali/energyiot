import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:energyiot/models/meter.dart';
import 'package:url_launcher/url_launcher.dart';

class MeterDetailsScreen extends StatefulWidget {
  final Meter meter;

  const MeterDetailsScreen({
    super.key,
    required this.meter,
  });

  @override
  State<MeterDetailsScreen> createState() => _MeterDetailsScreenState();
}

class _MeterDetailsScreenState extends State<MeterDetailsScreen> {
  String selectedPeriod = "24h";

  double voltage = 0;
  double current = 0;
  double power = 0;
  double energy = 0;
  double frequency = 0;
  double powerFactor = 0;

  Map<String, dynamic> hourlyData = {};
  Map<String, dynamic> dailyData = {};
  Map<String, dynamic> monthlyData = {};

  bool isLoading = true;
  late DatabaseReference meterRef;

  @override
  void initState() {
    super.initState();

    meterRef = FirebaseDatabase.instance.ref("meters/${widget.meter.id}");

    loadMeterData();
  }

  void loadMeterData() {
    meterRef.onValue.listen((event) {
      final rawData = event.snapshot.value;

      if (rawData != null && rawData is Map) {
        final data = Map<String, dynamic>.from(rawData);

        final latest = Map<String, dynamic>.from(data["latest"] ?? {});
        final hourly = Map<String, dynamic>.from(data["hourly"] ?? {});
        final daily = Map<String, dynamic>.from(data["daily"] ?? {});
        final monthly = Map<String, dynamic>.from(data["monthly"] ?? {});

        setState(() {
          voltage = _toDouble(latest["voltage"]);
          current = _toDouble(latest["current"]);
          power = _toDouble(latest["power"]);
          energy = _toDouble(latest["energy_today"]);
          frequency = _toDouble(latest["frequency"]);
          powerFactor = _toDouble(latest["power_factor"]);

          hourlyData = hourly;
          dailyData = daily;
          monthlyData = monthly;

          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    });
  }

  double _toDouble(dynamic value) {
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  double _extractNumericKey(String key) {
    final parsed = double.tryParse(key);
    if (parsed != null) return parsed;

    final numericOnly = key.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(numericOnly) ?? 0;
  }

  List<MapEntry<String, dynamic>> _sortByNumericKey(
    Map<String, dynamic> source,
  ) {
    final entries = source.entries.toList();

    entries.sort((a, b) {
      final aNum = _extractNumericKey(a.key.toString());
      final bNum = _extractNumericKey(b.key.toString());
      return aNum.compareTo(bNum);
    });

    return entries;
  }

  Future<void> _openGoogleMaps() async {
    final lat = widget.meter.latitude;
    final lng = widget.meter.longitude;

    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );

    if (!await launchUrl(url, webOnlyWindowName: "_blank")) {
      throw Exception("Could not open Google Maps");
    }
  }

  List<FlSpot> getChartData() {
    if (selectedPeriod == "24h") {
      final entries = _sortByNumericKey(hourlyData);

      return entries.map((e) {
        return FlSpot(
          _extractNumericKey(e.key.toString()),
          _toDouble(e.value),
        );
      }).toList();
    }

    if (selectedPeriod == "7j") {
      const orderedDays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];

      return List.generate(orderedDays.length, (index) {
        final value = _toDouble(dailyData[orderedDays[index]]);
        return FlSpot(index.toDouble(), value);
      });
    }

    final entries = _sortByNumericKey(monthlyData);

    return entries.map((e) {
      return FlSpot(
        _extractNumericKey(e.key.toString()),
        _toDouble(e.value),
      );
    }).toList();
  }

  double getMaxX() {
    if (selectedPeriod == "24h") return 24;
    if (selectedPeriod == "7j") return 6;
    return 12;
  }

  double getMaxY() {
    final spots = getChartData();

    if (spots.isEmpty) return 10;

    final max = spots.map((e) => e.y).reduce((a, b) => a > b ? a : b);

    if (max <= 0) return 10;

    final paddedMax = max * 1.2;

    if (paddedMax <= 10) {
      return ((paddedMax / 2).ceil() * 2).toDouble();
    }

    if (paddedMax <= 50) {
      return ((paddedMax / 5).ceil() * 5).toDouble();
    }

    if (paddedMax <= 100) {
      return ((paddedMax / 10).ceil() * 10).toDouble();
    }

    if (paddedMax <= 200) {
      return ((paddedMax / 20).ceil() * 20).toDouble();
    }

    return ((paddedMax / 50).ceil() * 50).toDouble();
  }

  double getYAxisInterval() {
    final maxY = getMaxY();

    if (maxY <= 10) return 2;
    if (maxY <= 50) return 5;
    if (maxY <= 100) return 10;
    if (maxY <= 200) return 20;
    return 50;
  }

  String getMonthLabel(int month) {
    const months = [
      "",
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];

    if (month >= 1 && month <= 12) return months[month];
    return month.toString();
  }

  Widget buildMeterCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.15),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        trailing: Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget buildLocationButtonCard() {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.blue.withOpacity(0.15),
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Exact Location",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              "Open the meter location in Google Maps",
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openGoogleMaps,
                      icon: const Icon(Icons.open_in_new),
                      label: const Text("Open Maps"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0057A3),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.blue.withOpacity(0.15),
                    child: const Icon(Icons.location_on, color: Colors.blue),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Exact Location",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Open the meter location in Google Maps",
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _openGoogleMaps,
                    icon: const Icon(Icons.open_in_new),
                    label: const Text("Open Maps"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0057A3),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget buildConsumptionChart() {
    final spots = getChartData();
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Energy Consumption",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          height: isMobile ? 380 : 460,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
          child: spots.isEmpty
              ? const Center(child: Text("No data available"))
              : Padding(
                  padding: const EdgeInsets.only(
                    right: 18,
                    top: 12,
                    bottom: 12,
                  ),
                  child: LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: getMaxX(),
                      minY: 0,
                      maxY: getMaxY(),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: getYAxisInterval(),
                            reservedSize: 70,
                            getTitlesWidget: (value, meta) {
                              if (value < 0) return const SizedBox.shrink();

                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Text(
                                  value.toInt().toString(),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.black54,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: selectedPeriod == "24h"
                                ? 6
                                : selectedPeriod == "7j"
                                    ? 1
                                    : 2,
                            reservedSize: 45,
                            getTitlesWidget: (value, meta) {
                              if (selectedPeriod == "24h") {
                                if (value % 6 == 0) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      "${value.toInt()}h",
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  );
                                }
                              } else if (selectedPeriod == "7j") {
                                const days = [
                                  "M",
                                  "Tu",
                                  "W",
                                  "Th",
                                  "F",
                                  "Sa",
                                  "Su",
                                ];

                                if (value >= 0 && value <= 6) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      days[value.toInt()],
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  );
                                }
                              } else {
                                final month = value.toInt();

                                if (month >= 1 && month <= 12) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      getMonthLabel(month),
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  );
                                }
                              }

                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: true,
                        horizontalInterval: getYAxisInterval(),
                        verticalInterval: selectedPeriod == "24h"
                            ? 6
                            : selectedPeriod == "7j"
                                ? 1
                                : 2,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: Colors.grey.withOpacity(0.12),
                          strokeWidth: 1,
                        ),
                        getDrawingVerticalLine: (value) => FlLine(
                          color: Colors.grey.withOpacity(0.08),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          barWidth: 3,
                          color: const Color(0xFF0057A3),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF0057A3).withOpacity(0.30),
                                const Color(0xFF0057A3).withOpacity(0.05),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                          dotData: const FlDotData(show: true),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasFrequency = frequency > 0;
    final hasPowerFactor = powerFactor > 0;

    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 600;
    final isTablet = width >= 600 && width < 1024;
    final isDesktop = width >= 1024;

    int gridCount = 1;

    if (isDesktop) {
      gridCount = 3;
    } else if (isTablet) {
      gridCount = 2;
    }

    final cards = [
      buildMeterCard(
        "Power",
        "${power.toStringAsFixed(2)} W",
        Icons.bolt,
        Colors.orange,
      ),
      buildMeterCard(
        "Voltage",
        "${voltage.toStringAsFixed(1)} V",
        Icons.flash_on,
        Colors.blue,
      ),
      buildMeterCard(
        "Current",
        "${current.toStringAsFixed(2)} A",
        Icons.electric_bolt,
        Colors.green,
      ),
      buildMeterCard(
        "Energy",
        "${energy.toStringAsFixed(2)} kWh",
        Icons.battery_charging_full,
        Colors.purple,
      ),
      if (hasFrequency)
        buildMeterCard(
          "Frequency",
          "${frequency.toStringAsFixed(1)} Hz",
          Icons.graphic_eq,
          Colors.teal,
        ),
      if (hasPowerFactor)
        buildMeterCard(
          "Power Factor",
          powerFactor.toStringAsFixed(2),
          Icons.tune,
          Colors.indigo,
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text("Meter ${widget.meter.id}"),
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 30 : 12,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: gridCount,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: isMobile ? 3.3 : 3.2,
                    children: cards,
                  ),
                  const SizedBox(height: 20),
                  buildLocationButtonCard(),
                  const SizedBox(height: 25),
                  Wrap(
                    spacing: 12,
                    children: ["24h", "7j", "1M"].map((period) {
                      return ChoiceChip(
                        label: Text(period),
                        selected: selectedPeriod == period,
                        onSelected: (_) {
                          setState(() {
                            selectedPeriod = period;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 25),
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(isMobile ? 12 : 18),
                      child: buildConsumptionChart(),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}