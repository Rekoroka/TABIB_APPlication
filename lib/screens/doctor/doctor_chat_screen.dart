import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import '../../services/api_service.dart';
import 'package:easy_localization/easy_localization.dart';

class DoctorChatScreen extends StatefulWidget {
  final String consultationId;
  final String patientName;

  const DoctorChatScreen({
    super.key,
    required this.consultationId,
    required this.patientName,
  });

  @override
  State<DoctorChatScreen> createState() => _DoctorChatScreenState();
}

class _DoctorChatScreenState extends State<DoctorChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ApiService _apiService = ApiService();
  final AudioRecorder _audioRecorder = AudioRecorder();

  String? _currentDoctorId;
  bool _isLoading = true;
  bool _isUploading = false;
  bool _isRecording = false;

  // --- منطق باقة الرعاية (Care Package Logic) ---
  bool _isFinalized = false;
  int _totalSessions = 1;
  int _remainingSessions = 1;

  @override
  void initState() {
    super.initState();
    _loadDoctorInfo();
    _loadConsultationData();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _loadDoctorInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentDoctorId = prefs.getString('doctor_id');
    });
  }

  Future<void> _loadConsultationData() async {
    try {
      final details = await _apiService.getConsultationDetails(
        widget.consultationId,
      );
      String rawNote = details['offer_note'] ?? "";
      var metadata = _apiService.parseOfferMetadata(rawNote);

      if (mounted) {
        setState(() {
          _isFinalized = details['status'] == 'finalized';
          _totalSessions = metadata['total_sessions'] ?? 1;
          _remainingSessions = metadata['remaining_sessions'] ?? 1;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // دالة إنقاص جلسة وتحديث الحالة أوتوماتيكياً
  void _completeTodaySession() async {
    if (_remainingSessions > 0 && !_isFinalized) {
      int newRemaining = _remainingSessions - 1;

      try {
        await _apiService.completeSessionAndNotify(
          widget.consultationId,
          newRemaining,
        );
        setState(() {
          _remainingSessions = newRemaining;
          if (_remainingSessions == 0) _isFinalized = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Session marked as done. Remaining: $_remainingSessions",
            ),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        debugPrint("Complete Session Error: $e");
      }
    }
  }

  // --- تحديث: إنهاء الاستشارة مع فحص عدد الجلسات المتبقية ---
  void _showCompleteConsultationDialog() {
    if (_isFinalized) return;

    // فحص إذا كان هناك جلسات متبقية لتحذير الطبيب
    bool hasPendingSessions = _remainingSessions > 0;

    final TextEditingController prescriptionController =
        TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          hasPendingSessions ? "Warning: Pending Sessions" : "Final Diagnosis",
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasPendingSessions)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  "You still have unused sessions in this package. Are you sure you want to end the treatment now?",
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            TextField(
              controller: prescriptionController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Enter final prescription and advice...",
                border: const OutlineInputBorder(),
                fillColor: Colors.grey[100],
                filled: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700]),
            onPressed: () async {
              if (prescriptionController.text.trim().isEmpty) return;
              try {
                await _apiService.finalizeConsultation(
                  widget.consultationId,
                  prescriptionController.text.trim(),
                );
                if (mounted) {
                  setState(() => _isFinalized = true);
                  Navigator.pop(context);
                  Navigator.pop(context);
                }
              } catch (e) {
                debugPrint("Finalize Error: $e");
              }
            },
            child: const Text(
              "Confirm & Close Chat",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // --- بقية الدوال (إرسال الرسائل، المرفقات، إلخ) تظل كما هي ---

  void _sendTextMessage() async {
    if (_messageController.text.trim().isEmpty || _isFinalized) return;
    final text = _messageController.text.trim();
    _messageController.clear();
    try {
      await _apiService.sendChatMessage(widget.consultationId, text);
      setState(() {});
    } catch (e) {
      debugPrint("Send Text Error: $e");
    }
  }

  Future<void> _handleVoiceNote() async {
    if (_isFinalized) return;
    try {
      if (_isRecording) {
        final path = await _audioRecorder.stop();
        setState(() => _isRecording = false);
        if (path != null) {
          setState(() => _isUploading = true);
          await _apiService.sendVoiceMessage(widget.consultationId, File(path));
          setState(() => _isUploading = false);
        }
      } else if (await _audioRecorder.hasPermission()) {
        final directory = await getApplicationDocumentsDirectory();
        final path =
            '${directory.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(const RecordConfig(), path: path);
        setState(() => _isRecording = true);
      }
    } catch (e) {
      debugPrint("Voice Note Error: $e");
    }
  }

  void _showAttachmentSheet() {
    if (_isFinalized) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.green),
              title: Text("chat.camera".tr()),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.blue),
              title: Text("chat.gallery".tr()),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.insert_drive_file,
                color: Colors.orange,
              ),
              title: Text("chat.document".tr()),
              onTap: () {
                Navigator.pop(context);
                _pickFile();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await ImagePicker().pickImage(
      source: source,
      imageQuality: 70,
    );
    if (pickedFile != null) _uploadMedia(File(pickedFile.path), "image");
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null && result.files.single.path != null)
      _uploadMedia(File(result.files.single.path!), "file");
  }

  Future<void> _uploadMedia(File file, String type) async {
    setState(() => _isUploading = true);
    try {
      await _apiService.sendChatMessage(
        widget.consultationId,
        "[Sent a $type]",
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.patientName),
        backgroundColor: _isFinalized ? Colors.grey[700] : Colors.green[700],
        actions: [
          if (!_isFinalized)
            IconButton(
              tooltip: "Subtract One Session",
              icon: const Icon(Icons.exposure_minus_1),
              onPressed: _completeTodaySession,
            ),
          IconButton(
            tooltip: "Close Consultation",
            icon: const Icon(Icons.lock_person_outlined),
            onPressed: _showCompleteConsultationDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildSessionProgressHeader(),
                Expanded(
                  child: StreamBuilder(
                    stream: Stream.periodic(const Duration(seconds: 3))
                        .asyncMap(
                          (_) => _apiService.getChatMessages(
                            widget.consultationId,
                          ),
                        ),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData)
                        return const Center(child: CircularProgressIndicator());
                      final messages = snapshot.data as List;
                      return ListView.builder(
                        padding: const EdgeInsets.all(15),
                        itemCount: messages.length,
                        itemBuilder: (context, index) => _buildMessageBubble(
                          messages[index],
                          messages[index]['is_doctor'] == true,
                        ),
                      );
                    },
                  ),
                ),
                if (_isUploading) const LinearProgressIndicator(),
                if (!_isFinalized) _buildInputArea(),
                if (_isFinalized) _buildFinalizedNotice(),
              ],
            ),
    );
  }

  Widget _buildSessionProgressHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 15),
      color: Colors.green[50],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "Care Package Progress:",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          Text(
            "$_remainingSessions / $_totalSessions Sessions Left",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.green[900],
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.attach_file, color: Colors.green),
            onPressed: _showAttachmentSheet,
          ),
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: const InputDecoration(
                hintText: "Advice...",
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              _isRecording ? Icons.stop_circle : Icons.mic,
              color: _isRecording ? Colors.red : Colors.green,
            ),
            onPressed: _handleVoiceNote,
          ),
          IconButton(
            icon: const Icon(Icons.send, color: Colors.green),
            onPressed: _sendTextMessage,
          ),
        ],
      ),
    );
  }

  Widget _buildFinalizedNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Colors.grey[200],
      child: const Center(
        child: Text(
          "CONSULTATION FINALIZED",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isMe ? Colors.green[100] : Colors.blue[50],
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(msg['message'] ?? ""),
      ),
    );
  }
}
