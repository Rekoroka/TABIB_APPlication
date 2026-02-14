import 'dart:io';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http_parser/http_parser.dart';

// Global key for showing snackbars from anywhere in the app
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class ApiService {
  // Your latest Base URL
  static const String baseUrl =
      "https://arkansas-lindsay-repository-september.trycloudflare.com";

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 120),
      receiveTimeout: const Duration(seconds: 120),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
        'Accept-Language': 'en-US,en;q=0.9',
        'Accept-Encoding': 'gzip, deflate, br',
        'Connection': 'keep-alive',
      },
      responseType: ResponseType.plain,
      validateStatus: (status) => status != null && status < 500,
    ),
  );

  ApiService() {
    _initializeInterceptors();
    // ✅ تعطيل SSL verification (للـ development فقط)
    _dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.badCertificateCallback = (cert, host, port) => true;
        return client;
      },
    );
  }

  // --- Interceptors for Token & Error Management ---
  void _initializeInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await getToken();
          if (token != null && token.isNotEmpty) {
            options.headers["Authorization"] = "Bearer $token";
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          String errorMessage = _handleStatusCode(e.response?.statusCode);

          if (e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.receiveTimeout) {
            errorMessage =
                "Server took too long to respond. Please check your connection.";
          } else if (e.type == DioExceptionType.connectionError) {
            errorMessage =
                "Cannot connect to server. Check your internet connection.";
          }

          scaffoldMessengerKey.currentState?.showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: "Dismiss",
                textColor: Colors.white,
                onPressed: () {},
              ),
            ),
          );
          return handler.next(e);
        },
      ),
    );
  }

  String _handleStatusCode(int? statusCode) {
    switch (statusCode) {
      case 400:
        return "Bad Request. Please check your input.";
      case 401:
        return "Invalid credentials. Please try again.";
      case 403:
        return "Access forbidden.";
      case 404:
        return "Resource not found.";
      case 500:
        return "Server error. Please try again later.";
      case 502:
      case 503:
      case 504:
        return "Service unavailable. Please try again later.";
      default:
        return "Connection failed. Please try again.";
    }
  }

  // ✅ Safety function to process responses
  dynamic _processResponse(Response response) {
    try {
      final endpoint = response.requestOptions.path;
      debugPrint("📍 Processing response for: $endpoint");

      if (response.data == null) {
        debugPrint("⚠️ Response data is NULL for: $endpoint");
        return null;
      }

      String responseStr = response.data.toString().trim();

      if (responseStr.isEmpty) {
        debugPrint("⚠️ Response is EMPTY STRING for: $endpoint");
        debugPrint("⚠️ Status Code: ${response.statusCode}");
        debugPrint("⚠️ This endpoint returned nothing!");
        return null;
      }

      if (responseStr.toLowerCase().contains('<!doctype') ||
          responseStr.toLowerCase().contains('<html')) {
        debugPrint("❌ HTML response for: $endpoint");
        debugPrint(
          "Preview: ${responseStr.substring(0, responseStr.length > 100 ? 100 : responseStr.length)}",
        );
        return null;
      }

      try {
        final decoded = jsonDecode(responseStr);
        debugPrint("✅ JSON parsed successfully for: $endpoint");
        return decoded;
      } on FormatException catch (e) {
        debugPrint("=" * 80);
        debugPrint("❌ JSON PARSE ERROR!");
        debugPrint("=" * 80);
        debugPrint("Endpoint: $endpoint");
        debugPrint("Status Code: ${response.statusCode}");
        debugPrint("Error: $e");
        debugPrint("Response preview (first 200 chars):");
        debugPrint(
          responseStr.substring(
            0,
            responseStr.length > 200 ? 200 : responseStr.length,
          ),
        );
        debugPrint("=" * 80);
        // ⚠️ Return null instead of throwing
        return null;
      }
    } catch (e, stackTrace) {
      debugPrint("=" * 80);
      debugPrint("❌ FATAL ERROR in _processResponse");
      debugPrint("=" * 80);
      debugPrint("Endpoint: ${response.requestOptions.path}");
      debugPrint("Error: $e");
      debugPrint("Stack trace:");
      debugPrint(stackTrace.toString());
      debugPrint("=" * 80);
      // ⚠️ Return null instead of rethrowing
      return null;
    }
  }

  // ================= 1. Authentication Sector (Auth) =================

  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final response = await _dio.post(
        '/api/auth/login',
        data: jsonEncode({'email': email, 'password': password}),
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      final data = _processResponse(response);

      if (response.statusCode == 200 && data != null) {
        if (data['ok'] == true || data['token'] != null) {
          await saveUserData(
            data['token']?.toString(),
            data['user_type']?.toString() ?? data['userType']?.toString(),
          );
          return data;
        } else {
          scaffoldMessengerKey.currentState?.showSnackBar(
            SnackBar(
              content: Text(data['error']?.toString() ?? 'Login failed'),
              backgroundColor: Colors.orange,
            ),
          );
          return null;
        }
      } else if (response.statusCode == 401) {
        scaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text(
              data?['error']?.toString() ?? 'Invalid email or password',
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return null;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>> registerPatient(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.post(
        '/api/auth/register',
        data: jsonEncode(data),
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      return _processResponse(response) ?? {};
    } catch (e) {
      rethrow;
    }
  }

  Future<void> forgotPassword(String email) async {
    await _dio.post(
      '/api/auth/forgot-password',
      data: jsonEncode({'email': email}),
      options: Options(headers: {'Content-Type': 'application/json'}),
    );
  }

  Future<void> resetPassword(Map<String, dynamic> data) async {
    await _dio.post(
      '/api/auth/reset-password',
      data: jsonEncode(data),
      options: Options(headers: {'Content-Type': 'application/json'}),
    );
  }

  Future<void> resetPasswordRequest(String email) async =>
      await forgotPassword(email);

  // ================= 2. Skin Analysis & Cases Sector =================

  Future<Map<String, dynamic>> analyzeSkin(File imageFile) async {
    try {
      String fileName = imageFile.path.split('/').last;
      String extension = fileName.split('.').last.toLowerCase();
      MediaType mediaType = (extension == 'png')
          ? MediaType("image", "png")
          : MediaType("image", "jpeg");

      FormData formData = FormData.fromMap({
        "File": await MultipartFile.fromFile(
          imageFile.path,
          filename: fileName,
          contentType: mediaType,
        ),
      });

      final response = await _dio.post(
        '/api/skin/analyze',
        data: formData,
        options: Options(
          contentType: "multipart/form-data",
          responseType: ResponseType.json,
        ),
      );

      if (response.data != null) {
        return response.data is Map<String, dynamic> ? response.data : {};
      }
      return {};
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> runAIDiagnosis(
    File imageFile, [
    String? symptoms,
  ]) async => await analyzeSkin(imageFile);

  Future<String> uploadConsultationFile(
    String filePath,
    String consultationId,
  ) async {
    try {
      FormData formData = FormData.fromMap({
        "File": await MultipartFile.fromFile(
          filePath,
          contentType: MediaType("image", "jpeg"),
        ),
        "consultationId": consultationId,
      });

      final res = await _dio.post(
        '/api/skin/analyze',
        data: formData,
        options: Options(
          contentType: "multipart/form-data",
          responseType: ResponseType.json,
        ),
      );

      final data = res.data;
      return data?['image_url'] ?? "";
    } catch (e) {
      rethrow;
    }
  }

  Future<List<dynamic>> getMySkinRecords() async {
    try {
      final res = await _dio.get('/api/skin/my-records');
      final data = _processResponse(res);
      return (data is List) ? data : [];
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> createCase(Map<String, dynamic> data) async {
    try {
      final res = await _dio.post(
        '/api/Cases',
        data: jsonEncode(data),
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      return _processResponse(res) ?? {};
    } catch (e) {
      return {};
    }
  }

  Future<Map<String, dynamic>> getCaseById(String id) async {
    try {
      final res = await _dio.get('/api/Cases/$id');
      return _processResponse(res) ?? {};
    } catch (e) {
      return {};
    }
  }

  Future<List<dynamic>> getMyCases() async {
    try {
      final res = await _dio.get('/api/Cases/my');
      final data = _processResponse(res);
      return (data is List) ? data : [];
    } catch (e) {
      return [];
    }
  }

  // ================= 3. Consultations & Offers Sector =================

  Future<Map<String, dynamic>> requestConsultation(
    Map<String, dynamic> data,
  ) async {
    try {
      String? imagePath = data['image_path'] ?? data['image path'];

      FormData formData = FormData.fromMap({
        'AiDiagnosis':
            data['ai_diagnosis'] ?? data['ai diagnosis'] ?? 'Unknown',
        'Confidence': data['confidence']?.toString() ?? '0',
        'Status': data['status'] ?? 'pending',
        if (imagePath != null && imagePath.isNotEmpty)
          'File': await MultipartFile.fromFile(
            imagePath,
            filename: "consultation_request.jpg",
            contentType: MediaType("image", "jpeg"),
          ),
      });

      final response = await _dio.post(
        '/api/consultations/request',
        data: formData,
        options: Options(
          contentType: "multipart/form-data",
          responseType: ResponseType.json,
        ),
      );

      if (response.data != null) {
        return response.data is Map<String, dynamic>
            ? response.data
            : {"id": "0", "status": "error"};
      }
      return {"id": "0", "status": "error"};
    } catch (e) {
      rethrow;
    }
  }

  Future<List<dynamic>> getOpenConsultations() async {
    try {
      final res = await _dio.get('/api/consultations/open');
      final data = _processResponse(res);
      return (data is List) ? data : [];
    } catch (e) {
      return [];
    }
  }

  Future<List<dynamic>> getMyConsultations() async {
    try {
      final res = await _dio.get('/api/consultations/mine');
      final data = _processResponse(res);
      return (data is List) ? data : [];
    } catch (e) {
      return [];
    }
  }

  Future<void> submitOffer(
    String consultationId,
    Map<String, dynamic> offerData,
  ) async {
    try {
      if (offerData.containsKey('sessions')) {
        int sessions = offerData['sessions'] ?? 1;
        String originalNote =
            offerData['note'] ?? "Professional Medical Package";

        Map<String, dynamic> metadata = {
          "type": "CARE_PACKAGE",
          "total_sessions": sessions,
          "remaining_sessions": sessions,
        };

        offerData['note'] = "${jsonEncode(metadata)} || $originalNote";
      }

      await _dio.post(
        '/api/offers/$consultationId',
        data: jsonEncode(offerData),
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
    } catch (e) {
      rethrow;
    }
  }

  Map<String, dynamic> parseOfferMetadata(String rawNote) {
    if (rawNote.isEmpty || !rawNote.contains("||")) {
      return {"total_sessions": 1, "remaining_sessions": 1};
    }
    try {
      final String jsonPart = rawNote.split("||")[0].trim();
      return jsonDecode(jsonPart);
    } catch (e) {
      return {"total_sessions": 1, "remaining_sessions": 1};
    }
  }

  Future<void> deleteOffer(String offerId) async =>
      await _dio.delete('/api/offers/$offerId');

  Future<void> updateOffer(
    String offerId,
    Map<String, dynamic> offerData,
  ) async {
    await _dio.put(
      '/api/offers/$offerId',
      data: jsonEncode(offerData),
      options: Options(headers: {'Content-Type': 'application/json'}),
    );
  }

  Future<Map<String, dynamic>?> getMyOfferStatus(String consultationId) async {
    try {
      final response = await _dio.get(
        '/api/offers/consultation/$consultationId',
      );
      final data = _processResponse(response);
      if (data is List && data.isNotEmpty) return data[0];
      return (data is Map) ? data as Map<String, dynamic> : null;
    } catch (e) {
      return null;
    }
  }

  Future<void> selectOffer(String offerId) async =>
      await _dio.post('/api/offers/select/$offerId');

  Future<void> finalizeConsultation(String id, String advice) async {
    await _dio.post(
      '/api/consultations/$id/finalize',
      data: jsonEncode({'advice': advice}),
      options: Options(headers: {'Content-Type': 'application/json'}),
    );
  }

  Future<void> completeSessionAndNotify(
    String consultationId,
    int remaining,
  ) async {
    if (remaining <= 0) {
      await finalizeConsultation(
        consultationId,
        "Care package treatment completed.",
      );
    }
  }

  Future<Map<String, dynamic>> getConsultationDetails(String id) async {
    try {
      final res = await _dio.get('/api/consultations/$id');
      return _processResponse(res) ?? {};
    } catch (e) {
      return {};
    }
  }

  Future<List<dynamic>> getOffersByConsultation(String consultationId) async {
    try {
      final res = await _dio.get('/api/offers/consultation/$consultationId');
      final data = _processResponse(res);
      return (data is List) ? data : [];
    } catch (e) {
      return [];
    }
  }

  Future<void> cancelConsultation(String id) async =>
      await _dio.post('/api/consultations/$id/cancel');

  // ================= 4. Chat Sector =================

  Future<List<dynamic>> getChatMessages(String consultationId) async {
    try {
      final res = await _dio.get(
        '/api/chat/consultations/$consultationId/messages',
      );
      final data = _processResponse(res);
      return (data is List) ? data : [];
    } catch (e) {
      return [];
    }
  }

  Future<void> sendChatMessage(String consultationId, String text) async {
    await _dio.post(
      '/api/chat/consultations/$consultationId/messages',
      data: jsonEncode({'message': text}),
      options: Options(headers: {'Content-Type': 'application/json'}),
    );
  }

  Future<void> sendVoiceMessage(String consultationId, File voiceFile) async {
    FormData formData = FormData.fromMap({
      "voice": await MultipartFile.fromFile(voiceFile.path),
    });
    await _dio.post(
      '/api/chat/consultations/$consultationId/voice',
      data: formData,
      options: Options(contentType: "multipart/form-data"),
    );
  }

  // ================= 5. Profiles & Doctors Sector =================

  Future<void> registerDoctor(Map<String, dynamic> data, String path) async {
    FormData formData = FormData.fromMap({
      ...data,
      "syndicate_card": await MultipartFile.fromFile(
        path,
        filename: "doctor_card.jpg",
      ),
    });
    await _dio.post(
      '/api/doctors/register',
      data: formData,
      options: Options(contentType: "multipart/form-data"),
    );
  }

  Future<Map<String, dynamic>> getMyProfile(bool isDoctor) async {
    try {
      final res = await _dio.get(
        isDoctor ? '/api/doctors/me' : '/api/patient/me',
      );
      return _processResponse(res) ?? {};
    } catch (e) {
      return {};
    }
  }

  Future<Map<String, dynamic>?> getUserData() async =>
      await getMyProfile(false);

  Future<bool> updateUserProfile(Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final path = prefs.getString('user_type') == 'doctor'
          ? '/api/doctors/me'
          : '/api/patient/me';

      final response = await _dio.put(
        path,
        data: jsonEncode(data),
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ================= 6. Notifications, Payment, & Rating =================

  Future<List<dynamic>> getNotifications() async {
    try {
      final res = await _dio.get('/api/notifications');
      final data = _processResponse(res);
      return (data is List) ? data : [];
    } catch (e) {
      return [];
    }
  }

  Future<int> getUnreadNotificationsCount() async {
    try {
      final res = await _dio.get('/api/notifications/unread-count');
      final data = _processResponse(res);
      return data?['count'] ?? 0;
    } catch (e) {
      return 0;
    }
  }

  Future<void> markNotificationRead(String id) async =>
      await _dio.patch('/api/notifications/$id/read');

  Future<void> markAllNotificationsAsRead() async =>
      await _dio.patch('/api/notifications/read-all');

  Future<void> deleteNotification(String id) async =>
      await _dio.delete('/api/notifications/$id');

  Future<void> simulatePayment(String id, double amount) async {
    await _dio.post(
      '/api/payments/simulate',
      data: jsonEncode({'consultation_id': id, 'amount': amount}),
      options: Options(headers: {'Content-Type': 'application/json'}),
    );
  }

  Future<void> rateDoctor(String id, double rating, String comment) async {
    await _dio.post(
      '/api/reviews/consultations/$id/doctor',
      data: jsonEncode({'rating': rating, 'comment': comment}),
      options: Options(headers: {'Content-Type': 'application/json'}),
    );
  }

  Future<void> registerPushToken(String token) async {
    await _dio.post(
      '/api/push/register',
      data: jsonEncode({'token': token}),
      options: Options(headers: {'Content-Type': 'application/json'}),
    );
  }

  Future<List<dynamic>> getPendingDoctors() async {
    try {
      final res = await _dio.get('/api/admin/doctors/pending');
      final data = _processResponse(res);
      return (data is List) ? data : [];
    } catch (e) {
      return [];
    }
  }

  Future<void> approveDoctor(String id) async =>
      await _dio.post('/api/admin/doctors/approve/$id');

  // ================= Storage Helpers =================

  Future<void> saveUserData(String? token, String? userType) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token ?? '');
    await prefs.setString('user_type', userType ?? '');
  }

  Future<String?> getToken() async =>
      (await SharedPreferences.getInstance()).getString('auth_token');

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
