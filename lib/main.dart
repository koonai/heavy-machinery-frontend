import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:frontend/app/auth_wrapper.dart';
import 'package:frontend/features/screens/mobile/pin_login_screen.dart';
import 'package:frontend/utils/storage_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? savedEmail;
  if (!kIsWeb) {
    try {
      savedEmail = await StorageHelper.readEmail().timeout(
        const Duration(seconds: 3),
        onTimeout: () => null,
      );
    } catch (e) {
      debugPrint('Error reading email in main: $e');
      savedEmail = null;
    }
  }

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Heavy Machinery Rental',
      theme: ThemeData(
        textTheme: GoogleFonts.sarabunTextTheme(),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.amber),
        useMaterial3: true,
      ),      
      home: _getInitialScreen(savedEmail),
    ),
  );
}

Widget _getInitialScreen(String? savedEmail) {
  if (kIsWeb) {
    return const AuthWrapper();
  }

  if (savedEmail != null && savedEmail.trim().isNotEmpty) {
    return PinLoginScreen(email: savedEmail.trim());
  } else {
    return const AuthWrapper();
  }
}
