import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class UserProvider with ChangeNotifier {
  Map<String, dynamic>? _userData;
  final ApiService _apiService = ApiService();

  Map<String, dynamic>? get userData => _userData;

  // دالة لجلب البيانات وتحديث كل الشاشات
  Future<void> fetchUser() async {
    try {
      // 1. نجيب نوع المستخدم المخزن في الجهاز (مريض ولا دكتور)
      final prefs = await SharedPreferences.getInstance();
      final String? userType = prefs.getString('user_type');

      // 2. نحدد هل هو دكتور بناءً على النوع المخزن
      bool isDoctor = (userType == 'doctor');

      // 3. نستدعي الدالة المحدثة في ApiService اللي بكلم الروابط الجديدة
      // الرابط للمريض هو /api/patient/me والرابط للدكتور هو /api/doctors/me
      _userData = await _apiService.getMyProfile(isDoctor);

      // 4. نبلغ الشاشات إن البيانات وصلت عشان تتحدث
      notifyListeners();
    } catch (e) {
      print("Error fetching user data: $e");
      // هنا الـ Interceptor اللي عملناه في الـ ApiService هيطلع SnackBar تلقائياً لو فيه مشكلة
    }
  }

  // مسح البيانات عند تسجيل الخروج
  void clearUser() {
    _userData = null;
    notifyListeners();
  }
}
