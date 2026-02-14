import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'package:easy_localization/easy_localization.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  const EditProfileScreen({super.key, required this.userData});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _specialtyController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // تهيئة المتحكمات بالبيانات الحالية القادمة من السيرفر
    _nameController = TextEditingController(
      text: widget.userData['name'] ?? "",
    );
    _phoneController = TextEditingController(
      text: widget.userData['phone'] ?? "",
    );
    _addressController = TextEditingController(
      text: widget.userData['address'] ?? "",
    );
    _specialtyController = TextEditingController(
      text:
          widget.userData['specialization'] ??
          widget.userData['specialty'] ??
          "",
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _specialtyController.dispose();
    super.dispose();
  }

  // --- منطق تحديث الملف الشخصي عبر الـ API ---
  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      Map<String, dynamic> updatedData = {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
      };

      // إضافة التخصص فقط إذا كان المستخدم طبيباً
      if (widget.userData['user_type'] == 'doctor') {
        updatedData['specialization'] = _specialtyController.text.trim();
      }

      // استدعاء الدالة التي أضفناها في ApiService
      bool success = await _apiService.updateUserProfile(updatedData);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("profile.update_success".tr()),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(
          context,
          true,
        ); // العودة مع تفعيل التحديث في الشاشة السابقة
      } else {
        throw Exception("Failed to update profile");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDoctor = widget.userData['user type'] == 'doctor';
    final Color themeColor = isDoctor ? Colors.green[700]! : Colors.blue[700]!;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("edit profile".tr()),
        backgroundColor: themeColor,
        centerTitle: true,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: themeColor))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildProfileAvatar(themeColor),
                    const SizedBox(height: 30),
                    _buildTextField(
                      _nameController,
                      "full name".tr(),
                      Icons.person,
                      themeColor,
                    ),
                    const SizedBox(height: 15),
                    _buildTextField(
                      _phoneController,
                      "phone".tr(),
                      Icons.phone,
                      themeColor,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 15),
                    _buildTextField(
                      _addressController,
                      "profile.address".tr(),
                      Icons.location_on,
                      themeColor,
                    ),
                    if (isDoctor) ...[
                      const SizedBox(height: 15),
                      _buildTextField(
                        _specialtyController,
                        "profile.specialization".tr(),
                        Icons.medical_services,
                        themeColor,
                      ),
                    ],
                    const SizedBox(height: 40),
                    _buildSaveButton(themeColor),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildProfileAvatar(Color color) {
    String name = widget.userData['name'] ?? "U";
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        CircleAvatar(
          radius: 55,
          backgroundColor: color.withOpacity(0.1),
          backgroundImage: NetworkImage(
            "https://ui-avatars.com/api/?name=$name&background=f0f0f0&color=${color.value.toRadixString(16).substring(2)}",
          ),
        ),
        CircleAvatar(
          radius: 18,
          backgroundColor: color,
          child: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
        ),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon,
    Color color, {
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: color),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: color, width: 1.5),
        ),
      ),
      validator: (value) =>
          (value == null || value.isEmpty) ? "required".tr() : null,
    );
  }

  Widget _buildSaveButton(Color color) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _updateProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 2,
        ),
        child: Text(
          "save changes".tr(),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
