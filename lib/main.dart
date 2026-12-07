import 'package:flutter/material.dart';

import 'notification_service.dart';
import 'biometric_lock_page.dart';
import 'login_page.dart';
import 'dashboard_page.dart';
import 'home_page.dart';
import 'seller_page.dart';
import 'owner_page.dart';
import 'landing.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ─── Init NotificationService (siap dari awal) ───
  try {
    await NotificationService().init();
    await NotificationService().requestPermission();
  } catch (e) {
    debugPrint('[MAIN] NotificationService init error: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // ─── Palet Neo-Brutalism (global) ───
  static const Color _bg = Color(0xFFF4F4F0);
  static const Color _black = Color(0xFF000000);
  static const Color _yellow = Color(0xFFFFD600);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SYAHID PROJECT V5',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        fontFamily: 'ShareTechMono',
        scaffoldBackgroundColor: _bg,
        colorScheme: const ColorScheme.light(
          primary: _yellow,
          onPrimary: _black,
          secondary: Color(0xFFFF4081),
          surface: Color(0xFFFFFFFF),
          onSurface: _black,
          error: Color(0xFFFF1744),
          onError: Color(0xFFFFFFFF),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: _black,
          elevation: 0,
          centerTitle: false,
          shape: Border(
            bottom: BorderSide(color: _black, width: 4),
          ),
          titleTextStyle: TextStyle(
            color: _black,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            fontFamily: 'Orbitron',
            letterSpacing: 1.2,
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _yellow,
          contentTextStyle: const TextStyle(
            color: _black,
            fontFamily: 'ShareTechMono',
            fontWeight: FontWeight.bold,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: const BorderSide(color: _black, width: 3),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: _black, width: 4),
          ),
          titleTextStyle: const TextStyle(
            color: _black,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            fontFamily: 'Orbitron',
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: _black, width: 3),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: _black, width: 3),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: _black, width: 3),
          ),
          labelStyle: const TextStyle(
            color: _black,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            fontFamily: 'Orbitron',
          ),
          hintStyle: const TextStyle(
            color: Color(0xFF888888),
            fontFamily: 'ShareTechMono',
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: _yellow,
            foregroundColor: _black,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
              side: const BorderSide(color: _black, width: 3),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Orbitron',
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: _black,
            textStyle: const TextStyle(
              fontFamily: 'Orbitron',
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: _black,
          thickness: 2,
          space: 2,
        ),
        splashFactory: NoSplash.splashFactory,
      ),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/':
            return MaterialPageRoute(
              builder: (_) => const BiometricLockPage(),
            );
          case '/landing':
            return MaterialPageRoute(
              builder: (_) => const LandingPage(),
            );
          case '/login':
            return MaterialPageRoute(
              builder: (_) => const LoginPage(),
            );
          case '/dashboard':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (_) => DashboardPage(
                username: args['username'],
                password: args['password'],
                role: args['role'],
                sessionKey: args['sessionKey'] ?? args['key'],
                expiredDate: args['expiredDate'],
                listBug: List<Map<String, dynamic>>.from(args['listBug'] ?? []),
                listDoos:
                    List<Map<String, dynamic>>.from(args['listDoos'] ?? []),
                news: List<Map<String, dynamic>>.from(args['news'] ?? []),
              ),
            );
          case '/home':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (_) => HomePage(
                username: args['username'],
                password: args['password'],
                listBug: List<Map<String, dynamic>>.from(args['listBug'] ?? []),
                role: args['role'],
                expiredDate: args['expiredDate'],
                sessionKey: args['sessionKey'] ?? args['key'],
              ),
            );
          case '/seller':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (_) => SellerPage(
                keyToken: args['keyToken'] ?? args['key'],
              ),
            );
          case '/owner':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (_) => OwnerPage(
                sessionKey: args['sessionKey'] ?? args['key'],
                username: args['username'],
              ),
            );
          default:
            return MaterialPageRoute(
              builder: (_) => const Scaffold(
                body: Center(
                  child: Text(
                    "404 - Not Found",
                    style: TextStyle(color: Colors.black),
                  ),
                ),
              ),
            );
        }
      },
    );
  }
}