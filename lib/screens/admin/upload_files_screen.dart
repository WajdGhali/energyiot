import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class UploadFileScreen extends StatefulWidget {
  const UploadFileScreen({super.key});

  @override
  State<UploadFileScreen> createState() => _UploadFileScreenState();
}

class _UploadFileScreenState extends State<UploadFileScreen> {
  final TextEditingController fileNameController = TextEditingController();
  final TextEditingController fileUrlController = TextEditingController();
  final TextEditingController meterIdController = TextEditingController();

  String selectedType = "pdf";
  String selectedCategory = "analytics";
  String filterType = "all";
  String statusMessage = "";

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

  IconData getIcon(String type) {
    switch (type.toLowerCase()) {
      case "pdf":
        return Icons.picture_as_pdf;
      case "csv":
        return Icons.grid_on;
      case "xlsx":
      case "xls":
        return Icons.table_chart;
      default:
        return Icons.insert_drive_file;
    }
  }

  Color getColor(String type) {
    switch (type.toLowerCase()) {
      case "pdf":
        return Colors.red;
      case "csv":
        return Colors.green;
      case "xlsx":
      case "xls":
        return Colors.blue;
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
    const Color primaryBlue = Color(0xFF3498DB);

    final width = MediaQuery.of(context).size.width;
    final bool isMobile = width < 700;
    final bool isDesktop = width >= 1100;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Upload & Download Files",
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            isDesktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 4,
                        child: buildUploadForm(primaryBlue, isMobile),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 5,
                        child: buildFilesSection(isMobile),
                      ),
                    ],
                  )
                : Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          buildUploadForm(primaryBlue, isMobile),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 500,
                            child: buildFilesSection(isMobile),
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

  Widget buildUploadForm(Color primaryBlue, bool isMobile) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 14 : 20),
        child: Column(
          children: [
            isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        "Step 1: Open Google Drive and upload your file",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: openGoogleDrive,
                        icon: const Icon(Icons.folder_open),
                        label: const Text("Select File"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      const Expanded(
                        child: Text(
                          "Step 1: Open Google Drive and upload your file",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: openGoogleDrive,
                        icon: const Icon(Icons.folder_open),
                        label: const Text("Select File"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),

            const SizedBox(height: 20),

            TextField(
              controller: fileNameController,
              decoration: const InputDecoration(
                labelText: "File name",
                hintText: "example: consumption_april.xlsx",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: fileUrlController,
              decoration: const InputDecoration(
                labelText: "Google Drive file link",
                hintText: "Paste Google Drive link here",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: meterIdController,
              decoration: const InputDecoration(
                labelText: "Meter ID",
                hintText: "example: CPT-001",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            isMobile
                ? Column(
                    children: [
                      buildTypeDropdown(),
                      const SizedBox(height: 12),
                      buildCategoryDropdown(),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: buildTypeDropdown()),
                      const SizedBox(width: 12),
                      Expanded(child: buildCategoryDropdown()),
                    ],
                  ),

            const SizedBox(height: 16),

            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: addFileToFirestore,
                icon: const Icon(Icons.add),
                label: const Text("Add File Link"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                ),
              ),
            ),

            if (statusMessage.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  statusMessage,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildTypeDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedType,
      decoration: const InputDecoration(
        labelText: "File type",
        border: OutlineInputBorder(),
      ),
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
      decoration: const InputDecoration(
        labelText: "Category",
        border: OutlineInputBorder(),
      ),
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

  Widget buildFilesSection(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              "Filter:",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            DropdownButton<String>(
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
          ],
        ),

        const SizedBox(height: 16),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection("uploaded_files")
                .orderBy("uploadedAt", descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final files = snapshot.data!.docs.where((doc) {
                if (filterType == "all") return true;
                return (doc["type"] ?? "").toString().toLowerCase() ==
                    filterType.toLowerCase();
              }).toList();

              if (files.isEmpty) {
                return const Center(child: Text("No files found"));
              }

              return ListView.builder(
                itemCount: files.length,
                itemBuilder: (context, index) {
                  final file = files[index];

                  final String fileName =
                      (file["fileName"] ?? "Unknown").toString();
                  final String fileUrl = (file["fileUrl"] ?? "").toString();
                  final String type = (file["type"] ?? "").toString();
                  final String category =
                      (file["category"] ?? "").toString();
                  final String meterId = (file["meterId"] ?? "").toString();

                  return buildFileCard(
                    fileId: file.id,
                    fileName: fileName,
                    fileUrl: fileUrl,
                    type: type,
                    category: category,
                    meterId: meterId,
                    isMobile: isMobile,
                  );
                },
              );
            },
          ),
        ),
      ],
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
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        getIcon(type),
                        color: getColor(type),
                        size: 30,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          fileName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Text("Type: ${type.toUpperCase()}"),
                  Text("Category: $category"),
                  Text("Meter: $meterId"),

                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: "Open / Download",
                        icon: const Icon(Icons.open_in_new),
                        onPressed:
                            fileUrl.isEmpty ? null : () => openFile(fileUrl),
                      ),
                      IconButton(
                        tooltip: "Delete",
                        icon: const Icon(
                          Icons.delete,
                          color: Colors.red,
                        ),
                        onPressed: () => deleteFile(fileId),
                      ),
                    ],
                  ),
                ],
              )
            : ListTile(
                leading: Icon(
                  getIcon(type),
                  color: getColor(type),
                  size: 30,
                ),
                title: Text(fileName),
                subtitle: Text(
                  "Type: ${type.toUpperCase()} | Category: $category | Meter: $meterId",
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: "Open / Download",
                      icon: const Icon(Icons.open_in_new),
                      onPressed:
                          fileUrl.isEmpty ? null : () => openFile(fileUrl),
                    ),
                    IconButton(
                      tooltip: "Delete",
                      icon: const Icon(
                        Icons.delete,
                        color: Colors.red,
                      ),
                      onPressed: () => deleteFile(fileId),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}