import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'package:easy_localization/easy_localization.dart';

class ConsultationDetailScreen extends StatefulWidget {
  final String consultationId;
  final String patientName;

  const ConsultationDetailScreen({
    super.key,
    required this.consultationId,
    required this.patientName,
  });

  @override
  State<ConsultationDetailScreen> createState() =>
      _ConsultationDetailScreenState();
}

class _ConsultationDetailScreenState extends State<ConsultationDetailScreen> {
  final ApiService _apiService = ApiService();
  late Future<Map<String, dynamic>> _detailFuture;

  @override
  void initState() {
    super.initState();
    // تم تغيير المسمى ليتوافق مع الدالة الموحدة في ApiService
    _detailFuture = _apiService.getConsultationDetails(widget.consultationId);
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryGreen = Colors.green[700]!;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("consultation.details_title".tr()),
        backgroundColor: primaryGreen,
        centerTitle: true,
        elevation: 0,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(child: Text("common.error_loading".tr()));
          }

          final data = snapshot.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. عرض صورة الحالة (مهم جداً للمراجعة الطبية)
                if (data['image_url'] != null || data['image_path'] != null)
                  _buildCaseImage(data['image_url'] ?? data['image_path']),

                const SizedBox(height: 20),

                // 2. بطاقة معلومات المريض
                _buildInfoCard(
                  title: "consultation.patient_info".tr(),
                  icon: Icons.person_pin,
                  color: primaryGreen,
                  children: [
                    _buildDetailRow(
                      "consultation.full_name".tr(),
                      widget.patientName,
                    ),
                    const SizedBox(height: 12),
                    _buildDetailRow(
                      "consultation.id".tr(),
                      widget.consultationId,
                    ),
                    const SizedBox(height: 12),
                    _buildDetailRow(
                      "consultation.date".tr(),
                      data['created_at'].toString().split('T')[0],
                    ),
                  ],
                ),
                const SizedBox(height: 25),

                // 3. ملخص تشخيص الذكاء الاصطناعي
                Text(
                  "ai_diagnosis.summary_title".tr(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildAiResultCard(data),

                const SizedBox(height: 25),

                // 4. الأعراض والوصف
                Text(
                  "ai_diagnosis.reported_symptoms".tr(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildSymptomBox(
                  data['symptoms'] ??
                      data['description'] ??
                      "consultation.no_description".tr(),
                ),

                // 5. حالة الاستشارة الحالية
                const SizedBox(height: 25),
                _buildStatusBanner(data['status'] ?? 'pending'),
              ],
            ),
          );
        },
      ),
    );
  }

  // ويدجت لعرض صورة الحالة المصابة
  Widget _buildCaseImage(String path) {
    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        image: DecorationImage(
          image: NetworkImage(
            path.startsWith('http') ? path : "${ApiService.baseUrl}$path",
          ),
          fit: BoxFit.cover,
        ),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const Divider(height: 30),
          ...children,
        ],
      ),
    );
  }

  Widget _buildAiResultCard(Map<String, dynamic> data) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        leading: const Icon(Icons.auto_awesome, color: Colors.blue),
        title: Text(data['ai_diagnosis'] ?? "Unknown Result"),
        subtitle: Text(
          "Confidence: ${((data['confidence'] ?? 0) * 100).toStringAsFixed(1)}%",
        ),
      ),
    );
  }

  Widget _buildSymptomBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Text(text, style: const TextStyle(fontSize: 15, height: 1.5)),
    );
  }

  Widget _buildStatusBanner(String status) {
    Color color = status == 'active' ? Colors.green : Colors.orange;
    return Container(
      padding: const EdgeInsets.all(15),
      width: double.infinity,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Center(
        child: Text(
          "Status: ${status.toUpperCase()}",
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
