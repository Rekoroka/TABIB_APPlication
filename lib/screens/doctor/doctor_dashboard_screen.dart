import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'package:easy_localization/easy_localization.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  final ApiService _apiService = ApiService();

  // تحديث الشاشة عند السحب لأسفل
  Future<void> _handleRefresh() async {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text("doctor_dashboard.title".tr()),
        backgroundColor: Colors.green[700],
        actions: [
          // --- إضافة الجرس مع Badge الإشعارات (اللمسة اللي اتفقنا عليها) ---
          FutureBuilder<int>(
            future: _apiService.getUnreadNotificationsCount(),
            builder: (context, snapshot) {
              int count = snapshot.data ?? 0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_none),
                    onPressed: () =>
                        Navigator.pushNamed(context, '/notifications'),
                  ),
                  if (count > 0)
                    Positioned(
                      right: 8,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 14,
                          minHeight: 14,
                        ),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeHeader(),
              const SizedBox(height: 25),

              Text(
                "doctor_dashboard.performance".tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  // كارت الحالات الجديدة (تستخدم دالة getOpenConsultations)
                  _buildStatCard(
                    "doctor_dashboard.new_requests".tr(),
                    _apiService.getOpenConsultations(),
                    Colors.orange,
                    Icons.notification_important,
                    onTap: () =>
                        Navigator.pushNamed(context, '/available-requests'),
                  ),
                  const SizedBox(width: 15),
                  // كارت الحالات النشطة (تستخدم دالة getMyConsultations وتصفيها)
                  _buildStatCard(
                    "doctor_dashboard.active_cases".tr(),
                    _apiService.getMyConsultations(),
                    Colors.green,
                    Icons.chat_bubble,
                    statusFilter: 'active', // فلتر داخلي للحالات النشطة
                    onTap: () =>
                        Navigator.pushNamed(context, '/doctor-consultations'),
                  ),
                ],
              ),
              const SizedBox(height: 25),

              Text(
                "doctor_dashboard.quick_management".tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),

              _buildMenuButton(
                context,
                "doctor_dashboard.manage_consultations".tr(),
                "doctor_dashboard.view_accept_sub".tr(),
                Icons.assignment_ind,
                Colors.blue,
                '/doctor-consultations',
              ),

              const SizedBox(height: 25),

              _buildSectionTitle(
                "doctor_dashboard.history".tr(),
                () => Navigator.pushNamed(context, '/doctor-consultations'),
              ),
              const SizedBox(height: 15),
              _buildHistoryList(),

              const SizedBox(height: 25),

              _buildMenuButton(
                context,
                "patient_dashboard.support".tr(),
                "doctor_dashboard.about_sub".tr(),
                Icons.info_outline,
                Colors.purple,
                '/about',
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- الهيدر المحدث: يجلب بيانات الطبيب من /api/doctors/me ---
  Widget _buildWelcomeHeader() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _apiService.getMyProfile(true), // true تعني أنه دكتور
      builder: (context, snapshot) {
        String name = snapshot.data?['name'] ?? "Doctor";
        return Row(
          children: [
            CircleAvatar(
              radius: 35,
              backgroundColor: Colors.white,
              backgroundImage: NetworkImage(
                "https://ui-avatars.com/api/?name=$name&background=2E7D32&color=fff",
              ),
            ),
            const SizedBox(width: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "welcome back".tr(),
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                Text(
                  "${"Doctor Dashboard.dr".tr()} $name",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  // --- كروت الإحصائيات المحدثة لتعمل مع الـ API الجديد ---
  Widget _buildStatCard(
    String label,
    Future<List<dynamic>> futureData,
    Color color,
    IconData icon, {
    String? statusFilter,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: FutureBuilder<List<dynamic>>(
          future: futureData,
          builder: (context, snapshot) {
            // تصفية البيانات إذا كان هناك فلتر معين (مثل active)
            List<dynamic> data = snapshot.data ?? [];
            if (statusFilter != null) {
              data = data
                  .where((item) => item['status'] == statusFilter)
                  .toList();
            }
            int count = data.length;

            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Icon(icon, color: color, size: 30),
                  const SizedBox(height: 10),
                  Text(
                    count.toString(),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // --- قائمة السجلات (History) المحدثة باستخدام getMyConsultations ---
  Widget _buildHistoryList() {
    return FutureBuilder<List<dynamic>>(
      future: _apiService.getMyConsultations(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const LinearProgressIndicator();

        // جلب الحالات المنتهية فقط (completed) بناءً على التوثيق
        final history =
            snapshot.data
                ?.where((item) => item['status'] == 'completed')
                .toList() ??
            [];

        if (history.isEmpty) {
          return Center(
            child: Text(
              "doctor_dashboard.no_history".tr(),
              style: const TextStyle(color: Colors.grey),
            ),
          );
        }

        return Column(
          children: history.take(3).map((item) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE8F5E9),
                  child: Icon(Icons.history, color: Colors.green),
                ),
                title: Text(
                  item['patient']?['name'] ?? "Patient",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  "${"ai_diagnosis.result".tr()}: ${item['ai_diagnosis'] ?? 'N/A'}",
                ),
                trailing: const Icon(
                  Icons.verified,
                  color: Colors.green,
                  size: 20,
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // --- باقي الويدجت (بدون أي مسح كما طلبتِ) ---
  Widget _buildSectionTitle(String title, VoidCallback onSeeAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        TextButton(
          onPressed: onSeeAll,
          child: Text("patient_dashboard.view_all".tr()),
        ),
      ],
    );
  }

  Widget _buildMenuButton(
    BuildContext context,
    String title,
    String sub,
    IconData icon,
    Color color,
    String route,
  ) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: ListTile(
        onTap: () => Navigator.pushNamed(context, route),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(sub, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 14,
          color: Colors.grey,
        ),
      ),
    );
  }
}
