import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart' as csv;
import 'package:file_saver/file_saver.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum ConsumptionPeriod {
  daily,
  weekly,
  monthly,
  yearly,
}

class ConsumptionExportService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<Map<String, dynamic>>> getConsumptionFromRealtimeDatabase(
    ConsumptionPeriod period,
  ) async {
    final event = await _database.ref('meters').once(DatabaseEventType.value);
    final value = event.snapshot.value;

    if (value == null) return [];

    final metersMap = _toMap(value);
    final List<Map<String, dynamic>> result = [];

    metersMap.forEach((meterId, meterValue) {
      final meterData = _toMap(meterValue);
      final info = _toMap(meterData['info']);
      final latest = _toMap(meterData['latest']);

      final region = info['region']?.toString() ?? '';
      final address = info['address']?.toString() ?? '';

      if (period == ConsumptionPeriod.daily) {
        result.add({
          'meterId': meterId.toString(),
          'region': region,
          'address': address,
          'period': 'Aujourd’hui',
          'consumption': latest['energy_today'] ??
              latest['energyToday'] ??
              meterData['energy_today'] ??
              0,
        });
      }

      if (period == ConsumptionPeriod.weekly) {
        final daily = _toMap(meterData['daily']);

        daily.forEach((day, value) {
          result.add({
            'meterId': meterId.toString(),
            'region': region,
            'address': address,
            'period': day.toString(),
            'consumption': value,
          });
        });
      }

      if (period == ConsumptionPeriod.monthly) {
        final monthly = _toMap(meterData['monthly']);

        monthly.forEach((month, value) {
          result.add({
            'meterId': meterId.toString(),
            'region': region,
            'address': address,
            'period': month.toString(),
            'consumption': value,
          });
        });
      }

      if (period == ConsumptionPeriod.yearly) {
        final yearly = _toMap(meterData['yearly']);

        yearly.forEach((year, value) {
          result.add({
            'meterId': meterId.toString(),
            'region': region,
            'address': address,
            'period': year.toString(),
            'consumption': value,
          });
        });
      }
    });

    return result;
  }

  Future<List<Map<String, dynamic>>> getConsumptionFromFirestore(
    ConsumptionPeriod period,
  ) async {
    final snapshot = await _firestore.collection('meters').get();
    final List<Map<String, dynamic>> result = [];

    for (final doc in snapshot.docs) {
      final meterData = doc.data();
      final info = _toMap(meterData['info']);
      final latest = _toMap(meterData['latest']);

      final region = info['region']?.toString() ?? '';
      final address = info['address']?.toString() ?? '';

      if (period == ConsumptionPeriod.daily) {
        result.add({
          'meterId': doc.id,
          'region': region,
          'address': address,
          'period': 'Aujourd’hui',
          'consumption': latest['energy_today'] ??
              latest['energyToday'] ??
              meterData['energy_today'] ??
              0,
        });
      }

      if (period == ConsumptionPeriod.weekly) {
        final daily = _toMap(meterData['daily']);

        daily.forEach((day, value) {
          result.add({
            'meterId': doc.id,
            'region': region,
            'address': address,
            'period': day.toString(),
            'consumption': value,
          });
        });
      }

      if (period == ConsumptionPeriod.monthly) {
        final monthly = _toMap(meterData['monthly']);

        monthly.forEach((month, value) {
          result.add({
            'meterId': doc.id,
            'region': region,
            'address': address,
            'period': month.toString(),
            'consumption': value,
          });
        });
      }

      if (period == ConsumptionPeriod.yearly) {
        final yearly = _toMap(meterData['yearly']);

        yearly.forEach((year, value) {
          result.add({
            'meterId': doc.id,
            'region': region,
            'address': address,
            'period': year.toString(),
            'consumption': value,
          });
        });
      }
    }

    return result;
  }

  Future<void> exportConsumptionToCsv({
    required List<Map<String, dynamic>> data,
    required ConsumptionPeriod period,
    required String source,
  }) async {
    final rows = <List<dynamic>>[
      ['Compteur', 'Région', 'Adresse', 'Période', 'Consommation kWh'],
      ...data.map((item) {
        return [
          item['meterId'] ?? '',
          item['region'] ?? '',
          item['address'] ?? '',
          item['period'] ?? '',
          item['consumption'] ?? '',
        ];
      }),
    ];

    final csvString = const csv.ListToCsvConverter().convert(rows);

    final bytes = Uint8List.fromList(utf8.encode('\ufeff$csvString'));

    await FileSaver.instance.saveFile(
      name: '${_fileName(period)}_$source',
      bytes: bytes,
      ext: 'csv',
      mimeType: MimeType.other,
      customMimeType: 'text/csv',
    );
  }

  Future<void> exportConsumptionToPdf({
    required List<Map<String, dynamic>> data,
    required ConsumptionPeriod period,
    required String source,
  }) async {
    final pdf = pw.Document();

    final total = data.fold<double>(0, (sum, item) {
      return sum + _toDouble(item['consumption']);
    });

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) {
          return [
            pw.Text(
              _title(period),
              style: pw.TextStyle(
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text('Source : $source'),
            pw.Text('Consommation totale : ${total.toStringAsFixed(2)} kWh'),
            pw.Text('Nombre de lignes : ${data.length}'),
            pw.SizedBox(height: 20),
            pw.Table.fromTextArray(
              headers: [
                'Compteur',
                'Région',
                'Adresse',
                'Période',
                'Consommation kWh',
              ],
              data: data.map((item) {
                return [
                  item['meterId']?.toString() ?? '',
                  item['region']?.toString() ?? '',
                  item['address']?.toString() ?? '',
                  item['period']?.toString() ?? '',
                  item['consumption']?.toString() ?? '',
                ];
              }).toList(),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.blueGrey800,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              border: pw.TableBorder.all(color: PdfColors.grey400),
            ),
          ];
        },
      ),
    );

    await FileSaver.instance.saveFile(
      name: '${_fileName(period)}_$source',
      bytes: await pdf.save(),
      ext: 'pdf',
      mimeType: MimeType.pdf,
    );
  }

  Map<String, dynamic> _toMap(dynamic value) {
    if (value == null) return {};
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return {};
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? 0;
  }

  String _title(ConsumptionPeriod period) {
    switch (period) {
      case ConsumptionPeriod.daily:
        return 'Rapport de consommation journalière';
      case ConsumptionPeriod.weekly:
        return 'Rapport de consommation hebdomadaire';
      case ConsumptionPeriod.monthly:
        return 'Rapport de consommation mensuelle';
      case ConsumptionPeriod.yearly:
        return 'Rapport de consommation annuelle';
    }
  }

  String _fileName(ConsumptionPeriod period) {
    switch (period) {
      case ConsumptionPeriod.daily:
        return 'consommation_journaliere';
      case ConsumptionPeriod.weekly:
        return 'consommation_hebdomadaire';
      case ConsumptionPeriod.monthly:
        return 'consommation_mensuelle';
      case ConsumptionPeriod.yearly:
        return 'consommation_annuelle';
    }
  }
}