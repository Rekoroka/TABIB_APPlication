import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'dart:io';
//import 'dart:convert';
import '../../services/api_service.dart';
import 'package:easy_localization/easy_localization.dart';

class PatientChatScreen extends StatefulWidget {
  final String consultationId;
  final String doctorName;

  const PatientChatScreen({
    super.key,
    required this.consultationId,
    required this.doctorName,
  });

  @override
  State<PatientChatScreen> createState() => _PatientChatScreenState();
}

class _PatientChatScreenState extends State<PatientChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ApiService _apiService = ApiService();
  final AudioRecorder _audioRecorder = AudioRecorder();

  String? _patientId;
  bool _isLoading = true;
  bool _isUploading = false;
  bool _isRecording = false;
  bool _ratingShown = false;

  // --- Care Package Logic ---
  bool _isFinalized = false;
  int _totalSessions = 1;
  int _remainingSessions = 1;

  @override
  void initState() {
    super.initState();
    _loadPatientInfo();
    _loadConsultationData(); // جلب بيانات الجلسات والعداد عند التشغيل
  }

  @override
  void dispose() {
    _messageController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _loadPatientInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _patientId = prefs.getString('user_id');
    });
  }

  // جلب تفاصيل الاستشارة وفك تشفير عداد الجلسات المخصص للمريض
  Future<void> _loadConsultationData() async {
    try {
      final details = await _apiService.getConsultationDetails(
        widget.consultationId,
      );

      // استخدام الدالة parseOfferMetadata لفك تشفير البيانات من Note العرض القادم من الطبيب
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
      debugPrint("Load Consultation Data Error: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- إرسال الرسائل (نص، صور) ---
  void _sendMessage({String? text, String? imageUrl}) async {
    if (((text == null || text.trim().isEmpty) && imageUrl == null) ||
        _isFinalized)
      return;

    try {
      if (imageUrl != null) {
        await _apiService.sendChatMessage(
          widget.consultationId,
          "[Image Sent]",
        );
      } else if (text != null) {
        await _apiService.sendChatMessage(widget.consultationId, text);
      }

      _messageController.clear();
      setState(() {});
    } catch (e) {
      debugPrint("Send Error: $e");
    }
  }

  // --- نظام التقييم (Rating System) ---
  void _showRatingDialog(String doctorId) {
    double selectedRating = 5.0;
    final TextEditingController commentController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Center(child: Text("Rate Your Doctor".tr())),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.stars, color: Colors.amber, size: 50),
            const SizedBox(height: 15),
            Text(
              "${"How was your experience with Dr.".tr()} ${widget.doctorName}?",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            RatingBar.builder(
              initialRating: 5,
              minRating: 1,
              direction: Axis.horizontal,
              allowHalfRating: true,
              itemCount: 5,
              itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
              itemBuilder: (context, _) =>
                  const Icon(Icons.star, color: Colors.amber),
              onRatingUpdate: (rating) => selectedRating = rating,
            ),
            const SizedBox(height: 15),
            TextField(
              controller: commentController,
              decoration: InputDecoration(
                hintText: "Write a comment...".tr(),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
              ),
              onPressed: () async {
                try {
                  await _apiService.rateDoctor(
                    widget.consultationId,
                    selectedRating,
                    commentController.text.trim(),
                  );
                  if (mounted) Navigator.pop(context);
                } catch (e) {
                  debugPrint("Rating Failed: $e");
                }
              },
              child: Text(
                "Submit Rating".tr(),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Dr. ${widget.doctorName}"),
        backgroundColor: _isFinalized ? Colors.grey[700] : Colors.blue[700],
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildSessionProgressHeader(),
                Expanded(
                  child: FutureBuilder<Map<String, dynamic>>(
                    future: _apiService.getConsultationDetails(
                      widget.consultationId,
                    ),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData)
                        return const Center(child: CircularProgressIndicator());

                      var data = snapshot.data!;
                      String status = data['status'] ?? 'active';
                      String doctorId = data['doctor_id']?.toString() ?? '';

                      // تحديث الحالة محلياً إذا تغيرت في السيرفر
                      if (status == 'completed' || status == 'finalized') {
                        _isFinalized = true;
                        if (!_ratingShown) {
                          _ratingShown = true;
                          Future.delayed(
                            Duration.zero,
                            () => _showRatingDialog(doctorId),
                          );
                        }
                      }

                      return Column(
                        children: [
                          if (_isFinalized)
                            _buildPrescriptionBanner(
                              data['advice'] ?? data['final_prescription'],
                            ),
                          Expanded(child: _buildMessagesList()),
                        ],
                      );
                    },
                  ),
                ),
                if (_isUploading) const LinearProgressIndicator(),
                !_isFinalized ? _buildInputArea() : _buildClosedChatNote(),
              ],
            ),
    );
  }

  // هيدر يعرض للمريض عدد الجلسات المتبقية في باقته
  Widget _buildSessionProgressHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 15),
      color: Colors.blue[50],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "Care Package Progress:",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: Colors.blue[900],
            ),
          ),
          Text(
            "$_remainingSessions / $_totalSessions Sessions Remaining",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.blue[900],
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList() {
    return StreamBuilder(
      stream: Stream.periodic(
        const Duration(seconds: 3),
      ).asyncMap((_) => _apiService.getChatMessages(widget.consultationId)),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final messages = snapshot.data as List;
        return ListView.builder(
          padding: const EdgeInsets.all(15),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            var msg = messages[index];
            return _buildMessageBubble(msg, msg['is_doctor'] == false);
          },
        );
      },
    );
  }

  Widget _buildPrescriptionBanner(String? prescription) {
    return Container(
      width: double.infinity,
      color: Colors.green[50],
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.medication, color: Colors.green, size: 20),
              const SizedBox(width: 8),
              Text(
                "MEDICAL ADVICE / PRESCRIPTION".tr(),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            prescription ??
                "Consultation completed. Awaiting doctor's final note.".tr(),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14),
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
            icon: const Icon(Icons.add_a_photo, color: Colors.blue),
            onPressed: () => _pickImage(ImageSource.gallery),
          ),
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: "Type a message...".tr(),
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              _isRecording ? Icons.stop_circle : Icons.mic,
              color: _isRecording ? Colors.red : Colors.blue,
            ),
            onPressed: _handleVoiceNote,
          ),
          IconButton(
            icon: const Icon(Icons.send, color: Colors.blue),
            onPressed: () => _sendMessage(text: _messageController.text),
          ),
        ],
      ),
    );
  }

  Widget _buildClosedChatNote() {
    return Container(
      padding: const EdgeInsets.all(15),
      width: double.infinity,
      color: Colors.grey[100],
      child: Column(
        children: [
          const Icon(Icons.lock_outline, color: Colors.grey),
          const SizedBox(height: 5),
          Text(
            "This consultation has been closed.".tr(),
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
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
          color: isMe ? Colors.blue[100] : Colors.grey[200],
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(15),
            topRight: const Radius.circular(15),
            bottomLeft: Radius.circular(isMe ? 15 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 15),
          ),
        ),
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (msg['message'] != null)
              Text(msg['message'], style: const TextStyle(fontSize: 15)),
            const SizedBox(height: 5),
            Text(
              msg['created_at'] != null
                  ? msg['created_at'].toString().substring(11, 16)
                  : "",
              style: const TextStyle(fontSize: 10, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? image = await ImagePicker().pickImage(
      source: source,
      imageQuality: 70,
    );
    if (image != null) _sendMessage(imageUrl: image.path);
  }

  Future<void> _handleVoiceNote() async {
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
      debugPrint("Voice recording error: $e");
      setState(() {
        _isRecording = false;
        _isUploading = false;
      });
    }
  }
}
