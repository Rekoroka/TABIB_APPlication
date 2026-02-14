import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:intl/intl.dart';
import 'package:dio/dio.dart';
import '../../services/api_service.dart';
import '../../widgets/app_background.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  // المتحكمات (Controllers)
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _dobController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // متغيرات الحالة (State)
  String _userType = 'doctor';
  String? _syndicateCardPath;
  String? _selectedSpecialization;
  bool _isLoading = false;
  bool _isLocating = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;

  // أعلام التحقق (Validation Flags)
  bool _has8Chars = false;
  bool _hasUppercase = false;
  bool _hasNumber = false;
  bool _passwordsMatch = false;

  final List<String> _specializations = [
    "Dermatology",
    "Surgery",
    "Pediatrics",
    "Internal Medicine",
    "General Practice",
  ];

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_validateInputs);
    _confirmPasswordController.addListener(_validateInputs);
  }

  void _validateInputs() {
    final pass = _passwordController.text;
    final confirm = _confirmPasswordController.text;
    if (mounted) {
      setState(() {
        _has8Chars = pass.length >= 8;
        _hasUppercase = pass.contains(RegExp(r'[A-Z]'));
        _hasNumber = pass.contains(RegExp(r'[0-9]'));
        _passwordsMatch = pass.isNotEmpty && pass == confirm;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _dobController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // --- دالة الإرسال الكاملة والمؤمنة ضد الكراش ---
  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_userType == 'doctor') {
      if (_selectedSpecialization == null || _syndicateCardPath == null) {
        _showError("Please complete all doctor requirements");
        return;
      }
    }

    if (!_has8Chars || !_hasUppercase || !_hasNumber || !_passwordsMatch) {
      _showError("Please satisfy all password requirements");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // تجهيز البيانات لمطابقة متطلبات سيرفر .NET (PascalCase)
      final Map<String, dynamic> data = {
        'FullName': _nameController.text.trim(),
        'Email': _emailController.text.trim(),
        'Phone': _phoneController.text.trim(),
        'Address': _addressController.text.trim(),
        'Dob': _dobController.text.trim(),
        'Password': _passwordController.text.trim(),
        'UserType': _userType,
        if (_userType == 'doctor') 'Specialization': _selectedSpecialization,
      };

      if (_userType == 'doctor') {
        await _apiService.registerDoctor(data, _syndicateCardPath!);
        if (mounted) _showPendingDialog();
      } else {
        await _apiService.registerPatient(data);
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/patient-dashboard');
        }
      }
    } on DioException catch (e) {
      // استخراج رسالة الخطأ بأمان (حل مشكلة String not a subtype of int)
      String errorMsg = "Registration failed";

      if (e.response?.data != null) {
        var responseData = e.response!.data;
        if (responseData is Map) {
          errorMsg =
              responseData['message'] ??
              responseData['error'] ??
              "Validation error";
        } else if (responseData is List) {
          // التعامل مع قائمة الأخطاء في حال أرسلها السيرفر
          errorMsg = responseData.isNotEmpty
              ? responseData[0].toString()
              : "Error occurred";
        } else {
          errorMsg = responseData.toString();
        }
      }

      _showError(errorMsg);
      print("Full Debug Error: ${e.response?.data}");
    } catch (e) {
      _showError("An unexpected error occurred.");
      print("Unexpected error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- دوال المساعدة للواجهة ---
  Future<void> _selectDate(BuildContext context) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _dobController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLocating = true);
    try {
      LocationPermission permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        Position pos = await Geolocator.getCurrentPosition();
        List<Placemark> marks = await placemarkFromCoordinates(
          pos.latitude,
          pos.longitude,
        );
        if (marks.isNotEmpty) {
          setState(() {
            _addressController.text =
                "${marks[0].street}, ${marks[0].locality}";
          });
        }
      }
    } catch (e) {
      _showError("Could not fetch location");
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          AppBackground(child: Container()),
          Container(color: Colors.black.withOpacity(0.50)),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    const SizedBox(height: 30),
                    const Text(
                      "Create Account",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 30),
                    _buildTypeToggle(),
                    const SizedBox(height: 25),
                    _buildGlassField(
                      _nameController,
                      "Full Name",
                      Icons.person,
                    ),
                    _buildGlassField(_emailController, "Email", Icons.email),
                    _buildGlassField(_phoneController, "Phone", Icons.phone),
                    _buildAddressField(),
                    _buildDateField(),
                    if (_userType == 'doctor') ...[
                      const Divider(color: Colors.white24, height: 30),
                      _buildSpecializationDropdown(),
                      const SizedBox(height: 15),
                      _buildUploadBox(),
                    ],
                    const SizedBox(height: 15),
                    _buildPasswordField(
                      _passwordController,
                      "Password",
                      _obscurePass,
                      (v) => setState(() => _obscurePass = v),
                    ),
                    const SizedBox(height: 10),
                    _buildValidationReq("8+ characters", _has8Chars),
                    _buildValidationReq("One uppercase letter", _hasUppercase),
                    _buildValidationReq("One number", _hasNumber),
                    const SizedBox(height: 15),
                    _buildPasswordField(
                      _confirmPasswordController,
                      "Confirm Password",
                      _obscureConfirm,
                      (v) => setState(() => _obscureConfirm = v),
                    ),
                    const SizedBox(height: 10),
                    _buildValidationReq("Passwords match", _passwordsMatch),
                    const SizedBox(height: 40),
                    _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : _buildMainButton(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- بناء عناصر واجهة المستخدم ---
  Widget _buildGlassField(
    TextEditingController ctrl,
    String hint,
    IconData icon,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
      ),
      child: TextFormField(
        controller: ctrl,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: Colors.white70),
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white60),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(18),
        ),
        validator: (v) =>
            (v == null || v.isEmpty) ? "This field is required" : null,
      ),
    );
  }

  Widget _buildDateField() => GestureDetector(
    onTap: () => _selectDate(context),
    child: AbsorbPointer(
      child: _buildGlassField(
        _dobController,
        "Date of Birth",
        Icons.calendar_today,
      ),
    ),
  );

  Widget _buildAddressField() {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
      ),
      child: TextFormField(
        controller: _addressController,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.location_on, color: Colors.white70),
          suffixIcon: _isLocating
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.greenAccent,
                  ),
                )
              : IconButton(
                  icon: const Icon(
                    Icons.my_location,
                    color: Colors.greenAccent,
                  ),
                  onPressed: _getCurrentLocation,
                ),
          hintText: "Address",
          hintStyle: const TextStyle(color: Colors.white60),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(18),
        ),
        validator: (v) =>
            (v == null || v.isEmpty) ? "Address is required" : null,
      ),
    );
  }

  Widget _buildPasswordField(
    TextEditingController ctrl,
    String hint,
    bool obscure,
    Function(bool) onToggle,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
      ),
      child: TextFormField(
        controller: ctrl,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.lock, color: Colors.white70),
          suffixIcon: IconButton(
            icon: Icon(
              obscure ? Icons.visibility_off : Icons.visibility,
              color: Colors.white70,
            ),
            onPressed: () => onToggle(!obscure),
          ),
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white60),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(18),
        ),
        validator: (v) =>
            (v == null || v.isEmpty) ? "Password is required" : null,
      ),
    );
  }

  Widget _buildValidationReq(String label, bool isMet) {
    return Padding(
      padding: const EdgeInsets.only(left: 15, bottom: 6),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle : Icons.cancel,
            size: 16,
            color: isMet
                ? Colors.greenAccent
                : Colors.redAccent.withOpacity(0.6),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isMet ? Colors.greenAccent : Colors.white60,
              fontWeight: isMet ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecializationDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedSpecialization,
          hint: const Text(
            "Select Specialization",
            style: TextStyle(color: Colors.white60),
          ),
          isExpanded: true,
          dropdownColor: Colors.grey[900],
          items: _specializations
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(s, style: const TextStyle(color: Colors.white)),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _selectedSpecialization = v),
        ),
      ),
    );
  }

  Widget _buildUploadBox() {
    return InkWell(
      onTap: () async {
        final img = await ImagePicker().pickImage(source: ImageSource.gallery);
        if (img != null) setState(() => _syndicateCardPath = img.path);
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: _syndicateCardPath != null
                ? Colors.greenAccent
                : Colors.white24,
          ),
        ),
        child: Row(
          children: [
            Icon(
              _syndicateCardPath == null
                  ? Icons.upload_file
                  : Icons.check_circle,
              color: _syndicateCardPath == null
                  ? Colors.white70
                  : Colors.greenAccent,
            ),
            const SizedBox(width: 12),
            Text(
              _syndicateCardPath == null
                  ? "Upload Syndicate Card"
                  : "Card Selected ✅",
              style: const TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeToggle() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          _toggleBtn("Patient", Icons.person),
          _toggleBtn("Doctor", Icons.medical_services),
        ],
      ),
    );
  }

  Widget _toggleBtn(String label, IconData icon) {
    bool isSelected = _userType == label.toLowerCase();
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _userType = label.toLowerCase()),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.green.shade700 : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green[700],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        onPressed: _submit,
        child: const Text(
          "Create Account",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _showPendingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          "Under Review",
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          "Your details are being verified.",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
            child: const Text(
              "OK",
              style: TextStyle(color: Colors.greenAccent),
            ),
          ),
        ],
      ),
    );
  }
}
