import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:energyiot/services/analytics_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final AnalyticsService analyticsService = AnalyticsService();

  double _maxValue(Map<String, double> data) {
    if (data.isEmpty) return 10;

    final max = data.values.reduce((a, b) => a > b ? a : b);

    if (max <= 0) return 10;

    return ((max * 1.2) / 10).ceil() * 10;
  }

  List<MapEntry<String, double>> _sortByNumericKey(Map<String, double> data) {
    final entries = data.entries.toList();

    entries.sort((a, b) {
      final aNum =
          double.tryParse(a.key.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
      final bNum =
          double.tryParse(b.key.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

      return aNum.compareTo(bNum);
    });

    return entries;
  }

  Widget buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withOpacity(0.14),
              child: Icon(
                icon,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F3D63),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildStatsGrid(
    AnalyticsData data,
    BuildContext context,
  ) {
    final width = MediaQuery.of(context).size.width;

    int crossAxisCount = 1;

    if (width >= 1200) {
      crossAxisCount = 4;
    } else if (width >= 800) {
      crossAxisCount = 2;
    }

    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisExtent: 90,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      children: [
        buildStatCard(
          title: "Total Energy Today",
          value: "${data.totalEnergyToday.toStringAsFixed(2)} kWh",
          icon: Icons.bolt,
          color: Colors.orange,
        ),
        buildStatCard(
          title: "Average Power",
          value: "${data.averagePower.toStringAsFixed(2)} W",
          icon: Icons.power,
          color: Colors.blue,
        ),
        buildStatCard(
          title: "Active Meters",
          value: "${data.activeMeters} / ${data.totalMeters}",
          icon: Icons.electric_meter,
          color: Colors.green,
        ),
        buildStatCard(
          title: "Top Consuming Meter",
          value:
              "${data.topMeterId} (${data.topMeterEnergy.toStringAsFixed(2)} kWh)",
          icon: Icons.trending_up,
          color: Colors.red,
        ),
      ],
    );
  }

  Widget buildBarChart({
    required String title,
    required Map<String, double> data,
  }) {
    final entries = data.entries.toList();

    if (entries.isEmpty) {
      return buildEmptyChart(title);
    }

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F3D63),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 280,
              child: BarChart(
                BarChartData(
                  maxY: _maxValue(data),
                  barGroups: List.generate(entries.length, (index) {
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: entries[index].value,
                          width: 18,
                          borderRadius: BorderRadius.circular(6),
                          color: const Color(0xFF3498DB),
                        ),
                      ],
                    );
                  }),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Colors.grey.withOpacity(0.15),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 45,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 34,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();

                          if (index >= 0 && index < entries.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                entries[index].key,
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          }

                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildLineChart({
    required String title,
    required Map<String, double> data,
    required List<String> fixedOrder,
    required String Function(String key) labelBuilder,
  }) {
    final orderedEntries = fixedOrder.isEmpty
        ? _sortByNumericKey(data)
        : fixedOrder
            .where((key) => data.containsKey(key))
            .map((key) => MapEntry(key, data[key]!))
            .toList();

    if (orderedEntries.isEmpty) {
      return buildEmptyChart(title);
    }

    final spots = List.generate(
      orderedEntries.length,
      (index) => FlSpot(index.toDouble(), orderedEntries[index].value),
    );

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F3D63),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 280,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (spots.length - 1).toDouble(),
                  minY: 0,
                  maxY: _maxValue(Map.fromEntries(orderedEntries)),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Colors.grey.withOpacity(0.14),
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Colors.grey.withOpacity(0.08),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 45,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 34,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();

                          if (index >= 0 && index < orderedEntries.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                labelBuilder(orderedEntries[index].key),
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          }

                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      barWidth: 3,
                      color: const Color(0xFF0057A3),
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF0057A3).withOpacity(0.28),
                            const Color(0xFF0057A3).withOpacity(0.04),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildEmptyChart(String title) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: SizedBox(
        height: 220,
        child: Center(
          child: Text("No data available for $title"),
        ),
      ),
    );
  }

  String monthLabel(String key) {
    const months = {
      "01": "Jan",
      "02": "Feb",
      "03": "Mar",
      "04": "Apr",
      "05": "May",
      "06": "Jun",
      "07": "Jul",
      "08": "Aug",
      "09": "Sep",
      "10": "Oct",
      "11": "Nov",
      "12": "Dec",
    };

    return months[key] ?? key;
  }

  @override
  Widget build(BuildContext context) {
    const dayOrder = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
    const hourOrder = ["00", "04", "08", "12", "16", "20", "24"];
    const monthOrder = [
      "01",
      "02",
      "03",
      "04",
      "05",
      "06",
      "07",
      "08",
      "09",
      "10",
      "11",
      "12",
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: StreamBuilder<AnalyticsData>(
          stream: analyticsService.getAnalytics(),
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

            final data = snapshot.data ?? AnalyticsData.empty();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isDesktop = constraints.maxWidth >= 1100;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Analytics",
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F3D63),
                        ),
                      ),

                      const SizedBox(height: 20),

                      buildStatsGrid(data, context),

                      const SizedBox(height: 22),

                      if (isDesktop)
                        Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: buildBarChart(
                                    title: "Consumption by Meter",
                                    data: data.consumptionByMeter,
                                  ),
                                ),
                                const SizedBox(width: 18),
                                Expanded(
                                  child: buildLineChart(
                                    title: "Total Hourly Consumption",
                                    data: data.hourlyTotals,
                                    fixedOrder: hourOrder,
                                    labelBuilder: (key) => "${key}h",
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: buildLineChart(
                                    title: "Total Weekly Consumption",
                                    data: data.dailyTotals,
                                    fixedOrder: dayOrder,
                                    labelBuilder: (key) => key,
                                  ),
                                ),
                                const SizedBox(width: 18),
                                Expanded(
                                  child: buildLineChart(
                                    title: "Monthly Consumption",
                                    data: data.monthlyTotals,
                                    fixedOrder: monthOrder,
                                    labelBuilder: monthLabel,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        )
                      else
                        Column(
                          children: [
                            buildBarChart(
                              title: "Consumption by Meter",
                              data: data.consumptionByMeter,
                            ),

                            const SizedBox(height: 18),

                            buildLineChart(
                              title: "Total Hourly Consumption",
                              data: data.hourlyTotals,
                              fixedOrder: hourOrder,
                              labelBuilder: (key) => "${key}h",
                            ),

                            const SizedBox(height: 18),

                            buildLineChart(
                              title: "Total Weekly Consumption",
                              data: data.dailyTotals,
                              fixedOrder: dayOrder,
                              labelBuilder: (key) => key,
                            ),

                            const SizedBox(height: 18),

                            buildLineChart(
                              title: "Monthly Consumption",
                              data: data.monthlyTotals,
                              fixedOrder: monthOrder,
                              labelBuilder: monthLabel,
                            ),
                          ],
                        ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}