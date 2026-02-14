import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class SendBidScreen extends StatefulWidget {
  final String consultationId;
  const SendBidScreen({super.key, required this.consultationId});

  @override
  State<SendBidScreen> createState() => _SendBidScreenState();
}

class _SendBidScreenState extends State<SendBidScreen> {
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  // الكنترولر الخاص بعدد الجلسات التي يحددها الطبيب
  final TextEditingController _sessionsController = TextEditingController(
    text: "1",
  );

  final ApiService _apiService = ApiService();

  bool _isLoading = false;
  bool _isExistingOffer = false;

  @override
  void initState() {
    super.initState();
    _checkAndLoadOffer();
  }

  @override
  void dispose() {
    _priceController.dispose();
    _noteController.dispose();
    _sessionsController.dispose();
    super.dispose();
  }

  // جلب حالة العرض وفك تشفير البيانات المخفية إن وجدت
  Future<void> _checkAndLoadOffer() async {
    setState(() => _isLoading = true);
    try {
      final existingOffer = await _apiService.getMyOfferStatus(
        widget.consultationId,
      );

      if (existingOffer != null && mounted) {
        String rawNote = existingOffer['note'] ?? "";

        // فك تشفير بيانات الجلسات من الـ Note باستخدام ApiService
        var metadata = _apiService.parseOfferMetadata(rawNote);

        setState(() {
          _isExistingOffer = true;
          _priceController.text = existingOffer['price'].toString();

          // فصل النص البرمجي عن الملاحظة الموجهة للمريض
          if (rawNote.contains("||")) {
            _noteController.text = rawNote.split("||")[1].trim();
          } else {
            _noteController.text = rawNote;
          }

          // عرض عدد الجلسات السابق في الحقل
          _sessionsController.text = metadata['total_sessions'].toString();
        });
      }
    } catch (e) {
      debugPrint("Error loading existing offer: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // إرسال العرض بنظام الـ Care Package (السعر + الجلسات)
  Future<void> _submitBid() async {
    if (_priceController.text.isEmpty) {
      _showMsg("Please enter a consultation fee");
      return;
    }

    if (_sessionsController.text.isEmpty ||
        int.tryParse(_sessionsController.text) == null) {
      _showMsg("Please enter a valid number of sessions");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final Map<String, dynamic> bidData = {
        'price': int.parse(_priceController.text),
        'note': _noteController.text.trim(),
        'sessions': int.parse(
          _sessionsController.text,
        ), // إرسال عدد الجلسات المختار
      };

      await _apiService.submitOffer(widget.consultationId, bidData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isExistingOffer
                  ? "Care Package updated successfully!"
                  : "Care Package submitted successfully!",
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      // الأخطاء يتم معالجتها في الـ Interceptor
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isExistingOffer ? "Update Medical Package" : "Create Care Package",
        ),
        backgroundColor: Colors.green[700],
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isExistingOffer) _buildUpdateNotice(),
                  const Text(
                    "Doctor, please define your sessions",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 15),
                  _buildPriceField(),
                  const SizedBox(height: 20),
                  _buildSessionsField(), // حقل إدخال عدد الجلسات
                  const SizedBox(height: 20),
                  _buildNoteField(),
                  const SizedBox(height: 40),
                  _buildSubmitButton(), // الزر المحدث
                  const SizedBox(height: 20),
                  _buildInfoFooter(),
                ],
              ),
            ),
    );
  }

  Widget _buildUpdateNotice() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange[200]!),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: Colors.orange),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "You are updating the treatment plan. The patient will see the new sessions count and fee immediately.",
              style: TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceField() {
    return TextField(
      controller: _priceController,
      decoration: const InputDecoration(
        labelText: "Total Consultation Fee (EGP)",
        prefixIcon: Icon(Icons.payments_outlined),
        border: OutlineInputBorder(),
        hintText: "e.g. 300",
      ),
      keyboardType: TextInputType.number,
    );
  }

  Widget _buildSessionsField() {
    return TextField(
      controller: _sessionsController,
      decoration: const InputDecoration(
        labelText: "Doctor: Set Follow-up Sessions",
        prefixIcon: Icon(Icons.repeat_one),
        border: OutlineInputBorder(),
        hintText: "How many sessions in this package?",
        helperText: "Include initial and follow-up sessions",
      ),
      keyboardType: TextInputType.number,
    );
  }

  Widget _buildNoteField() {
    return TextField(
      controller: _noteController,
      decoration: const InputDecoration(
        labelText: "Treatment Instructions",
        prefixIcon: Icon(Icons.description_outlined),
        border: OutlineInputBorder(),
        hintText: "Write your medical advice or greetings...",
      ),
      maxLines: 3,
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: _submitBid,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 60),
        backgroundColor: Colors.green[700],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        _isExistingOffer
            ? "Update Sessions & Price"
            : "Define Sessions & Send Package",
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoFooter() {
    return Center(
      child: Text(
        "By clicking above, you confirm the number of sessions defined will be provided to the patient.",
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey[600],
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}
