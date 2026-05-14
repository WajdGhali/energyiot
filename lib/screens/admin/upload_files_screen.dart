import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:energyiot/services/consumption_export_service.dart';
import 'package:energyiot/services/maintenance_order_export_service.dart';
import 'package:energyiot/services/analytics_export_service.dart';

class UploadFileScreen extends StatefulWidget {
  const UploadFileScreen({super.key});

  @override
  State<UploadFileScreen> createState() => _UploadFileScreenState();
}

class _UploadFileScreenState extends State<UploadFileScreen> {
  final TextEditingController fileNameController = TextEditingController();
  final TextEditingController fileUrlController = TextEditingController();
  final TextEditingController meterIdController = TextEditingController();

  final ConsumptionExportService consumptionExportService =
      ConsumptionExportService();

  final MaintenanceOrderExportService maintenanceExportService =
      MaintenanceOrderExportService();

  final AnalyticsExportService analyticsExportService =
      AnalyticsExportService();

  String selectedType = "pdf";
  String selectedCategory = "analytics";
  String filterType = "all";
  String statusMessage = "";

  bool exportLoading = false;

  static const Color primaryBlue = Color(0xFF2563EB);
  static const Color backgroundColor = Color(0xFFF8FAFC);
  static const Color darkText = Color(0xFF0F172A);
  static const Color softText = Color(0xFF64748B);

  Future<void> openGoogleDrive() async {
    final Uri url = Uri.parse("https://drive.google.com/drive/my-drive");

    if (!await launchUrl(url, webOnlyWindowName: "_blank")) {
      throw Exception("Could not open Google Drive");
    }
  }

  Future<void> openFile(String fileUrl) async {
    final Uri url = Uri.parse(fileUrl);

    if (!await launchUrl(url, webOnlyWindowName: "_blank")) {
      throw Exception("Could not open file");
    }
  }

  Future<void> addFileToFirestore() async {
    final fileName = fileNameController.text.trim();
    final fileUrl = fileUrlController.text.trim();
    final meterId = meterIdController.text.trim();

    if (fileName.isEmpty || fileUrl.isEmpty || meterId.isEmpty) {
      setState(() {
        statusMessage = "Please fill all fields";
      });
      return;
    }

    await FirebaseFirestore.instance.collection("uploaded_files").add({
      "fileName": fileName,
      "fileUrl": fileUrl,
      "type": selectedType,
      "category": selectedCategory,
      "meterId": meterId,
      "uploadedBy": "admin",
      "uploadedAt": Timestamp.now(),
    });

    fileNameController.clear();
    fileUrlController.clear();
    meterIdController.clear();

    setState(() {
      statusMessage = "File link added successfully";
    });
  }

  Future<void> deleteFile(String docId) async {
    await FirebaseFirestore.instance
        .collection("uploaded_files")
        .doc(docId)
        .delete();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("File removed successfully")),
    );
  }

  Future<void> exportAnalyticsPdf() async {
    setState(() => exportLoading = true);

    try {
      final analytics =
          await analyticsExportService.buildAnalyticsFromRealtimeDatabase();

      await analyticsExportService.exportAnalyticsToPdf(
        analytics: analytics,
      );

      setState(() {
        statusMessage = "Analytics PDF generated successfully";
      });
    } catch (e) {
      setState(() {
        statusMessage = "Error generating analytics PDF: $e";
      });
    }

    setState(() => exportLoading = false);
  }

  Future<void> exportAnalyticsCsv() async {
    setState(() => exportLoading = true);

    try {
      final analytics =
          await analyticsExportService.buildAnalyticsFromRealtimeDatabase();

      await analyticsExportService.exportAnalyticsToCsv(
        analytics: analytics,
      );

      setState(() {
        statusMessage = "Analytics CSV generated successfully";
      });
    } catch (e) {
      setState(() {
        statusMessage = "Error generating analytics CSV: $e";
      });
    }

    setState(() => exportLoading = false);
  }

  Future<void> exportMonthlyMaintenancePdf() async {
    setState(() => exportLoading = true);

    try {
      final now = DateTime.now();

      final orders =
          await maintenanceExportService.getMaintenanceOrdersFromFirestoreByMonth(
        year: now.year,
        month: now.month,
      );

      await maintenanceExportService.exportMaintenanceOrdersToPdf(
        orders: orders,
        year: now.year,
        month: now.month,
        source: "firestore",
      );

      setState(() {
        statusMessage = "Maintenance PDF generated successfully";
      });
    } catch (e) {
      setState(() {
        statusMessage = "Error generating maintenance PDF: $e";
      });
    }

    setState(() => exportLoading = false);
  }

  Future<void> exportMonthlyMaintenanceCsv() async {
    setState(() => exportLoading = true);

    try {
      final now = DateTime.now();

      final orders =
          await maintenanceExportService.getMaintenanceOrdersFromFirestoreByMonth(
        year: now.year,
        month: now.month,
      );

      await maintenanceExportService.exportMaintenanceOrdersToCsv(
        orders: orders,
        year: now.year,
        month: now.month,
        source: "firestore",
      );

      setState(() {
        statusMessage = "Maintenance CSV generated successfully";
      });
    } catch (e) {
      setState(() {
        statusMessage = "Error generating maintenance CSV: $e";
      });
    }

    setState(() => exportLoading = false);
  }

  Future<void> exportDailyConsumptionPdf() async {
    setState(() => exportLoading = true);

    try {
      final data =
          await consumptionExportService.getConsumptionFromRealtimeDatabase(
        ConsumptionPeriod.daily,
      );

      await consumptionExportService.exportConsumptionToPdf(
        data: data,
        period: ConsumptionPeriod.daily,
        source: "realtime_database",
      );

      setState(() {
        statusMessage = "Consumption PDF generated successfully";
      });
    } catch (e) {
      setState(() {
        statusMessage = "Error generating consumption PDF: $e";
      });
    }

    setState(() => exportLoading = false);
  }

  Future<void> exportDailyConsumptionCsv() async {
    setState(() => exportLoading = true);

    try {
      final data =
          await consumptionExportService.getConsumptionFromRealtimeDatabase(
        ConsumptionPeriod.daily,
      );

      await consumptionExportService.exportConsumptionToCsv(
        data: data,
        period: ConsumptionPeriod.daily,
        source: "realtime_database",
      );

      setState(() {
        statusMessage = "Consumption CSV generated successfully";
      });
    } catch (e) {
      setState(() {
        statusMessage = "Error generating consumption CSV: $e";
      });
    }

    setState(() => exportLoading = false);
  }

  IconData getIcon(String type) {
    switch (type.toLowerCase()) {
      case "pdf":
        return Icons.picture_as_pdf_rounded;
      case "csv":
        return Icons.grid_on_rounded;
      case "xlsx":
      case "xls":
        return Icons.table_chart_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Color getColor(String type) {
    switch (type.toLowerCase()) {
      case "pdf":
        return const Color(0xFFEF4444);
      case "csv":
        return const Color(0xFF22C55E);
      case "xlsx":
      case "xls":
        return const Color(0xFF2563EB);
      default:
        return Colors.grey;
    }
  }

  @override
  void dispose() {
    fileNameController.dispose();
    fileUrlController.dispose();
    meterIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final bool isMobile = width < 700;
    final bool isDesktop = width >= 1100;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 12 : 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildHeader(isMobile),
              const SizedBox(height: 16),
              buildStatsSection(isMobile),
              const SizedBox(height: 16),
              buildAddFileButton(),
              const SizedBox(height: 16),
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: buildAutomaticExportsSection(isMobile),
                    ),
                    const SizedBox(width: 22),
                    Expanded(
                      child: buildFilesSection(isMobile),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    buildAutomaticExportsSection(isMobile),
                    const SizedBox(height: 16),
                    buildFilesSection(isMobile),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildHeader(bool isMobile) {
    return Row(
      children: [
        Container(
          width: isMobile ? 46 : 52,
          height: isMobile ? 46 : 52,
          decoration: BoxDecoration(
            color: primaryBlue.withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.cloud_upload_rounded,
            color: primaryBlue,
            size: isMobile ? 26 : 30,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Upload & Download Files",
                style: TextStyle(
                  fontSize: isMobile ? 21 : 30,
                  fontWeight: FontWeight.w800,
                  color: darkText,
                ),
              ),
             
            ],
          ),
        ),
      ],
    );
  }

  Widget buildStatsSection(bool isMobile) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection("uploaded_files").snapshots(),
      builder: (context, snapshot) {
        int total = 0;
        int pdf = 0;
        int csv = 0;
        int excel = 0;

        if (snapshot.hasData) {
          final docs = snapshot.data!.docs;
          total = docs.length;

          for (final doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            final type = (data["type"] ?? "").toString().toLowerCase();

            if (type == "pdf") pdf++;
            if (type == "csv") csv++;
            if (type == "xlsx" || type == "xls") excel++;
          }
        }

        final cards = [
          buildStatCard(
            "Total Files",
            "$total",
            Icons.folder_rounded,
            const Color(0xFF2563EB),
          ),
          buildStatCard(
            "PDF Files",
            "$pdf",
            Icons.picture_as_pdf_rounded,
            const Color(0xFFEF4444),
          ),
          buildStatCard(
            "CSV Files",
            "$csv",
            Icons.grid_on_rounded,
            const Color(0xFF22C55E),
          ),
          buildStatCard(
            "Excel Files",
            "$excel",
            Icons.table_chart_rounded,
            const Color(0xFFF59E0B),
          ),
        ];

        return GridView.count(
          crossAxisCount: isMobile ? 2 : 4,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: isMobile ? 1.65 : 2.7,
          children: cards,
        );
      },
    );
  }

  Widget buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: color,
              size: 23,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: softText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildAddFileButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: showAddFileDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          "Add File",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  void showAddFileDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final width = MediaQuery.of(dialogContext).size.width;
        final bool isMobile = width < 700;

        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            "Add New File",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
          content: SizedBox(
            width: isMobile ? double.maxFinite : 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  buildModernField(
                    controller: fileNameController,
                    label: "File name",
                    hint: "report.pdf",
                    icon: Icons.insert_drive_file_rounded,
                  ),
                  const SizedBox(height: 14),
                  buildModernField(
                    controller: fileUrlController,
                    label: "Google Drive link",
                    hint: "Paste link here",
                    icon: Icons.link_rounded,
                  ),
                  const SizedBox(height: 14),
                  buildModernField(
                    controller: meterIdController,
                    label: "Meter ID",
                    hint: "CPT-001",
                    icon: Icons.electrical_services_rounded,
                  ),
                  const SizedBox(height: 14),
                  buildTypeDropdown(),
                  const SizedBox(height: 14),
                  buildCategoryDropdown(),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: openGoogleDrive,
                      icon: const Icon(Icons.folder_open_rounded),
                      label: const Text("Open Google Drive"),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryBlue,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: primaryBlue),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text("Cancel"),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                await addFileToFirestore();

                if (!mounted) return;

                if (statusMessage.toLowerCase().contains("successfully")) {
                  Navigator.pop(dialogContext);
                }
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text("Add"),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget buildAutomaticExportsSection(bool isMobile) {
    return buildPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildSectionTitle(
            title: "Automatic Exports",
            subtitle: "Generate PDF or CSV files directly from Firebase data.",
            icon: Icons.file_download_rounded,
            isMobile: isMobile,
          ),
          const SizedBox(height: 20),
          if (exportLoading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            GridView.count(
              crossAxisCount: isMobile ? 1 : 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: isMobile ? 4.2 : 3.8,
              children: [
                exportActionCard(
                  text: "Analytics PDF",
                  icon: Icons.picture_as_pdf_rounded,
                  color: const Color(0xFFEF4444),
                  onPressed: exportAnalyticsPdf,
                ),
                exportActionCard(
                  text: "Analytics CSV",
                  icon: Icons.grid_on_rounded,
                  color: const Color(0xFF22C55E),
                  onPressed: exportAnalyticsCsv,
                ),
                exportActionCard(
                  text: "Maintenance PDF",
                  icon: Icons.picture_as_pdf_rounded,
                  color: const Color(0xFFF97316),
                  onPressed: exportMonthlyMaintenancePdf,
                ),
                exportActionCard(
                  text: "Maintenance CSV",
                  icon: Icons.grid_on_rounded,
                  color: const Color(0xFF14B8A6),
                  onPressed: exportMonthlyMaintenanceCsv,
                ),
                exportActionCard(
                  text: "Consumption PDF",
                  icon: Icons.picture_as_pdf_rounded,
                  color: const Color(0xFFA855F7),
                  onPressed: exportDailyConsumptionPdf,
                ),
                exportActionCard(
                  text: "Consumption CSV",
                  icon: Icons.grid_on_rounded,
                  color: primaryBlue,
                  onPressed: exportDailyConsumptionCsv,
                ),
              ],
            ),
          if (statusMessage.isNotEmpty) ...[
            const SizedBox(height: 16),
            buildStatusMessage(),
          ],
        ],
      ),
    );
  }

  Widget exportActionCard({
    required String text,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: exportLoading ? null : onPressed,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.20)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: color,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildFilesSection(bool isMobile) {
    return buildPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildSectionTitle(
            title: "Uploaded Files",
            subtitle: "View, filter, open or delete saved files.",
            icon: Icons.folder_copy_rounded,
            isMobile: isMobile,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text(
                "Filter:",
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: filterType,
                    items: const [
                      DropdownMenuItem(value: "all", child: Text("All")),
                      DropdownMenuItem(value: "csv", child: Text("CSV")),
                      DropdownMenuItem(value: "xlsx", child: Text("Excel")),
                      DropdownMenuItem(value: "xls", child: Text("XLS")),
                      DropdownMenuItem(value: "pdf", child: Text("PDF")),
                    ],
                    onChanged: (value) {
                      setState(() {
                        filterType = value!;
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection("uploaded_files")
                .orderBy("uploadedAt", descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const SizedBox(
                  height: 180,
                  child: Center(child: Text("Error loading files")),
                );
              }

              if (!snapshot.hasData) {
                return const SizedBox(
                  height: 180,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final files = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;

                if (filterType == "all") return true;

                return (data["type"] ?? "").toString().toLowerCase() ==
                    filterType.toLowerCase();
              }).toList();

              if (files.isEmpty) {
                return SizedBox(
                  height: 220,
                  child: buildEmptyFiles(),
                );
              }

              return ListView.builder(
                itemCount: files.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  final file = files[index];
                  final data = file.data() as Map<String, dynamic>;

                  return buildFileCard(
                    fileId: file.id,
                    fileName: (data["fileName"] ?? "Unknown").toString(),
                    fileUrl: (data["fileUrl"] ?? "").toString(),
                    type: (data["type"] ?? "").toString(),
                    category: (data["category"] ?? "").toString(),
                    meterId: (data["meterId"] ?? "").toString(),
                    isMobile: isMobile,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget buildFileCard({
    required String fileId,
    required String fileName,
    required String fileUrl,
    required String type,
    required String category,
    required String meterId,
    required bool isMobile,
  }) {
    final color = getColor(type);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildFileMainInfo(fileName, type, color),
                const SizedBox(height: 12),
                buildFileDetails(type, category, meterId),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: buildFileActions(fileId, fileUrl),
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      buildFileIcon(type, color),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: darkText,
                              ),
                            ),
                            const SizedBox(height: 6),
                            buildFileDetails(type, category, meterId),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                buildFileActions(fileId, fileUrl),
              ],
            ),
    );
  }

  Widget buildFileMainInfo(String fileName, String type, Color color) {
    return Row(
      children: [
        buildFileIcon(type, color),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            fileName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: darkText,
            ),
          ),
        ),
      ],
    );
  }

  Widget buildFileIcon(String type, Color color) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(
        getIcon(type),
        color: color,
        size: 27,
      ),
    );
  }

  Widget buildFileDetails(String type, String category, String meterId) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        buildBadge(type.toUpperCase(), getColor(type)),
        buildBadge(category, const Color(0xFF6366F1)),
        buildBadge(meterId, const Color(0xFF0F172A)),
      ],
    );
  }

  Widget buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget buildFileActions(String fileId, String fileUrl) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: "Open / Download",
          onPressed: fileUrl.isEmpty ? null : () => openFile(fileUrl),
          icon: const Icon(Icons.open_in_new_rounded),
          color: primaryBlue,
        ),
        IconButton(
          tooltip: "Delete",
          onPressed: () => deleteFile(fileId),
          icon: const Icon(Icons.delete_rounded),
          color: const Color(0xFFEF4444),
        ),
      ],
    );
  }

  Widget buildModernField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: softText),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: primaryBlue,
            width: 2,
          ),
        ),
      ),
    );
  }

  Widget buildTypeDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedType,
      decoration: dropdownDecoration("File type"),
      items: const [
        DropdownMenuItem(value: "pdf", child: Text("PDF")),
        DropdownMenuItem(value: "csv", child: Text("CSV")),
        DropdownMenuItem(value: "xlsx", child: Text("Excel XLSX")),
        DropdownMenuItem(value: "xls", child: Text("Excel XLS")),
      ],
      onChanged: (value) {
        setState(() {
          selectedType = value!;
        });
      },
    );
  }

  Widget buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedCategory,
      decoration: dropdownDecoration("Category"),
      items: const [
        DropdownMenuItem(value: "analytics", child: Text("Analytics")),
        DropdownMenuItem(value: "consumption", child: Text("Consumption")),
        DropdownMenuItem(value: "report", child: Text("Report")),
        DropdownMenuItem(value: "maintenance", child: Text("Maintenance")),
      ],
      onChanged: (value) {
        setState(() {
          selectedCategory = value!;
        });
      },
    );
  }

  InputDecoration dropdownDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: primaryBlue,
          width: 2,
        ),
      ),
    );
  }

  Widget buildPanel({required Widget child}) {
    final width = MediaQuery.of(context).size.width;
    final bool isMobile = width < 700;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 14 : 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isMobile ? 18 : 26),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.045),
            blurRadius: isMobile ? 14 : 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget buildSectionTitle({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isMobile,
  }) {
    return Row(
      children: [
        Container(
          width: isMobile ? 42 : 44,
          height: isMobile ? 42 : 44,
          decoration: BoxDecoration(
            color: primaryBlue.withOpacity(0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: primaryBlue,
            size: isMobile ? 22 : 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: darkText,
                  fontSize: isMobile ? 17 : 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: isMobile ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: softText,
                  fontSize: isMobile ? 12 : 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget buildStatusMessage() {
    final bool success = statusMessage.toLowerCase().contains("successfully");

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: success
            ? const Color(0xFF22C55E).withOpacity(0.10)
            : const Color(0xFFEF4444).withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            success ? Icons.check_circle_rounded : Icons.error_rounded,
            color: success ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              statusMessage,
              style: TextStyle(
                color:
                    success ? const Color(0xFF166534) : const Color(0xFF991B1B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmptyFiles() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_off_rounded,
            size: 58,
            color: softText,
          ),
          SizedBox(height: 12),
          Text(
            "No files found",
            style: TextStyle(
              color: darkText,
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
          SizedBox(height: 5),
          Text(
            "Try changing the filter or add a new file.",
            style: TextStyle(color: softText),
          ),
        ],
      ),
    );
  }
}