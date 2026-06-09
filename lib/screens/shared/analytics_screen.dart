import 'dart:math';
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

  static const Color primary = Color(0xFF0057A3);
  static const Color dark = Color(0xFF0F3D63);
  static const Color bg = Color(0xFFF5F7FB);

  double _maxValue(Map<String, double> data) {
    if (data.isEmpty) return 10;
    final maxValue = data.values.reduce(max);
    if (maxValue <= 10) return 10;
    if (maxValue <= 50) return 50;
    if (maxValue <= 100) return 100;
    if (maxValue <= 200) return 200;
    return ((maxValue / 100).ceil() * 100).toDouble();
  }

  double _interval(double maxY) {
    if (maxY <= 10) return 2;
    if (maxY <= 50) return 10;
    if (maxY <= 100) return 20;
    if (maxY <= 200) return 50;
    return maxY / 5;
  }

  List<MapEntry<String, double>> _sortNumeric(Map<String, double> data) {
    final entries = data.entries.toList();
    entries.sort((a, b) {
      final an = double.tryParse(a.key.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      final bn = double.tryParse(b.key.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      return an.compareTo(bn);
    });
    return entries;
  }

  Widget _card({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _kpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return _card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: color.withOpacity(0.15),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpiGrid(AnalyticsData data) {
    final cards = [
      _kpiCard(
        title: "Total Energy Today",
        value: "${data.totalEnergyToday.toStringAsFixed(2)} kWh",
        icon: Icons.bolt,
        color: Colors.orange,
      ),
      _kpiCard(
        title: "Average Power",
        value: "${data.averagePower.toStringAsFixed(2)} W",
        icon: Icons.power,
        color: Colors.blue,
      ),
      _kpiCard(
        title: "Active Meters",
        value: "${data.activeMeters} / ${data.totalMeters}",
        icon: Icons.electric_meter,
        color: Colors.green,
      ),
      _kpiCard(
        title: "Top Consuming Meter",
        value: "${data.topMeterId} (${data.topMeterEnergy.toStringAsFixed(2)} kWh)",
        icon: Icons.trending_up,
        color: Colors.redAccent,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        int count = 4;
        if (constraints.maxWidth < 650) {
          count = 1;
        } else if (constraints.maxWidth < 1000) {
          count = 2;
        }

        return GridView.builder(
          itemCount: cards.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: count,
            crossAxisSpacing: 24,
            mainAxisSpacing: 18,
            mainAxisExtent: 118,
          ),
          itemBuilder: (_, index) => cards[index],
        );
      },
    );
  }

  Widget _chartCard({
    required String title,
    required Widget child,
  }) {
    return _card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: dark,
              ),
            ),
            const SizedBox(height: 18),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }

  Widget _barChartCard(AnalyticsData data) {
    final entries = data.consumptionByMeter.entries.toList();
    final maxY = _maxValue(data.consumptionByMeter);
    final interval = _interval(maxY);

    return _chartCard(
      title: "Consumption by Meter",
      child: entries.isEmpty
          ? const Center(child: Text("Aucune donnée"))
          : BarChart(
              BarChartData(
                minY: 0,
                maxY: maxY,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: interval,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.withOpacity(0.15),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 38,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: const TextStyle(fontSize: 11),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 34,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= entries.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            entries[i].key,
                            style: const TextStyle(fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(entries.length, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: entries[i].value,
                        width: 24,
                        color: Colors.blue,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ],
                  );
                }),
              ),
            ),
    );
  }

  Widget _lineChartCard({
    required String title,
    required Map<String, double> data,
    required String Function(String) labelBuilder,
    List<String>? fixedOrder,
  }) {
    final entries = fixedOrder == null
        ? _sortNumeric(data)
        : fixedOrder
            .where((key) => data.containsKey(key))
            .map((key) => MapEntry(key, data[key]!))
            .toList();

    final maxY = _maxValue(Map.fromEntries(entries));
    final interval = _interval(maxY);

    return _chartCard(
      title: title,
      child: entries.isEmpty
          ? const Center(child: Text("Aucune donnée"))
          : LineChart(
              LineChartData(
                minX: 0,
                maxX: entries.length > 1 ? (entries.length - 1).toDouble() : 1,
                minY: 0,
                maxY: maxY,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: interval,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.withOpacity(0.15),
                    strokeWidth: 1,
                  ),
                  getDrawingVerticalLine: (value) => FlLine(
                    color: Colors.grey.withOpacity(0.08),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: const TextStyle(fontSize: 11),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 34,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= entries.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            labelBuilder(entries[i].key),
                            style: const TextStyle(fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: List.generate(
                      entries.length,
                      (i) => FlSpot(i.toDouble(), entries[i].value),
                    ),
                    isCurved: true,
                    color: primary,
                    barWidth: 4,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          primary.withOpacity(0.25),
                          primary.withOpacity(0.02),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  String _hourLabel(String key) {
    final clean = key.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.isEmpty) return key;
    return "${clean.padLeft(2, '0')}h";
  }

  String _dayLabel(String key) {
    const days = {
      "Mon": "Mon",
      "Tue": "Tue",
      "Wed": "Wed",
      "Thu": "Thu",
      "Fri": "Fri",
      "Sat": "Sat",
      "Sun": "Sun",
    };
    return days[key] ?? key;
  }

  String _monthLabel(String key) {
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

  Widget _chartsGrid(AnalyticsData data) {
    const dayOrder = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];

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

    final charts = [
      _barChartCard(data),
      _lineChartCard(
        title: "Total Hourly Consumption",
        data: data.hourlyTotals,
        labelBuilder: _hourLabel,
      ),
      _lineChartCard(
        title: "Total Weekly Consumption",
        data: data.dailyTotals,
        fixedOrder: dayOrder,
        labelBuilder: _dayLabel,
      ),
      _lineChartCard(
        title: "Monthly Consumption",
        data: data.monthlyTotals,
        fixedOrder: monthOrder,
        labelBuilder: _monthLabel,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 900;

        return GridView.builder(
          itemCount: charts.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isMobile ? 1 : 2,
            crossAxisSpacing: 26,
            mainAxisSpacing: 26,
            mainAxisExtent: 440,
          ),
          itemBuilder: (_, index) => charts[index],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: StreamBuilder<AnalyticsData>(
          stream: analyticsService.getAnalytics(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  "Erreur : ${snapshot.error}",
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            final data = snapshot.data ?? AnalyticsData.empty();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Analytics",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),
                  const SizedBox(height: 36),
                  _kpiGrid(data),
                  const SizedBox(height: 34),
                  _chartsGrid(data),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}