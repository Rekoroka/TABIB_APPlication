import 'package:final_tabib/screens/patient/offers_list_screen.dart';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class PatientDashboardScreen extends StatefulWidget {
  const PatientDashboardScreen({super.key});

  @override
  State<PatientDashboardScreen> createState() => _PatientDashboardScreenState();
}

class _PatientDashboardScreenState extends State<PatientDashboardScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  Map<String, dynamic>? _userData;

  // تهيئة الـ Future بقيمة ابتدائية فارغة لتجنب LateInitializationError تماماً
  Future<List<dynamic>> _recentConsultations = Future.value([]);

  @override
  void initState() {
    super.initState();
    // بدء جلب البيانات فور تشغيل الشاشة
    _recentConsultations = _apiService.getMyConsultations();
    _loadInitialData();
  }

  // جلب بيانات الملف الشخصي للمريض
  void _loadInitialData() async {
    try {
      final userData = await _apiService.getMyProfile(false);
      if (mounted) {
        setState(() {
          _userData = userData;
          _isLoading = false;
        });
      }
    } catch (e) {
      // في حالة الخطأ، نتوقف عن عرض مؤشر التحميل
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // دالة تحديث البيانات عند السحب للأسفل
  Future<void> _handleRefresh() async {
    setState(() {
      _recentConsultations = _apiService.getMyConsultations();
    });
    _loadInitialData();
  }

  // دالة إلغاء الطلب
  Future<void> _cancelRequest(String consultationId) async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Confirm Cancellation"),
            content: const Text(
              "Are you sure you want to cancel this medical request?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("No, stay"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "Yes, cancel",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      try {
        await _apiService.cancelConsultation(consultationId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Request cancelled successfully")),
          );
          _handleRefresh();
        }
      } catch (e) {
        // الخطأ يتم معالجته في الـ Interceptor الخاص بالـ ApiService
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("TABIB Dashboard"),
        backgroundColor: Colors.blue[700],
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () => Navigator.pushNamed(context, '/notifications'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _handleRefresh,
              color: Colors.blue[700],
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWelcomeHeader(),
                    const SizedBox(height: 25),
                    _buildQuickActionsGrid(),
                    const SizedBox(height: 30),
                    _buildSectionTitle(
                      "Recent Activity",
                      () => Navigator.pushNamed(
                        context,
                        '/patient-consultations',
                      ),
                    ),
                    const SizedBox(height: 15),
                    _buildRecentConsultationsList(),
                    const SizedBox(height: 30),
                    _buildDailyHealthTip(),
                  ],
                ),
              ),
            ),
    );
  }

  // --- عناصر الواجهة (UI Widgets) ---

  Widget _buildWelcomeHeader() {
    // التعامل مع الأسماء المختلفة التي قد يرجعها السيرفر (PascalCase أو camelCase)
    String name = _userData?['fullName'] ?? _userData?['name'] ?? 'Patient';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[700]!, Colors.blue[400]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white24,
            child: Text(
              name[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Hello, $name!",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  "We hope you are feeling better today.",
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.4,
      crossAxisSpacing: 15,
      mainAxisSpacing: 15,
      children: [
        _actionCard(
          "AI Analysis",
          Icons.psychology,
          Colors.purple,
          () => Navigator.pushNamed(context, '/ai-diagnosis'),
        ),
        _actionCard(
          "My Cases",
          Icons.folder_shared,
          Colors.blue,
          () => Navigator.pushNamed(context, '/patient-consultations'),
        ),
        _actionCard(
          "Profile",
          Icons.manage_accounts,
          Colors.orange,
          () => Navigator.pushNamed(context, '/profile'),
        ),
        _actionCard(
          "Support",
          Icons.support_agent,
          Colors.teal,
          () => Navigator.pushNamed(context, '/support'),
        ),
      ],
    );
  }

  Widget _actionCard(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, VoidCallback onSeeAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        TextButton(
          onPressed: onSeeAll,
          child: Text("View All", style: TextStyle(color: Colors.blue[700])),
        ),
      ],
    );
  }

  Widget _buildRecentConsultationsList() {
    return FutureBuilder<List<dynamic>>(
      future: _recentConsultations,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: LinearProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Icon(Icons.history, color: Colors.grey[300], size: 50),
                  const SizedBox(height: 10),
                  const Text(
                    "No recent medical activities found.",
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }

        // عرض آخر 3 استشارات فقط في الداشبورد للترتيب
        final recentList = snapshot.data!.reversed.take(3).toList();

        return Column(
          children: recentList.map((data) => _consultationTile(data)).toList(),
        );
      },
    );
  }

  Widget _consultationTile(Map<String, dynamic> data) {
    String status = data['status']?.toString().toLowerCase() ?? 'pending';
    String id = data['id'].toString();
    String doctorName =
        data['doctorName'] ?? data['doctor_name'] ?? "Finding Specialist...";
    String diagnosis =
        data['aiDiagnosis'] ?? data['ai_diagnosis'] ?? 'Analyzing...';

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        onTap: () => _onTileTap(status, id, doctorName),
        leading: CircleAvatar(
          backgroundColor: _getStatusColor(status).withOpacity(0.1),
          child: Icon(_getStatusIcon(status), color: _getStatusColor(status)),
        ),
        title: Text(
          doctorName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              "AI: $diagnosis",
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
          ],
        ),
        trailing: status == 'pending'
            ? _buildPendingActions(id)
            : _buildStatusBadge(status),
      ),
    );
  }

  Widget _buildPendingActions(String id) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(
            Icons.delete_outline,
            color: Colors.redAccent,
            size: 22,
          ),
          onPressed: () => _cancelRequest(id),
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
            padding: const EdgeInsets.symmetric(horizontal: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            "Offers",
            style: TextStyle(color: Colors.white, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      case 'pending':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'active':
        return Icons.chat_outlined;
      case 'completed':
        return Icons.verified_user_outlined;
      case 'cancelled':
        return Icons.block_flipped;
      default:
        return Icons.timer_outlined;
    }
  }

  void _onTileTap(String status, String id, String doctorName) {
    if (status == 'pending') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OffersListScreen(consultationId: id),
        ),
      );
    } else {
      Navigator.pushNamed(
        context,
        '/patient-chat',
        arguments: {'consultationId': id, 'doctorName': doctorName},
      );
    }
  }

  Widget _buildDailyHealthTip() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.blue[100]!),
      ),
      child: ListTile(
        leading: const Icon(
          Icons.lightbulb_outline,
          color: Colors.amber,
          size: 35,
        ),
        title: const Text(
          "Skin Care Tip",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
        ),
        subtitle: const Text(
          "Always apply sunscreen before going out, even on cloudy days, to protect your skin from UV rays.",
          style: TextStyle(fontSize: 13),
        ),
      ),
    );
  }
}
