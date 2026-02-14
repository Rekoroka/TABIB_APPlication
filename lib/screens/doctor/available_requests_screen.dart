import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'send_bid_screen.dart';

class AvailableRequestsScreen extends StatefulWidget {
  const AvailableRequestsScreen({super.key});

  @override
  State<AvailableRequestsScreen> createState() =>
      _AvailableRequestsScreenState();
}

class _AvailableRequestsScreenState extends State<AvailableRequestsScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<dynamic>> _availableRequests;

  @override
  void initState() {
    super.initState();
    _refreshRequests();
  }

  // --- تحديث جلب البيانات ليطابق المسار /api/consultations/open في التوثيق ---
  void _refreshRequests() {
    setState(() {
      // تم تغيير الدالة لتطابق المسار الجديد
      _availableRequests = _apiService.getOpenConsultations();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Available Patient Requests"),
        backgroundColor: Colors.green[800], // تم توحيد اللون الأخضر الطبي
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshRequests,
          ),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _availableRequests,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildErrorState();
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              var request = snapshot.data![index];
              String consultationId = request['id'].toString();

              // فحص إذا كان الطبيب قد أرسل عرضاً سابقاً لهذه الحالة [cite: 28]
              return FutureBuilder<Map<String, dynamic>?>(
                // استخدام دالة فحص العروض من التوثيق الجديد
                future: _apiService.getMyOfferStatus(consultationId),
                builder: (context, offerSnapshot) {
                  bool hasBid =
                      offerSnapshot.hasData && offerSnapshot.data != null;

                  return Card(
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: hasBid
                          ? const BorderSide(color: Colors.green, width: 1.5)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: CircleAvatar(
                        backgroundColor: hasBid
                            ? Colors.green[100]
                            : Colors.blue[100],
                        child: Icon(
                          hasBid
                              ? Icons.check_circle
                              : Icons.medical_information,
                          color: hasBid ? Colors.green[800] : Colors.blue[800],
                        ),
                      ),
                      title: Text(
                        "Case #${request['id']}", // استخدام المعرف من الباكايند [cite: 31]
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            "AI Result: ${request['ai diagnosis'] ?? 'Pending'}",
                          ),
                          Text(
                            "Confidence: ${((request['confidence'] ?? 0) * 100).toStringAsFixed(1)}%",
                          ),
                          if (hasBid) ...[
                            const SizedBox(height: 5),
                            const Text(
                              "Your offer is active ✅",
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        // الانتقال لتقديم العرض (المسار /api/offers/{consultationId})
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                SendBidScreen(consultationId: consultationId),
                          ),
                        ).then((_) => _refreshRequests());
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  // --- الحالات الفارغة والأخطاء لم تتغير برمجياً ---
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            "No available requests for bidding now",
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off, size: 60, color: Colors.red),
          const SizedBox(height: 16),
          const Text("Connection Error. Please refresh."),
          TextButton(
            onPressed: _refreshRequests,
            child: const Text("Refresh Now"),
          ),
        ],
      ),
    );
  }
}
