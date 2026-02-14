import 'package:final_tabib/screens/patient/offers_list_screen.dart';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
//import 'package:easy_localization/easy_localization.dart';
//import 'offers_list_screen.dart'; // تأكدي من صحة المسار هنا

class PatientConsultationsScreen extends StatefulWidget {
  const PatientConsultationsScreen({super.key});

  @override
  State<PatientConsultationsScreen> createState() =>
      _PatientConsultationsScreenState();
}

class _PatientConsultationsScreenState
    extends State<PatientConsultationsScreen> {
  final ApiService _apiService = ApiService();

  // --- تحديث: إلغاء الاستشارة عبر ApiService ---
  Future<void> _handleCancelation(
    BuildContext context,
    String consultationId,
  ) async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            title: const Text("Confirm Cancellation"),
            content: const Text(
              "Are you sure you want to cancel this request? All doctor offers will be removed.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Go Back"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "Cancel Request",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      try {
        // استخدام دالة الإلغاء الموجودة في ApiService
        await _apiService.cancelConsultation(consultationId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Request cancelled successfully")),
          );
          setState(() {}); // إعادة بناء الشاشة لتحديث القائمة
        }
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Failed to cancel request")),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("My Consultations"),
          backgroundColor: Colors.blue[700],
          centerTitle: true,
          bottom: const TabBar(
            indicatorColor: Colors.white,
            tabs: [
              Tab(icon: Icon(Icons.medical_services), text: "Active Cases"),
              Tab(icon: Icon(Icons.history), text: "History"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildList(['pending', 'active']), // تبويب الحالات النشطة
            _buildList(['completed']), // تبويب الأرشيف
          ],
        ),
      ),
    );
  }

  // --- تحديث: جلب البيانات وتصفيتها بحسب الحالة ---
  Widget _buildList(List<String> statuses) {
    return RefreshIndicator(
      onRefresh: () async => setState(() {}),
      child: FutureBuilder<List<dynamic>>(
        // نستخدم getMyConsultations لجلب كل الحالات الخاصة بالمريض
        future: _apiService.getMyConsultations(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          // تصفية القائمة محلياً بناءً على الـ statuses المطلوبة للتبويب الحالي
          final allConsultations = snapshot.data ?? [];
          final consultations = allConsultations
              .where((item) => statuses.contains(item['status']))
              .toList();

          if (consultations.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: consultations.length,
            itemBuilder: (context, index) {
              final item = consultations[index];
              final String id = item['id'].toString();
              final String status = item['status'] ?? 'pending';

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(15),
                  leading: CircleAvatar(
                    backgroundColor: _getStatusColor(status).withOpacity(0.1),
                    child: Icon(
                      _getStatusIcon(status),
                      color: _getStatusColor(status),
                    ),
                  ),
                  title: Text(
                    status == 'completed'
                        ? "Prescription from Dr. ${item['doctor']?['name'] ?? 'Doctor'}"
                        : (item['doctor']?['name'] != null
                              ? "Dr. ${item['doctor']?['name']}"
                              : "Searching for Doctors..."),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "AI Result: ${item['ai_diagnosis'] ?? 'Pending'}\nDate: ${item['created_at'].toString().split('T')[0]}",
                  ),
                  trailing: _buildTrailingAction(
                    status,
                    id,
                    item['doctor']?['name'],
                  ),
                  onTap: () =>
                      _handleOnTap(status, id, item['doctor']?['name']),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildTrailingAction(String status, String id, String? doctorName) {
    if (status == 'pending') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.cancel_outlined, color: Colors.red),
            onPressed: () => _handleCancelation(context, id),
          ),
          ElevatedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OffersListScreen(consultationId: id),
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              "Offers",
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    }
    return const Icon(Icons.arrow_forward_ios, size: 16);
  }

  void _handleOnTap(String status, String id, String? doctorName) {
    if (status == 'pending') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OffersListScreen(consultationId: id),
        ),
      );
    } else {
      // الانتقال لشاشة الشات مع تمرير المعطيات المطلوبة
      Navigator.pushNamed(
        context,
        '/patient-chat',
        arguments: {'consultationId': id, 'doctorName': doctorName ?? 'Doctor'},
      );
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_open, size: 60, color: Colors.grey[400]),
          const SizedBox(height: 10),
          const Text(
            "No consultations found here.",
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    if (status == 'active') return Colors.green;
    if (status == 'completed') return Colors.blue;
    return Colors.orange;
  }

  IconData _getStatusIcon(String status) {
    if (status == 'active') return Icons.chat_outlined;
    if (status == 'completed') return Icons.assignment_turned_in_outlined;
    return Icons.hourglass_top_rounded;
  }
}
