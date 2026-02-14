import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
//import 'package:easy_localization/easy_localization.dart';
//import 'dart:io';
import '../../services/api_service.dart';

class FileUploadScreen extends StatefulWidget {
  final String consultationId;
  final Function(List<String>)? onFilesUploaded;

  const FileUploadScreen({
    super.key,
    required this.consultationId,
    this.onFilesUploaded,
  });

  @override
  State<FileUploadScreen> createState() => _FileUploadScreenState();
}

class _FileUploadScreenState extends State<FileUploadScreen> {
  final ApiService _apiService = ApiService();
  List<PlatformFile> _selectedFiles = [];
  bool _isUploading = false;

  // --- اختيار الملفات من الجهاز ---
  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      // نركز على الصور لأن المسار /api/skin/analyze مخصص للـ AI
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );

    if (result != null) {
      setState(() {
        _selectedFiles = result.files;
      });
    }
  }

  // --- عملية الرفع النهائية للمسار /api/skin/analyze ---
  Future<void> _uploadAndFinish() async {
    if (_selectedFiles.isEmpty) return;

    setState(() => _isUploading = true);

    try {
      List<String> uploadedUrls = [];

      // رفع كل ملف بشكل تتابعي إلى الباكايند
      for (var file in _selectedFiles) {
        if (file.path != null) {
          // استدعاء الدالة التي تربط بالمسار المعتمد في التوثيق
          String url = await _apiService.uploadConsultationFile(
            file.path!,
            widget.consultationId,
          );
          uploadedUrls.add(url);
        }
      }

      if (widget.onFilesUploaded != null) {
        widget.onFilesUploaded!(uploadedUrls);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Files uploaded successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // العودة بعد النجاح
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Upload failed. Please ensure images are clear."),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = Colors.green[700]!;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Upload Medical Documents"),
        backgroundColor: primaryColor,
        centerTitle: true,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Icon(
              Icons.cloud_upload_outlined,
              size: 80,
              color: primaryColor.withOpacity(0.5),
            ),
            const SizedBox(height: 20),
            const Text(
              "Please upload clear photos of the affected area or medical reports for the doctor to review.",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            Expanded(
              child: _selectedFiles.isEmpty
                  ? _buildEmptyState()
                  : _buildFilesList(),
            ),
            const SizedBox(height: 20),
            _buildActionButtons(primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!, width: 2),
      ),
      child: const Center(
        child: Text(
          "No files selected yet",
          style: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }

  Widget _buildFilesList() {
    return ListView.builder(
      itemCount: _selectedFiles.length,
      itemBuilder: (context, index) {
        final file = _selectedFiles[index];
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey[200]!),
          ),
          child: ListTile(
            leading: Icon(Icons.insert_drive_file, color: Colors.blue[700]),
            title: Text(
              file.name,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            subtitle: Text("${(file.size / 1024).toStringAsFixed(1)} KB"),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => setState(() => _selectedFiles.removeAt(index)),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionButtons(Color primaryColor) {
    if (_isUploading) return const CircularProgressIndicator();

    return Column(
      children: [
        _customButton(
          label: "Select Files",
          icon: Icons.file_copy,
          color: Colors.blue[700]!,
          onPressed: _pickFiles,
        ),
        const SizedBox(height: 12),
        if (_selectedFiles.isNotEmpty)
          _customButton(
            label: "Start Upload",
            icon: Icons.check_circle,
            color: primaryColor,
            onPressed: _uploadAndFinish,
          ),
      ],
    );
  }

  Widget _customButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton.icon(
        icon: Icon(icon, color: Colors.white),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        onPressed: onPressed,
      ),
    );
  }
}
