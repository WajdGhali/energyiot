import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart' as csv;
import 'package:file_saver/file_saver.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class MaintenanceOrderExportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  Future<List<Map<String, dynamic>>> getMaintenanceOrdersFromFirestoreByMonth({
    required int year,
    required int month,
  }) async {
    final snapshot = await _firestore.collection('maintenance_tasks').get();

    final List<Map<String, dynamic>> allOrders = [];
    final List<Map<String, dynamic>> monthOrders = [];

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final date = _extractDate(data) ?? DateTime.now();

      final order = _formatOrderData(
        id: doc.id,
        data: data,
        date: date,
      );

      allOrders.add(order);

      if (date.year == year && date.month == month) {
        monthOrders.add(order);
      }
    }

    final result = monthOrders.isNotEmpty ? monthOrders : allOrders;

    result.sort((a, b) {
      return (b['date'] as DateTime).compareTo(a['date'] as DateTime);
    });

    return result;
  }

  Future<List<Map<String, dynamic>>> getMaintenanceOrdersFromRealtimeByMonth({
    required int year,
    required int month,
  }) async {
    final event =
        await _database.ref('maintenance_tasks').once(DatabaseEventType.value);

    final value = event.snapshot.value;
    if (value == null) return [];

    final tasksMap = _toMap(value);

    final List<Map<String, dynamic>> allOrders = [];
    final List<Map<String, dynamic>> monthOrders = [];

    tasksMap.forEach((taskId, taskValue) {
      final data = _toMap(taskValue);
      final date = _extractDate(data) ?? DateTime.now();

      final order = _formatOrderData(
        id: taskId.toString(),
        data: data,
        date: date,
      );

      allOrders.add(order);

      if (date.year == year && date.month == month) {
        monthOrders.add(order);
      }
    });

    final result = monthOrders.isNotEmpty ? monthOrders : allOrders;

    result.sort((a, b) {
      return (b['date'] as DateTime).compareTo(a['date'] as DateTime);
    });

    return result;
  }

  Future<void> exportMaintenanceOrdersToCsv({
    required List<Map<String, dynamic>> orders,
    required int year,
    required int month,
    required String source,
  }) async {
    final rows = <List<dynamic>>[
      [
        'Date',
        'ID ordre',
        'Compteur',
        'Titre',
        'Description',
        'Technicien',
        'Priorité',
        'Statut',
      ],
      ...orders.map((order) {
        return [
          order['dateText'] ?? '',
          order['id'] ?? '',
          order['meterId'] ?? '',
          order['title'] ?? '',
          order['description'] ?? '',
          order['technician'] ?? '',
          order['priority'] ?? '',
          order['status'] ?? '',
        ];
      }),
    ];

    final csvString = const csv.ListToCsvConverter().convert(rows);
    final bytes = Uint8List.fromList(utf8.encode('\ufeff$csvString'));

    await FileSaver.instance.saveFile(
      name: '${_fileName(month, year)}_$source',
      bytes: bytes,
      ext: 'csv',
      mimeType: MimeType.other,
      customMimeType: 'text/csv',
    );
  }

  Future<void> exportMaintenanceOrdersToPdf({
    required List<Map<String, dynamic>> orders,
    required int year,
    required int month,
    required String source,
  }) async {
    final pdf = pw.Document();

    final completedOrders = orders.where((order) {
      return _isCompleted(order['status']?.toString() ?? '');
    }).length;

    final pendingOrders = orders.length - completedOrders;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) {
          return [
            pw.Text(
              'Rapport des ordres de maintenance',
              style: pw.TextStyle(
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text('Mois : ${_monthName(month)} $year'),
            pw.Text('Source : $source'),
            pw.SizedBox(height: 14),
            pw.Row(
              children: [
                _summaryBox('Total', orders.length.toString()),
                pw.SizedBox(width: 10),
                _summaryBox('Terminés', completedOrders.toString()),
                pw.SizedBox(width: 10),
                _summaryBox('En attente', pendingOrders.toString()),
              ],
            ),
            pw.SizedBox(height: 20),
            orders.isEmpty
                ? pw.Text('Aucun ordre de maintenance trouvé.')
                : pw.Table.fromTextArray(
                    headers: [
                      'Date',
                      'ID',
                      'Compteur',
                      'Titre',
                      'Technicien',
                      'Priorité',
                      'Statut',
                    ],
                    data: orders.map((order) {
                      return [
                        order['dateText']?.toString() ?? '',
                        order['id']?.toString() ?? '',
                        order['meterId']?.toString() ?? '',
                        order['title']?.toString() ?? '',
                        order['technician']?.toString() ?? '',
                        order['priority']?.toString() ?? '',
                        order['status']?.toString() ?? '',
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
      name: '${_fileName(month, year)}_$source',
      bytes: await pdf.save(),
      ext: 'pdf',
      mimeType: MimeType.pdf,
    );
  }

  Map<String, dynamic> _formatOrderData({
    required String id,
    required Map<String, dynamic> data,
    required DateTime date,
  }) {
    return {
      'id': id,
      'date': date,
      'dateText': _formatDate(date),
      'meterId': data['meterId'] ??
          data['meter_id'] ??
          data['compteurId'] ??
          data['compteur'] ??
          data['counterId'] ??
          '',
      'title': data['title'] ??
          data['taskTitle'] ??
          data['name'] ??
          data['titre'] ??
          'Ordre de maintenance',
      'description': data['description'] ??
          data['details'] ??
          data['message'] ??
          '',
      'technician': data['technician'] ??
          data['technicianName'] ??
          data['assignedTo'] ??
          data['technicianEmail'] ??
          data['assignedToName'] ??
          '',
      'priority': data['priority'] ??
          data['level'] ??
          data['priorite'] ??
          '',
      'status': data['status'] ??
          data['state'] ??
          data['statut'] ??
          '',
    };
  }

  DateTime? _extractDate(Map<String, dynamic> data) {
    final fields = [
      'createdAt',
      'created_at',
      'date',
      'dueDate',
      'due_date',
      'scheduledAt',
      'completedAt',
      'updatedAt',
      'timestamp',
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

  bool _isCompleted(String status) {
    final text = status.toLowerCase();

    return text.contains('termin') ||
        text.contains('completed') ||
        text.contains('done') ||
        text.contains('closed') ||
        text.contains('resolved') ||
        text.contains('résolu') ||
        text.contains('resolu');
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString();

    return '$day/$m/$y';
  }

  String _monthName(int month) {
    const months = [
      '',
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Décembre',
    ];

    if (month < 1 || month > 12) return 'Mois';
    return months[month];
  }

  String _fileName(int month, int year) {
    return 'ordres_maintenance_${_monthName(month).toLowerCase()}_$year';
  }

  pw.Widget _summaryBox(String title, String value) {
    return pw.Container(
      width: 120,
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
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}