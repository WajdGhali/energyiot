import 'package:firebase_database/firebase_database.dart';

class AnalyticsData {
  final double totalEnergyToday;
  final double averagePower;
  final double averageVoltage;
  final double averageCurrent;
  final double averagePf;

  final int activeMeters;
  final int totalMeters;

  final String topMeterId;
  final double topMeterEnergy;

  final Map<String, double> consumptionByMeter;
  final Map<String, double> hourlyTotals;
  final Map<String, double> dailyTotals;
  final Map<String, double> monthlyTotals;

  AnalyticsData({
    required this.totalEnergyToday,
    required this.averagePower,
    required this.averageVoltage,
    required this.averageCurrent,
    required this.averagePf,
    required this.activeMeters,
    required this.totalMeters,
    required this.topMeterId,
    required this.topMeterEnergy,
    required this.consumptionByMeter,
    required this.hourlyTotals,
    required this.dailyTotals,
    required this.monthlyTotals,
  });

  factory AnalyticsData.empty() {
    return AnalyticsData(
      totalEnergyToday: 0,
      averagePower: 0,
      averageVoltage: 0,
      averageCurrent: 0,
      averagePf: 0,
      activeMeters: 0,
      totalMeters: 0,
      topMeterId: "-",
      topMeterEnergy: 0,
      consumptionByMeter: {},
      hourlyTotals: {},
      dailyTotals: {},
      monthlyTotals: {},
    );
  }
}

class AnalyticsService {
  final DatabaseReference _metersRef = FirebaseDatabase.instance.ref("meters");

  Stream<AnalyticsData> getAnalytics() {
    return _metersRef.onValue.map((event) {
      final rawData = event.snapshot.value;

      if (rawData == null || rawData is! Map) {
        return AnalyticsData.empty();
      }

      final metersMap = Map<String, dynamic>.from(rawData);

      double energySum = 0;
      double powerSum = 0;
      double voltageSum = 0;
      double currentSum = 0;
      double pfSum = 0;

      int onlineCount = 0;
      int metersCount = 0;

      String bestMeterId = "-";
      double bestMeterEnergy = -1;

      final Map<String, double> byMeter = {};
      final Map<String, double> hourly = {};
      final Map<String, double> daily = {};
      final Map<String, double> monthly = {};

      for (final entry in metersMap.entries) {
        final meterId = entry.key.toString();

        if (entry.value == null || entry.value is! Map) continue;

        final meterData = Map<String, dynamic>.from(entry.value);

        final info = Map<String, dynamic>.from(meterData["info"] ?? {});
        final latest = Map<String, dynamic>.from(meterData["latest"] ?? {});
        final hourlyData = Map<String, dynamic>.from(meterData["hourly"] ?? {});
        final dailyData = Map<String, dynamic>.from(meterData["daily"] ?? {});
        final monthlyData =
            Map<String, dynamic>.from(meterData["monthly"] ?? {});

        final status = (info["status"] ?? "offline").toString().toLowerCase();

        final energyToday = _toDouble(latest["energy_today"]);
        final power = _toDouble(latest["power"]);
        final voltage = _toDouble(latest["voltage"]);
        final current = _toDouble(latest["current"]);
        final pf = _toDouble(latest["pf"]);

        metersCount++;

        energySum += energyToday;
        powerSum += power;
        voltageSum += voltage;
        currentSum += current;
        pfSum += pf;

        byMeter[meterId] = energyToday;

        if (status == "online") {
          onlineCount++;
        }

        if (energyToday > bestMeterEnergy) {
          bestMeterEnergy = energyToday;
          bestMeterId = meterId;
        }

        _mergeValues(hourly, hourlyData);
        _mergeValues(daily, dailyData);
        _mergeValues(monthly, monthlyData);
      }

      return AnalyticsData(
        totalEnergyToday: energySum,
        averagePower: metersCount == 0 ? 0 : powerSum / metersCount,
        averageVoltage: metersCount == 0 ? 0 : voltageSum / metersCount,
        averageCurrent: metersCount == 0 ? 0 : currentSum / metersCount,
        averagePf: metersCount == 0 ? 0 : pfSum / metersCount,
        activeMeters: onlineCount,
        totalMeters: metersCount,
        topMeterId: bestMeterId,
        topMeterEnergy: bestMeterEnergy < 0 ? 0 : bestMeterEnergy,
        consumptionByMeter: byMeter,
        hourlyTotals: hourly,
        dailyTotals: daily,
        monthlyTotals: monthly,
      );
    });
  }

  void _mergeValues(
    Map<String, double> target,
    Map<String, dynamic> source,
  ) {
    source.forEach((key, value) {
      final String k = key.toString();
      target[k] = (target[k] ?? 0) + _toDouble(value);
    });
  }

  static double _toDouble(dynamic value) {
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}