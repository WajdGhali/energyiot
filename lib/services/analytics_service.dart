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
      monthlyTotals: _emptyMonths(),
    );
  }

  static Map<String, double> _emptyMonths() {
    return {
      "Janvier": 0,
      "Février": 0,
      "Mars": 0,
      "Avril": 0,
      "Mai": 0,
      "Juin": 0,
      "Juillet": 0,
      "Août": 0,
      "Septembre": 0,
      "Octobre": 0,
      "Novembre": 0,
      "Décembre": 0,
    };
  }
}

class AnalyticsService {
  final DatabaseReference _metersRef = FirebaseDatabase.instance.ref("meters");

  Stream<AnalyticsData> getAnalytics() {
    return _metersRef.onValue.map((event) {
      final rawData = event.snapshot.value;

      if (rawData == null) {
        return AnalyticsData.empty();
      }

      final metersMap = _toMap(rawData);

      if (metersMap.isEmpty) {
        return AnalyticsData.empty();
      }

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
      final Map<String, double> monthly = _emptyMonths();

      for (final entry in metersMap.entries) {
        final meterId = entry.key.toString();
        final meterData = _toMap(entry.value);

        if (meterData.isEmpty) continue;

        final info = _toMap(meterData["info"]);
        final latest = _toMap(meterData["latest"]);
        final hourlyData = _toMap(meterData["hourly"]);
        final dailyData = _toMap(meterData["daily"]);
        final monthlyData = _toMap(meterData["monthly"]);

        final status = (info["status"] ?? "offline").toString().toLowerCase();

        final energyToday = _toDouble(
          latest["energy_today"] ??
              latest["energyToday"] ??
              meterData["energy_today"] ??
              meterData["energyToday"],
        );

        final power = _toDouble(latest["power"]);
        final voltage = _toDouble(latest["voltage"]);
        final current = _toDouble(latest["current"]);

        final pf = _toDouble(
          latest["power_factor"] ??
              latest["powerFactor"] ??
              latest["pf"] ??
              latest["cosphi"],
        );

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
        _mergeMonthlyValues(monthly, monthlyData);
      }

      final sortedHourly = _sortByNumericKey(hourly);
      final sortedDaily = _sortByDateOrText(daily);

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
        hourlyTotals: sortedHourly,
        dailyTotals: sortedDaily,
        monthlyTotals: monthly,
      );
    });
  }

  static Map<String, dynamic> _toMap(dynamic value) {
    if (value == null) return {};

    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return value.map(
        (key, val) => MapEntry(key.toString(), val),
      );
    }

    return {};
  }

  static void _mergeValues(
    Map<String, double> target,
    Map<String, dynamic> source,
  ) {
    source.forEach((key, value) {
      final String k = key.toString();
      target[k] = (target[k] ?? 0) + _toDouble(value);
    });
  }

  static void _mergeMonthlyValues(
    Map<String, double> target,
    Map<String, dynamic> source,
  ) {
    for (int month = 1; month <= 12; month++) {
      final monthName = _monthName(month);
      final value = _getMonthlyValue(source, month);
      target[monthName] = (target[monthName] ?? 0) + value;
    }
  }

  static double _getMonthlyValue(Map<String, dynamic> monthly, int month) {
    final monthName = _monthName(month);

    final possibleKeys = [
      month.toString(),
      month.toString().padLeft(2, "0"),
      "M$month",
      "M${month.toString().padLeft(2, "0")}",
      monthName,
      monthName.toLowerCase(),
      monthName.toUpperCase(),
    ];

    for (final key in possibleKeys) {
      if (monthly.containsKey(key)) {
        return _toDouble(monthly[key]);
      }
    }

    return 0;
  }

  static Map<String, double> _sortByNumericKey(Map<String, double> map) {
    final entries = map.entries.toList();

    entries.sort((a, b) {
      final aNumber = int.tryParse(a.key.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      final bNumber = int.tryParse(b.key.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      return aNumber.compareTo(bNumber);
    });

    return {
      for (final entry in entries) entry.key: entry.value,
    };
  }

  static Map<String, double> _sortByDateOrText(Map<String, double> map) {
    final entries = map.entries.toList();

    entries.sort((a, b) => a.key.compareTo(b.key));

    return {
      for (final entry in entries) entry.key: entry.value,
    };
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();

    return double.tryParse(
          value.toString().replaceAll(",", "."),
        ) ??
        0;
  }

  static Map<String, double> _emptyMonths() {
    return {
      "Janvier": 0,
      "Février": 0,
      "Mars": 0,
      "Avril": 0,
      "Mai": 0,
      "Juin": 0,
      "Juillet": 0,
      "Août": 0,
      "Septembre": 0,
      "Octobre": 0,
      "Novembre": 0,
      "Décembre": 0,
    };
  }

  static String _monthName(int month) {
    const months = [
      "",
      "Janvier",
      "Février",
      "Mars",
      "Avril",
      "Mai",
      "Juin",
      "Juillet",
      "Août",
      "Septembre",
      "Octobre",
      "Novembre",
      "Décembre",
    ];

    if (month < 1 || month > 12) return "Mois";
    return months[month];
  }
}