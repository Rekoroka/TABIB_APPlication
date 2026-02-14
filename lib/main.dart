import 'package:final_tabib/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_router.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Global Error Handler - يمسك كل الأخطاء
  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('=' * 80);
    debugPrint('❌ FLUTTER ERROR CAUGHT');
    debugPrint('=' * 80);
    debugPrint('Error: ${details.exception}');
    debugPrint('Library: ${details.library}');
    debugPrint('Context: ${details.context}');
    debugPrint('-' * 80);
    debugPrint('Stack trace:');
    debugPrint(details.stack.toString());
    debugPrint('=' * 80);
  };

  await EasyLocalization.ensureInitialized();

  // ✅ مؤقتاً: امسح البيانات عشان نختبر من جديد
  final prefs = await SharedPreferences.getInstance();
  // await prefs.clear(); // 👈 فك التعليق عن السطر ده لو عايز تمسح البيانات

  final String? token = prefs.getString('auth_token');
  final String? userType = prefs.getString('user_type');

  debugPrint('🔍 Token exists: ${token != null}');
  debugPrint('🔍 User type: $userType');

  // ✅ دايماً ابدأ من Welcome للاختبار
  String initialRoute = '/welcome';

  // ✅ بس لو في token صحيح، روح للـ Dashboard
  if (token != null && token.isNotEmpty) {
    debugPrint('⚠️ Token found, will attempt dashboard navigation');
    initialRoute = (userType == 'doctor')
        ? '/doctor-dashboard'
        : '/patient-dashboard';
  }

  debugPrint('🚀 Starting app with route: $initialRoute');

  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => UserProvider())],
      child: EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('ar')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        child: MyApp(initialRoute: initialRoute),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  final String initialRoute;
  const MyApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      title: 'TABIB - Medical App',
      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1B5E20),
          centerTitle: true,
          elevation: 0,
        ),
      ),
      onGenerateRoute: AppRouter.generateRoute,
      initialRoute: initialRoute,
      // ✅ Builder to wrap the entire app in an error boundary
      builder: (context, widget) {
        ErrorWidget.builder = (FlutterErrorDetails errorDetails) {
          debugPrint('🔴 ErrorWidget displayed for: ${errorDetails.exception}');

          return Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 80,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Oops! Something went wrong',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      errorDetails.exception.toString(),
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: () async {
                        // امسح البيانات وارجع للـ Welcome
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.clear();

                        if (context.mounted) {
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            '/welcome',
                            (route) => false,
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1B5E20),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 15,
                        ),
                      ),
                      child: const Text(
                        'Go to Home',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        };
        return widget!;
      },
    );
  }
}
