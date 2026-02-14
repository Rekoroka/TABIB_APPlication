import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import '../../services/api_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'offers_list_screen.dart';
// تأكدي من عمل import لشاشة الهوم هنا إذا كنتِ لا تستخدمين الـ Named Routes
// import 'home_screen.dart';

class ResultScreen extends StatefulWidget {
  final String status;
  final String diseaseName;
  final double confidence;
  final String? imagePath;

  const ResultScreen({
    super.key,
    required this.status,
    required this.diseaseName,
    required this.confidence,
    this.imagePath,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _isRequesting = false;
  bool _isAnalyzing = false;
  final ApiService _apiService = ApiService();
  final ScreenshotController _screenshotController = ScreenshotController();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.status == 'bad image') {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _showBadImageDialog(),
      );
    }
  }

  // --- تحديث: دالة الرجوع للهوم مباشرة ومسح الـ Splash من الذاكرة ---
  void _goBackSafely() {
    // الطريقة الاحترافية للرجوع للهوم ومسح كل الـ Stack (بما فيها الـ Splash)
    // ملاحظة: تأكدي أن اسم الراوت الخاص بالهوم في الـ main.dart هو '/' أو '/home'
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);

    /* إذ لم تكوني تستخدمين Named Routes، استخدمي هذا الكود بدلاً من الأعلى:
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()), // استبدلي HomeScreen باسم كلاس الهوم عندك
      (route) => false,
    );
    */
  }

  // دالة التحليل الجديد
  Future<void> _pickAndAnalyze(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 85,
    );
    if (pickedFile != null) {
      setState(() => _isAnalyzing = true);
      try {
        final response = await _apiService.runAIDiagnosis(
          File(pickedFile.path),
        );

        final aiData = response['ai'] ?? {};

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ResultScreen(
                status: aiData['status'] ?? 'ok',
                diseaseName: aiData['diagnosis'] ?? "Unknown",
                confidence: (aiData['confidence'] ?? 0.0).toDouble(),
                imagePath: pickedFile.path,
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Analysis failed: $e".tr())));
      } finally {
        if (mounted) setState(() => _isAnalyzing = false);
      }
    }
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.blue),
              title: Text("From gallery".tr()),
              onTap: () {
                Navigator.pop(context);
                _pickAndAnalyze(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.green),
              title: Text("From camera".tr()),
              onTap: () {
                Navigator.pop(context);
                _pickAndAnalyze(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showBadImageDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text("not recognized".tr()),
        content: Text("not recognized desc".tr()),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showPickerOptions();
            },
            child: Text("try again".tr()),
          ),
          TextButton(onPressed: _goBackSafely, child: Text("cancel".tr())),
        ],
      ),
    );
  }

  Future<void> _requestConsultation() async {
    setState(() => _isRequesting = true);
    try {
      final Map<String, dynamic> consultationData = {
        'ai diagnosis': widget.diseaseName,
        'confidence': widget.confidence,
        'image path': widget.imagePath,
        'status': 'pending',
      };
      final result = await _apiService.requestConsultation(consultationData);
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                OffersListScreen(consultationId: result['id'].toString()),
          ),
        );
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error sending request".tr()),
            backgroundColor: Colors.red,
          ),
        );
    } finally {
      if (mounted) setState(() => _isRequesting = false);
    }
  }

  Future<void> _shareResult() async {
    final Uint8List? image = await _screenshotController.capture();
    if (image != null) {
      final directory = await getTemporaryDirectory();
      final file = await File('${directory.path}/TABIB Result.png').create();
      await file.writeAsBytes(image);
      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'Check my TABIB skin analysis result! 🛡️');
    }
  }

  @override
  Widget build(BuildContext context) {
    final double displayConfidence = widget.confidence > 1.0
        ? widget.confidence / 100.0
        : widget.confidence;
    final Color mainTheme = widget.status == 'low quality'
        ? Colors.orange
        : Colors.green[700]!;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Analysis Result".tr()),
        backgroundColor: mainTheme,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: _goBackSafely, // العودة للهوم بأمان
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: _shareResult,
          ),
        ],
      ),
      body: _isAnalyzing
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  Screenshot(
                    controller: _screenshotController,
                    child: Container(
                      color: Colors.white,
                      child: Column(
                        children: [
                          _buildImagePreview(),
                          const SizedBox(height: 30),
                          _buildResultCard(mainTheme, displayConfidence),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  _isRequesting
                      ? const CircularProgressIndicator()
                      : SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton.icon(
                            icon: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                            ),
                            label: Text(
                              "Send Request to Doctors".tr(),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: mainTheme,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            onPressed: _requestConsultation,
                          ),
                        ),
                  const SizedBox(height: 15),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text("Scan Another Image".tr()),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 55),
                      side: BorderSide(color: mainTheme),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      foregroundColor: mainTheme,
                    ),
                    onPressed: _showPickerOptions,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildImagePreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: widget.imagePath != null
          ? Image.file(
              File(widget.imagePath!),
              width: double.infinity,
              height: 250,
              fit: BoxFit.cover,
            )
          : Container(
              height: 250,
              color: Colors.grey[200],
              child: const Icon(Icons.image),
            ),
    );
  }

  Widget _buildResultCard(Color color, double confidence) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: Column(
        children: [
          Text(
            "Condition Detected:".tr(),
            style: const TextStyle(color: Colors.grey),
          ),
          Text(
            widget.diseaseName,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.blue[900],
            ),
          ),
          const Divider(height: 30),
          Text("Accuracy:".tr(), style: const TextStyle(color: Colors.grey)),
          Text(
            "${(confidence * 100).toStringAsFixed(1)}%",
            style: TextStyle(
              fontSize: 35,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: confidence,
            backgroundColor: color.withOpacity(0.1),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 8,
          ),
        ],
      ),
    );
  }
}
