import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'package:easy_localization/easy_localization.dart';
import '../doctor/payment_screen.dart';

class OffersListScreen extends StatefulWidget {
  final String consultationId;

  const OffersListScreen({super.key, required this.consultationId});

  @override
  State<OffersListScreen> createState() => _OffersListScreenState();
}

class _OffersListScreenState extends State<OffersListScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<dynamic>> _offersFuture;

  @override
  void initState() {
    super.initState();
    _loadOffers();
  }

  // --- تحديث جلب العروض باستخدام الدالة الجديدة getOffersByConsultation ---
  void _loadOffers() {
    setState(() {
      // تم تغيير المسمى ليتوافق مع التوثيق المحدث
      _offersFuture = _apiService.getOffersByConsultation(
        widget.consultationId,
      );
    });
  }

  // Handle Request Cancelation
  Future<void> _handleCancelation(BuildContext context) async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            title: const Text("Confirm Cancelation"),
            content: const Text(
              "Are you sure you want to cancel this request? This will remove it from all available doctors.",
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
        // التأكد من وجود الدالة في ApiService لإلغاء الاستشارة
        await _apiService.cancelConsultation(widget.consultationId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Request cancelled successfully")),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Error: Unable to cancel request")),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Doctor Offers"),
        backgroundColor: Colors.green[700],
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever, color: Colors.white),
            tooltip: "Cancel Consultation",
            onPressed: () => _handleCancelation(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadOffers(),
        child: FutureBuilder<List<dynamic>>(
          future: _offersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text("Error loading offers: ${snapshot.error}"),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return _buildEmptyState();
            }

            return ListView.builder(
              padding: const EdgeInsets.all(15),
              itemCount: snapshot.data!.length,
              itemBuilder: (context, index) {
                var offer = snapshot.data![index];
                return _buildOfferCard(context, offer);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.hourglass_empty, size: 80, color: Colors.grey),
          const SizedBox(height: 20),
          Text(
            "Waiting for doctor offers...".tr(),
            style: const TextStyle(fontSize: 18, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildOfferCard(BuildContext context, Map<String, dynamic> data) {
    // استخراج البيانات بناءً على هيكلة الـ JSON المتوقعة من الباكايند
    final int price = data['price'] ?? 0;
    final String doctorName =
        data['doctor']?['name'] ?? data['doctor_name'] ?? "Specialist Doctor";
    final String note = data['note'] ?? "Professional Medical Consultation";
    final double rating =
        (data['doctor']?['rating'] ?? data['doctor_rating'] ?? 5.0).toDouble();
    final int completedCases =
        data['doctor']?['completed_cases'] ?? data['completed_cases'] ?? 0;

    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 30,
                backgroundColor: Colors.green[50],
                child: const Icon(Icons.person, color: Colors.green, size: 30),
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctorName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildDoctorStats(rating, completedCases),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(note),
              ),
              trailing: Text(
                "$price EGP",
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            const Divider(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _navigateToPayment(context, data),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  "Accept Offer and Pay",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoctorStats(double rating, int cases) {
    return Row(
      children: [
        Row(
          children: List.generate(
            5,
            (i) => Icon(
              i < rating.floor() ? Icons.star : Icons.star_border,
              color: Colors.amber,
              size: 14,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            "$cases Completed Cases",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Colors.blue[800],
            ),
          ),
        ),
      ],
    );
  }

  void _navigateToPayment(BuildContext context, Map<String, dynamic> data) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentScreen(
          consultationId: widget.consultationId,
          // التأكد من استخراج الـ ID الصحيح للدكتور من الـ Offer
          doctorId: (data['doctor_id'] ?? data['doctor']?['id'] ?? '')
              .toString(),
          doctorName:
              data['doctor']?['name'] ?? data['doctor_name'] ?? 'Doctor',
          amount: data['price'] ?? 0,
        ),
      ),
    );
  }
}
