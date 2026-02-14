import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'send_bid_screen.dart';

class DoctorConsultationsScreen extends StatefulWidget {
  const DoctorConsultationsScreen({super.key});

  @override
  State<DoctorConsultationsScreen> createState() =>
      _DoctorConsultationsScreenState();
}

class _DoctorConsultationsScreenState extends State<DoctorConsultationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("consultation management".tr()),
        backgroundColor: Colors.green[700],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: [
            Tab(text: "doctor_dashboard.new_requests".tr()), // طلبات للمزايدة
            Tab(text: "doctor_dashboard.active_cases".tr()), // حالات نشطة
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // التبويب الأول: طلبات جديدة (Pending)
          _buildList(status: 'pending'),
          // التبويب الثاني: حالات الطبيب النشطة (Active)
          _buildList(status: 'active'),
        ],
      ),
    );
  }

  Widget _buildList({required String status}) {
    return RefreshIndicator(
      onRefresh: () async => setState(() {}), // تحديث القائمة عند السحب لأسفل
      child: FutureBuilder<List<dynamic>>(
        future: _apiService.getMyConsultations(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError ||
              !snapshot.hasData ||
              snapshot.data!.isEmpty) {
            return _buildEmptyState(status);
          }

          final consultations = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: consultations.length,
            itemBuilder: (context, index) {
              final item = consultations[index];
              final String id = item['id'].toString();
              final bool isPending = status == 'pending';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    backgroundColor: isPending
                        ? Colors.orange[50]
                        : Colors.green[50],
                    child: Icon(
                      isPending ? Icons.gavel : Icons.chat,
                      color: isPending ? Colors.orange : Colors.green,
                    ),
                  ),
                  title: Text(
                    item['patient_name'] ?? "auth.patient".tr(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "${"ai_diagnosis.result".tr()}: ${item['ai_diagnosis'] ?? 'N/A'}",
                  ),
                  trailing: isPending
                      ? _buildBidButton(id)
                      : _buildChatButton(id, item['patient_name']),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBidButton(String consultationId) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SendBidScreen(consultationId: consultationId),
        ),
      ).then((_) => setState(() {})), // تحديث القائمة عند العودة
      child: const Text("Bid"),
    );
  }

  Widget _buildChatButton(String id, String? name) {
    return IconButton(
      icon: const Icon(Icons.chat_bubble_outline, color: Colors.green),
      onPressed: () => Navigator.pushNamed(
        context,
        '/doctor-chat',
        arguments: {'consultationId': id, 'patientName': name ?? 'Patient'},
      ),
    );
  }

  Widget _buildEmptyState(String status) {
    return Center(
      child: Text(
        status == 'pending'
            ? "doctor_dashboard.no_new_requests".tr()
            : "doctor_dashboard.no_active_cases".tr(),
        style: const TextStyle(color: Colors.grey),
      ),
    );
  }
}
