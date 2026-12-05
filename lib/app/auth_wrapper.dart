import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:frontend/features/screens/mobile/login_screen.dart';
import 'package:frontend/features/screens/web/web_login_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return const WebLoginScreen();
    } else {
      return const LoginScreen();
    }
  }
}
