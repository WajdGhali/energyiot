import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart' as csv;
import 'package:file_saver/file_saver.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class AnalyticsExportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  Future<Map<String, dynamic>> buildAnalyticsFromRealtimeDatabase() async {
    final metersEvent =
        await _database.ref('meters').once(DatabaseEventType.value);

    final metersMap = _toMap(metersEvent.snapshot.value);

    return _buildAnalytics(
      source: 'realtime_database',
      metersMap: metersMap,
      alertsMap: {},
    );
  }

  Future<Map<String, dynamic>> buildAnalyticsFromFirestore() async {
    final metersSnapshot = await _firestore.collection('meters').get();
    final alertsSnapshot = await _firestore.collection('alerts').get();

    final Map<String, dynamic> metersMap = {};
    final Map<String, dynamic> alertsMap = {};

    for (final doc in metersSnapshot.docs) {
      metersMap[doc.id] = doc.data();
    }

    for (final doc in alertsSnapshot.docs) {
      alertsMap[doc.id] = doc.data();
    }

    return _buildAnalytics(
      source: 'firestore',
      metersMap: metersMap,
      alertsMap: alertsMap,
    );
  }

  Map<String, dynamic> _buildAnalytics({
    required String source,
    required Map<String, dynamic> metersMap,
    required Map<String, dynamic> alertsMap,
  }) {
    final List<Map<String, dynamic>> alerts = [];
    final Map<String, double> hourlyTotals = {};
    final Map<String, double> regionConsumption = {};
    final Map<String, int> regionMeters = {};

    double totalConsumptionToday = 0;
    int totalMeters = 0;

    metersMap.forEach((meterId, meterValue) {
      final meterData = _toMap(meterValue);
      if (meterData.isEmpty) return;

      totalMeters++;

      final info = _toMap(meterData['info']);
      final latest = _toMap(meterData['latest']);
      final hourly = _toMap(meterData['hourly']);

      final region = (info['region'] ??
              meterData['region'] ??
              meterData['ville'] ??
              meterData['city'] ??
              'Non définie')
          .toString();

      final energyToday = _toDouble(
        latest['energy_today'] ??
            latest['energyToday'] ??
            meterData['energy_today'] ??
            meterData['energyToday'] ??
            meterData['consumption'] ??
            0,
      );

      totalConsumptionToday += energyToday;

      regionConsumption[region] =
          (regionConsumption[region] ?? 0) + energyToday;

      regionMeters[region] = (regionMeters[region] ?? 0) + 1;

      hourly.forEach((hour, value) {
        final formattedHour = _formatHour(hour);
        hourlyTotals[formattedHour] =
            (hourlyTotals[formattedHour] ?? 0) + _toDouble(value);
      });

      final nestedAlerts = _toMap(meterData['alerts']);

      nestedAlerts.forEach((alertId, alertValue) {
        alerts.add(
          _formatAlertData(
            id: alertId.toString(),
            data: _toMap(alertValue),
            sourceMeterId: meterId.toString(),
          ),
        );
      });
    });

    alertsMap.forEach((alertId, alertValue) {
      alerts.add(
        _formatAlertData(
          id: alertId.toString(),
          data: _toMap(alertValue),
        ),
      );
    });

    alerts.sort((a, b) {
      final dateA =
          (a['date'] as DateTime?) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final dateB =
          (b['date'] as DateTime?) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return dateB.compareTo(dateA);
    });

    final peakHoursEntries = hourlyTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final regions = regionConsumption.entries.map((entry) {
      final region = entry.key;
      final total = entry.value;
      final count = regionMeters[region] ?? 0;

      return {
        'region': region,
        'metersCount': count,
        'totalConsumption': total,
        'averageConsumption': count == 0 ? 0 : total / count,
      };
    }).toList();

    regions.sort((a, b) {
      return _toDouble(b['totalConsumption'])
          .compareTo(_toDouble(a['totalConsumption']));
    });

    return {
      'source': source,
      'totalMeters': totalMeters,
      'totalConsumptionToday': totalConsumptionToday,
      'totalAlerts': alerts.length,
      'criticalAlerts': alerts.where((alert) {
        return _isCritical(alert['severity']?.toString() ?? '') ||
            _isCritical(alert['type']?.toString() ?? '');
      }).length,
      'openAlerts': alerts.where((alert) {
        return _isOpen(alert['status']?.toString() ?? '');
      }).length,
      'resolvedAlerts': alerts.where((alert) {
        return _isResolved(alert['status']?.toString() ?? '');
      }).length,
      'alerts': alerts,
      'peakHours': peakHoursEntries.take(5).map((entry) {
        return {
          'hour': entry.key,
          'consumption': entry.value,
        };
      }).toList(),
      'regions': regions,
    };
  }

  Future<void> exportAnalyticsToCsv({
    required Map<String, dynamic> analytics,
  }) async {
    final source = analytics['source']?.toString() ?? 'firebase';

    final alerts = List<Map<String, dynamic>>.from(analytics['alerts'] ?? []);
    final peakHours =
        List<Map<String, dynamic>>.from(analytics['peakHours'] ?? []);
    final regions = List<Map<String, dynamic>>.from(analytics['regions'] ?? []);

    final rows = <List<dynamic>>[];

    rows.add(['RAPPORT DES ANALYSES']);
    rows.add(['Source', source]);
    rows.add(['Date génération', _formatDate(DateTime.now())]);
    rows.add([]);

    rows.add(['CONSOMMATION TOTALE']);
    rows.add(['Nombre de compteurs', analytics['totalMeters'] ?? 0]);
    rows.add([
      'Consommation totale aujourd’hui kWh',
      analytics['totalConsumptionToday'] ?? 0,
    ]);
    rows.add([]);

    rows.add(['ALERTES']);
    rows.add(['Total alertes', analytics['totalAlerts'] ?? 0]);
    rows.add(['Alertes critiques', analytics['criticalAlerts'] ?? 0]);
    rows.add(['Alertes ouvertes', analytics['openAlerts'] ?? 0]);
    rows.add(['Alertes résolues', analytics['resolvedAlerts'] ?? 0]);
    rows.add([]);

    rows.add([
      'Date',
      'ID',
      'Compteur',
      'Titre',
      'Type',
      'Sévérité',
      'Statut',
    ]);

    for (final alert in alerts) {
      rows.add([
        alert['dateText'] ?? '',
        alert['id'] ?? '',
        alert['meterId'] ?? '',
        alert['title'] ?? '',
        alert['type'] ?? '',
        alert['severity'] ?? '',
        alert['status'] ?? '',
      ]);
    }

    rows.add([]);
    rows.add(['PEAK HOURS']);
    rows.add(['Heure', 'Consommation kWh']);

    for (final item in peakHours) {
      rows.add([
        item['hour'] ?? '',
        _toDouble(item['consumption']).toStringAsFixed(2),
      ]);
    }

    rows.add([]);
    rows.add(['CONSOMMATION PAR RÉGION']);
    rows.add([
      'Région',
      'Nombre compteurs',
      'Consommation totale kWh',
      'Moyenne kWh',
    ]);

    for (final region in regions) {
      rows.add([
        region['region'] ?? '',
        region['metersCount'] ?? '',
        _toDouble(region['totalConsumption']).toStringAsFixed(2),
        _toDouble(region['averageConsumption']).toStringAsFixed(2),
      ]);
    }

    final csvString = const csv.ListToCsvConverter().convert(rows);
    final bytes = Uint8List.fromList(utf8.encode('\ufeff$csvString'));

    await FileSaver.instance.saveFile(
      name: 'rapport_analyses_$source',
      bytes: bytes,
      ext: 'csv',
      mimeType: MimeType.other,
      customMimeType: 'text/csv',
    );
  }

  Future<void> exportAnalyticsToPdf({
    required Map<String, dynamic> analytics,
  }) async {
    final pdf = pw.Document();

    final source = analytics['source']?.toString() ?? 'firebase';
    final alerts = List<Map<String, dynamic>>.from(analytics['alerts'] ?? []);
    final peakHours =
        List<Map<String, dynamic>>.from(analytics['peakHours'] ?? []);
    final regions = List<Map<String, dynamic>>.from(analytics['regions'] ?? []);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) {
          return [
            pw.Text(
              'Rapport des analyses énergétiques',
              style: pw.TextStyle(
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text('Source : $source'),
            pw.Text('Date génération : ${_formatDate(DateTime.now())}'),
            pw.SizedBox(height: 18),
            pw.Row(
              children: [
                _summaryBox('Compteurs', '${analytics['totalMeters'] ?? 0}'),
                pw.SizedBox(width: 10),
                _summaryBox(
                  'Consommation',
                  '${_toDouble(analytics['totalConsumptionToday']).toStringAsFixed(2)} kWh',
                ),
                pw.SizedBox(width: 10),
                _summaryBox('Alertes', '${analytics['totalAlerts'] ?? 0}'),
                pw.SizedBox(width: 10),
                _summaryBox(
                  'Critiques',
                  '${analytics['criticalAlerts'] ?? 0}',
                ),
              ],
            ),
            pw.SizedBox(height: 24),
            pw.Text(
              '1. Alertes',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            _table(
              headers: [
                'Date',
                'ID',
                'Compteur',
                'Titre',
                'Type',
                'Sévérité',
                'Statut',
              ],
              data: alerts.map((alert) {
                return [
                  alert['dateText']?.toString() ?? '',
                  alert['id']?.toString() ?? '',
                  alert['meterId']?.toString() ?? '',
                  alert['title']?.toString() ?? '',
                  alert['type']?.toString() ?? '',
                  alert['severity']?.toString() ?? '',
                  alert['status']?.toString() ?? '',
                ];
              }).toList(),
            ),
            pw.SizedBox(height: 24),
            pw.Text(
              '2. Heures de pointe',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            _table(
              headers: ['Heure', 'Consommation kWh'],
              data: peakHours.map((item) {
                return [
                  item['hour']?.toString() ?? '',
                  _toDouble(item['consumption']).toStringAsFixed(2),
                ];
              }).toList(),
            ),
            pw.SizedBox(height: 24),
            pw.Text(
              '3. Consommation par région',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            _table(
              headers: [
                'Région',
                'Compteurs',
                'Consommation totale kWh',
                'Moyenne kWh',
              ],
              data: regions.map((region) {
                return [
                  region['region']?.toString() ?? '',
                  region['metersCount']?.toString() ?? '',
                  _toDouble(region['totalConsumption']).toStringAsFixed(2),
                  _toDouble(region['averageConsumption']).toStringAsFixed(2),
                ];
              }).toList(),
            ),
          ];
        },
      ),
    );

    await FileSaver.instance.saveFile(
      name: 'rapport_analyses_$source',
      bytes: await pdf.save(),
      ext: 'pdf',
      mimeType: MimeType.pdf,
    );
  }

  Map<String, dynamic> _formatAlertData({
    required String id,
    required Map<String, dynamic> data,
    String? sourceMeterId,
  }) {
    final date = _extractDate(data);

    return {
      'id': id,
      'date': date,
      'dateText': date == null ? '' : _formatDate(date),
      'meterId': data['meterId'] ??
          data['meter_id'] ??
          data['compteurId'] ??
          data['compteur'] ??
          sourceMeterId ??
          '',
      'title': data['title'] ??
          data['message'] ??
          data['description'] ??
          'Alerte',
      'type': data['type'] ?? data['alertType'] ?? '',
      'severity': data['severity'] ?? data['level'] ?? data['priority'] ?? '',
      'status': data['status'] ??
          data['state'] ??
          data['etat'] ??
          _statusFromBoolean(data),
    };
  }

  String _statusFromBoolean(Map<String, dynamic> data) {
    if (data['resolved'] == true || data['isResolved'] == true) {
      return 'Résolue';
    }

    if (data['resolved'] == false || data['isResolved'] == false) {
      return 'Ouverte';
    }

    return '';
  }

  DateTime? _extractDate(Map<String, dynamic> data) {
    final fields = [
      'createdAt',
      'created_at',
      'date',
      'timestamp',
      'time',
      'updatedAt',
    ];

    for (final field in fields) {
      final value = data[field];

      if (value == null) continue;

      if (value is Timestamp) return value.toDate();

      if (value is DateTime) return value;

      if (value is int) {
        if (value > 1000000000000) {
          return DateTime.fromMillisecondsSinceEpoch(value);
        }
        return DateTime.fromMillisecondsSinceEpoch(value * 1000);
      }

      if (value is double) {
        final intValue = value.toInt();

        if (intValue > 1000000000000) {
          return DateTime.fromMillisecondsSinceEpoch(intValue);
        }
        return DateTime.fromMillisecondsSinceEpoch(intValue * 1000);
      }

      if (value is String) {
        final parsed = DateTime.tryParse(value);
        if (parsed != null) return parsed;
      }
    }

    return null;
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

  String _formatHour(dynamic hour) {
    final value = hour.toString();

    if (value.contains(':')) return value;

    final number = int.tryParse(value);
    if (number == null) return value;

    return '${number.toString().padLeft(2, '0')}:00';
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    return '$day/$month/$year';
  }

  bool _isCritical(String value) {
    final text = value.toLowerCase();

    return text.contains('critical') ||
        text.contains('critique') ||
        text.contains('danger') ||
        text.contains('high') ||
        text.contains('haute');
  }

  bool _isOpen(String value) {
    final text = value.toLowerCase();

    return text.contains('open') ||
        text.contains('ouverte') ||
        text.contains('pending') ||
        text.contains('en attente') ||
        text.contains('non résolue') ||
        text.contains('non resolue');
  }

  bool _isResolved(String value) {
    final text = value.toLowerCase();

    return text.contains('resolved') ||
        text.contains('résolue') ||
        text.contains('resolue') ||
        text.contains('closed') ||
        text.contains('terminée') ||
        text.contains('terminee') ||
        text.contains('done');
  }

  pw.Widget _summaryBox(String title, String value) {
    return pw.Container(
      width: 150,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey500),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _table({
    required List<String> headers,
    required List<List<String>> data,
  }) {
    if (data.isEmpty) {
      return pw.Text('Aucune donnée disponible');
    }

    return pw.Table.fromTextArray(
      headers: headers,
      data: data,
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColors.blueGrey800,
      ),
      cellStyle: const pw.TextStyle(fontSize: 9),
      border: pw.TableBorder.all(color: PdfColors.grey400),
      cellAlignment: pw.Alignment.centerLeft,
    );
  }
}