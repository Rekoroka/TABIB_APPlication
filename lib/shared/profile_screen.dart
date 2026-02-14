import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _apiService = ApiService();

  // تعریف متغير لجلب بيانات المستخدم في المستقبل
  late Future<Map<String, dynamic>?> _userDataFuture;

  // نوع المستخدم (مريض أو طبيب)
  String _userType = 'patient';

  @override
  void initState() {
    super.initState();
    // إسناد القيمة فوراً هنا لتجنب خطأ LateInitializationError
    _userDataFuture = _loadProfileData();
  }

  // دالة لجلب بيانات الملف الشخصي
  Future<Map<String, dynamic>?> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    final type = prefs.getString('user type') ?? 'patient';

    if (mounted) {
      setState(() {
        _userType = type;
      });
    }

    // إرجاع طلب الـ API مباشرة
    return _apiService.getMyProfile(type == 'doctor');
  }

  // إعادة تحميل البيانات يدوياً
  void _refreshData() {
    setState(() {
      _userDataFuture = _loadProfileData();
    });
  }

  // تسجيل الخروج من الحساب
  Future<void> _handleLogout(BuildContext context) async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            title: Text("logout.confirm_title".tr()),
            content: Text("logout.confirm_msg".tr()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text("cancel".tr()),
              ),
              TextButton(
                onPressed: () async {
                  await _apiService.logout();
                  if (context.mounted) {
                    Navigator.of(
                      context,
                    ).pushNamedAndRemoveUntil('/login', (route) => false);
                  }
                },
                child: Text(
                  "logout".tr(),
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("title".tr()),
        centerTitle: true,
        elevation: 0,
        backgroundColor: _userType == 'doctor'
            ? Colors.green[800]
            : Colors.blue[800],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _refreshData();
        },
        child: FutureBuilder<Map<String, dynamic>?>(
          future: _userDataFuture,
          builder: (context, snapshot) {
            // عرض مؤشر التحميل
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            // معالجة الأخطاء
            if (snapshot.hasError ||
                !snapshot.hasData ||
                snapshot.data == null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 50,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 10),
                    Text("load error".tr()),
                    TextButton(
                      onPressed: _refreshData,
                      child: Text("retry".tr()),
                    ),
                  ],
                ),
              );
            }

            final data = snapshot.data!;
            final bool isDoctor = _userType == 'doctor';
            final Color themeColor = isDoctor
                ? Colors.green[700]!
                : Colors.blue[700]!;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  _buildHeader(context, data, themeColor),
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle("settings section".tr()),
                        _buildLanguageTile(context),
                        const SizedBox(height: 25),
                        _buildSectionTitle("info section".tr()),
                        _buildProfileTile(
                          "full name".tr(),
                          data['fullName'] ?? data['name'] ?? "N/A",
                          Icons.person_outline,
                          themeColor,
                          data,
                        ),
                        _buildProfileTile(
                          "profile.email".tr(),
                          data['email'] ?? "N/A",
                          Icons.email_outlined,
                          themeColor,
                          data,
                        ),
                        _buildProfileTile(
                          "profile.phone".tr(),
                          data['phone'] ?? "add phone".tr(),
                          Icons.phone_android,
                          themeColor,
                          data,
                        ),
                        _buildProfileTile(
                          "profile.address".tr(),
                          data['address'] ?? "add address".tr(),
                          Icons.location_on_outlined,
                          themeColor,
                          data,
                        ),

                        if (isDoctor) ...[
                          const SizedBox(height: 25),
                          _buildSectionTitle(
                            "profile professional section".tr(),
                          ),
                          _buildProfileTile(
                            "profile specialization".tr(),
                            data['specialization'] ?? "N/A",
                            Icons.medical_services_outlined,
                            themeColor,
                            data,
                          ),
                        ],

                        const SizedBox(height: 40),
                        _buildLogoutButton(context),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // رأس الملف الشخصي
  Widget _buildHeader(
    BuildContext context,
    Map<String, dynamic> data,
    Color color,
  ) {
    String name = data['fullName'] ?? data['name'] ?? "User";
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(35),
          bottomRight: Radius.circular(35),
        ),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 55,
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: Colors.grey[200],
                  backgroundImage:
                      (data['profileImage'] != null ||
                          data['profile image'] != null)
                      ? NetworkImage(
                          data['profileImage'] ?? data['profile image'],
                        )
                      : NetworkImage(
                              "https://ui-avatars.com/api/?name=$name&background=random&color=fff",
                            )
                            as ImageProvider,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pushNamed(
                  context,
                  '/edit-profile',
                  arguments: data,
                ).then((_) => _refreshData()),
                child: const CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.orange,
                  child: Icon(Icons.edit, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _userType.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // عنوان الأقسام
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 5),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.blueGrey,
        ),
      ),
    );
  }

  // عناصر الملف الشخصي
  Widget _buildProfileTile(
    String label,
    String value,
    IconData icon,
    Color color,
    Map<String, dynamic> data,
  ) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.grey[100]!),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        subtitle: Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 12,
          color: Colors.grey,
        ),
        onTap: () => Navigator.pushNamed(
          context,
          '/edit-profile',
          arguments: data,
        ).then((_) => _refreshData()),
      ),
    );
  }

  // تنظیمات زبان
  // إعدادات اللغة
  Widget _buildLanguageTile(BuildContext context) {
    bool isArabic = context.locale == const Locale('ar');
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.grey[100]!),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.language, color: Colors.orange, size: 20),
        ),
        title: Text(
          "language".tr(),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isArabic ? "العربية" : "English",
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const Icon(Icons.swap_horiz, size: 18, color: Colors.grey),
          ],
        ),
        onTap: () {
          context.setLocale(isArabic ? const Locale('en') : const Locale('ar'));
        },
      ),
    );
  }

  // دکمه خروج
  // زر تسجيل الخروج
  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _handleLogout(context),
        icon: const Icon(Icons.logout_rounded),
        label: Text(
          "logout".tr(),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red[700],
          side: BorderSide(color: Colors.red[300]!, width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }
}
