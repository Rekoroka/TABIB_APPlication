import 'package:flutter/material.dart';
import '../../services/api_service.dart';
//import 'package:easy_localization/easy_localization.dart';
import 'package:timeago/timeago.dart' as timeago;

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<dynamic>> _notificationsFuture;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  void _loadNotifications() {
    setState(() {
      _notificationsFuture = _apiService.getNotifications();
    });
  }

  // --- تحديث الإشعار كـ "مقروء" عند الضغط عليه ---
  Future<void> _handleNotificationTap(Map<String, dynamic> notification) async {
    try {
      await _apiService.markNotificationRead(notification['id'].toString());

      // توجيه المستخدم حسب نوع الإشعار (لو الباكايند باعت نوع)
      if (notification['type'] == 'new_offer') {
        Navigator.pushNamed(context, '/patient-consultations');
      } else if (notification['type'] == 'chat_message') {
        Navigator.pushNamed(
          context,
          '/patient-chat',
          arguments: {
            'consultationId': notification['data']['consultation_id'],
            'doctorName': 'Doctor',
          },
        );
      }

      _loadNotifications(); // تحديث القائمة
    } catch (e) {
      debugPrint("Error marking read: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Notifications"),
        backgroundColor: Colors.blue[700],
        centerTitle: true,
        actions: [
          // زر لمسح كل الإشعارات أو جعلها مقروءة
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: "Mark all as read",
            onPressed: () async {
              await _apiService.markAllNotificationsAsRead();
              _loadNotifications();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadNotifications(),
        child: FutureBuilder<List<dynamic>>(
          future: _notificationsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return _buildEmptyState();
            }

            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: snapshot.data!.length,
              itemBuilder: (context, index) {
                final item = snapshot.data![index];
                bool isRead = item['read_at'] != null;

                return _buildNotificationItem(item, isRead);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildNotificationItem(Map<String, dynamic> item, bool isRead) {
    return Card(
      elevation: isRead ? 0 : 2,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: isRead ? BorderSide(color: Colors.grey[200]!) : BorderSide.none,
      ),
      color: isRead ? Colors.white : Colors.blue[50],
      child: ListTile(
        onTap: () => _handleNotificationTap(item),
        leading: CircleAvatar(
          backgroundColor: isRead ? Colors.grey[200] : Colors.blue[100],
          child: Icon(
            _getIcon(item['type']),
            color: isRead ? Colors.grey : Colors.blue[800],
            size: 20,
          ),
        ),
        title: Text(
          item['title'] ?? "New Update",
          style: TextStyle(
            fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
            fontSize: 14,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item['message'] ?? "", style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 5),
            Text(
              timeago.format(DateTime.parse(item['created_at'])),
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ],
        ),
        trailing: !isRead
            ? const Icon(Icons.circle, color: Colors.blue, size: 12)
            : null,
      ),
    );
  }

  IconData _getIcon(String? type) {
    switch (type) {
      case 'new_offer':
        return Icons.local_offer_outlined;
      case 'chat_message':
        return Icons.chat_outlined;
      case 'payment_success':
        return Icons.check_circle_outline;
      default:
        return Icons.notifications_none;
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 80,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 15),
          const Text(
            "No notifications yet",
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
