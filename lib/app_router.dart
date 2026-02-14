import 'package:final_tabib/screens/shared/support.dart';
import 'package:flutter/material.dart';
// استيراد كافة الشاشات
import '../screens/auth/welcome_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/shared/profile_screen.dart';
import '../screens/shared/edit_profile_screen.dart';
import '../screens/patient/patient_dashboard_screen.dart';
import '../screens/patient/patient_consultations_screen.dart';
import '../screens/patient/patient_chat_screen.dart';
import '../screens/patient/ai_diagnosis_screen.dart';
import '../screens/patient/result_screen.dart';
import '../screens/doctor/doctor_dashboard_screen.dart';
import '../screens/doctor/doctor_consultations_screen.dart';
import '../screens/doctor/doctor_chat_screen.dart';
import '../screens/doctor/available_requests_screen.dart';
import 'screens/patient/offers_list_screen.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    // استلام البيانات المرسلة مع المسار (Arguments)
    final args = settings.arguments;

    switch (settings.name) {
      case '/':
      case '/welcome':
        return MaterialPageRoute(builder: (_) => const WelcomeScreen());

      case '/login':
        return MaterialPageRoute(builder: (_) => const LoginScreen());

      case '/signup':
        return MaterialPageRoute(builder: (_) => const SignUpScreen());

      case '/forgot-password':
        return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());

      case '/patient-dashboard':
        return MaterialPageRoute(
          builder: (_) => const PatientDashboardScreen(),
        );

      case '/doctor-dashboard':
        return MaterialPageRoute(builder: (_) => const DoctorDashboardScreen());

      case '/profile':
        return MaterialPageRoute(builder: (_) => const ProfileScreen());
      case '/support':
        return MaterialPageRoute(builder: (_) => const SupportScreen());

      case '/edit-profile':
        if (args is Map<String, dynamic>) {
          return MaterialPageRoute(
            builder: (_) => EditProfileScreen(userData: args),
          );
        }
        return _errorRoute();

      case '/ai-diagnosis':
        return MaterialPageRoute(builder: (_) => const AIDiagnosisScreen());

      case '/result':
        if (args is Map<String, dynamic>) {
          return MaterialPageRoute(
            builder: (_) => ResultScreen(
              status: args['status'],
              diseaseName: args['diseaseName'],
              confidence: args['confidence'],
              imagePath: args['imagePath'],
            ),
          );
        }
        return _errorRoute();

      case '/patient-consultations':
        return MaterialPageRoute(
          builder: (_) => const PatientConsultationsScreen(),
        );

      case '/doctor-consultations':
        return MaterialPageRoute(
          builder: (_) => const DoctorConsultationsScreen(),
        );

      case '/available-requests':
        return MaterialPageRoute(
          builder: (_) => const AvailableRequestsScreen(),
        );

      case '/offers-list':
        if (args is String) {
          return MaterialPageRoute(
            builder: (_) => OffersListScreen(consultationId: args),
          );
        }
        return _errorRoute();

      case '/patient-chat':
        if (args is Map<String, dynamic>) {
          return MaterialPageRoute(
            builder: (_) => PatientChatScreen(
              consultationId: args['consultationId'],
              doctorName: args['doctorName'],
            ),
          );
        }
        return _errorRoute();

      case '/doctor-chat':
        if (args is Map<String, dynamic>) {
          return MaterialPageRoute(
            builder: (_) => DoctorChatScreen(
              consultationId: args['consultationId'],
              patientName: args['patientName'],
            ),
          );
        }
        return _errorRoute();

      default:
        return _errorRoute();
    }
  }

  static Route<dynamic> _errorRoute() {
    return MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text("Error")),
        body: const Center(child: Text("Route Not Found!")),
      ),
    );
  }
}
