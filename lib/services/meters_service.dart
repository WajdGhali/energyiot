import 'package:firebase_database/firebase_database.dart';
import 'package:energyiot/models/meter.dart';

class MetersService {
  final DatabaseReference _metersRef =
      FirebaseDatabase.instance.ref("meters");

  Stream<List<Meter>> getMeters() {
    return _metersRef.onValue.map((event) {
      final data = event.snapshot.value;

      if (data == null || data is! Map) {
        return <Meter>[];
      }

      final metersMap = Map<String, dynamic>.from(data);

      return metersMap.entries.map((entry) {
        final meterId = entry.key.toString();
        final meterData = Map<String, dynamic>.from(entry.value);
        final info = Map<String, dynamic>.from(meterData["info"] ?? {});

        return Meter.fromMap(meterId, info);
      }).toList();
    });
  }

  Future<void> addMeter(Meter meter) async {
    await _metersRef.child(meter.id).set({
      "info": {
        "region": meter.region,
        "address": meter.address,
        "latitude": meter.latitude,
        "longitude": meter.longitude,
        "status": meter.status,
        "installed_at": DateTime.now().toIso8601String(),
      },
      "latest": {
        "voltage": 0,
        "current": 0,
        "power": 0,
        "energy_today": 0,
        "frequency": 0,
        "power_factor": 0,
        "timestamp": DateTime.now().millisecondsSinceEpoch,
      },
      "hourly": {
        "00": 0,
        "04": 0,
        "08": 0,
        "12": 0,
        "16": 0,
        "20": 0,
        "24": 0,
      },
      "daily": {
        "Mon": 0,
        "Tue": 0,
        "Wed": 0,
        "Thu": 0,
        "Fri": 0,
        "Sat": 0,
        "Sun": 0,
      },
      "monthly": {
        "01": 0,
        "02": 0,
        "03": 0,
        "04": 0,
        "05": 0,
        "06": 0,
        "07": 0,
        "08": 0,
        "09": 0,
        "10": 0,
        "11": 0,
        "12": 0,
      },
    });
  }

  Future<void> deleteMeter(String meterId) async {
    await _metersRef.child(meterId).remove();
  }
}