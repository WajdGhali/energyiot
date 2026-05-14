import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';

class SyncService {
  final DatabaseReference realtimeMetersRef =
      FirebaseDatabase.instance.ref().child("meters");

  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  Future<void> syncMeters() async {
    final snapshot = await realtimeMetersRef.get();

    if (!snapshot.exists || snapshot.value == null) {
      return;
    }

    final data = Map<String, dynamic>.from(snapshot.value as Map);

    double globalDailyTotal = 0;
    double globalWeeklyTotal = 0;
    double globalMonthlyTotal = 0;
    double globalAveragePower = 0;

    int totalMeters = 0;
    int activeMeters = 0;
    int totalAlerts = 0;

    String topMeterId = "";
    double topMeterEnergy = 0;

    for (final entry in data.entries) {
      final String meterId = entry.key.toString();

      final Map<String, dynamic> meterData =
          Map<String, dynamic>.from(entry.value as Map);

      final Map<String, dynamic> latest =
          Map<String, dynamic>.from(meterData["latest"] ?? {});

      final Map<String, dynamic> daily =
          Map<String, dynamic>.from(meterData["daily"] ?? {});

      final Map<String, dynamic> monthly =
          Map<String, dynamic>.from(meterData["monthly"] ?? {});

      final Map<String, dynamic> alerts =
          Map<String, dynamic>.from(meterData["alerts"] ?? {});

      final Map<String, dynamic> info =
          Map<String, dynamic>.from(meterData["info"] ?? {});

      final Map<String, dynamic> state =
          Map<String, dynamic>.from(meterData["state"] ?? {});

      double energyToday =
          double.tryParse(latest["energy_today"].toString()) ?? 0;

      double power =
          double.tryParse(latest["power"].toString()) ?? 0;

      double weeklyTotal = 0;
      double monthlyTotal = 0;

      daily.forEach((key, value) {
        weeklyTotal += double.tryParse(value.toString()) ?? 0;
      });

      monthly.forEach((key, value) {
        monthlyTotal += double.tryParse(value.toString()) ?? 0;
      });

      int alertsCount = alerts.length;

      bool isActive = false;

      if (state["online"] == true ||
          state["status"] == "online" ||
          info["status"] == "online") {
        isActive = true;
      }

      totalMeters++;

      if (isActive) {
        activeMeters++;
      }

      totalAlerts += alertsCount;
      globalDailyTotal += energyToday;
      globalWeeklyTotal += weeklyTotal;
      globalMonthlyTotal += monthlyTotal;
      globalAveragePower += power;

      if (energyToday > topMeterEnergy) {
        topMeterEnergy = energyToday;
        topMeterId = meterId;
      }

      await firestore.collection("meters").doc(meterId).set({
        "meterId": meterId,

        "info": info,
        "latest": latest,
        "daily": daily,
        "monthly": monthly,
        "alerts": alerts,
        "state": state,

        "statistics": {
          "daily_consumption": energyToday,
          "weekly_consumption": weeklyTotal,
          "monthly_consumption": monthlyTotal,
          "current_power": power,
          "alerts_count": alertsCount,
          "is_active": isActive,
        },

        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    double averagePower =
        totalMeters == 0 ? 0 : globalAveragePower / totalMeters;

    await firestore.collection("analytics").doc("global").set({
      "total_meters": totalMeters,
      "active_meters": activeMeters,
      "inactive_meters": totalMeters - activeMeters,

      "total_alerts": totalAlerts,

      "total_daily_consumption": globalDailyTotal,
      "total_weekly_consumption": globalWeeklyTotal,
      "total_monthly_consumption": globalMonthlyTotal,

      "average_power": averagePower,

      "top_meter_id": topMeterId,
      "top_meter_energy_today": topMeterEnergy,

      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}