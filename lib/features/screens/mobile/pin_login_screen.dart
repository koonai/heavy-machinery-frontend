import 'package:flutter/material.dart';
import 'package:frontend/features/screens/mobile/login_screen.dart';
import 'package:frontend/features/auth/data/services/auth_service.dart';
import 'package:frontend/features/screens/mobile/admin_dashboard_screen.dart';
import 'package:frontend/features/screens/mobile/customer_dashboard_screen.dart';
import 'package:frontend/features/screens/mobile/driver_dashboard_screen.dart';
import 'package:frontend/features/screens/mobile/provider_dashboard_screen.dart';
import 'package:frontend/utils/storage_helper.dart';

class PinLoginScreen extends StatefulWidget {
  final String email;
  const PinLoginScreen({super.key, required this.email});

  @override
  State<PinLoginScreen> createState() => _PinLoginScreenState();
}

class _PinLoginScreenState extends State<PinLoginScreen> {
  final TextEditingController _pinController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  void _onNumberSelected(String number) {
    if (_isLoading) return;

    setState(() {
      if (_pinController.text.length < 6) {
        _pinController.text += number;
      }

      if (_pinController.text.length == 6) {
        _submitPinLogin();
      }
    });
  }

  void _onBackspace() {
    if (_isLoading) return;
    setState(() {
      if (_pinController.text.isNotEmpty) {
        _pinController.text = _pinController.text.substring(
          0,
          _pinController.text.length - 1,
        );
      }
    });
  }

  void _submitPinLogin() async {
    String pin = _pinController.text.trim();
    if (pin.length != 6) return;

    setState(() => _isLoading = true);

    try {
      final result = await _authService.loginWithPin(
        email: widget.email,
        pin: pin,
      );

      if (result['access_token'] != null) {
        await StorageHelper.saveToken(result['access_token']);
      }

      if (!mounted) return;

      final String rawRole =
          (result['role'] ?? result['user']?['role'] ?? 'customer').toString();
      final String role = rawRole.toLowerCase().trim().split('.').last;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "ยินดีต้อนรับคุณ ${result['full_name'] ?? 'ผู้ใช้งาน'} เข้าสู่ระบบสำเร็จ!",
          ),
          backgroundColor: Colors.green,
        ),
      );

      Widget destinationScreen;
      if (role == 'platform_admin' || role == 'admin') {
        destinationScreen = const AdminDashboardScreen();
      } else if (role == 'provider_admin') {
        destinationScreen = const ProviderDashboardScreen();
      } else if (role == 'driver') {
        destinationScreen = const DriverDashboardScreen();
      } else {
        destinationScreen = const CustomerDashboardScreen();
      }

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => destinationScreen),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll("Exception: ", "")),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _pinController.clear();
        _isLoading = false;
      });
    } finally {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    int currentLength = _pinController.text.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text("เข้าสู่ระบบด้วยรหัส PIN"),
        backgroundColor: Colors.amber,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            children: [
              const SizedBox(height: 24),
              const Icon(Icons.lock_outline, size: 48, color: Colors.amber),
              const SizedBox(height: 12),
              const Text(
                "กรอกรหัส PIN 6 หลัก",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(6, (index) {
                  bool isFilled = index < currentLength;
                  Color dotColor = isFilled
                      ? Colors.amber
                      : Colors.grey.shade300;

                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dotColor,
                      border: Border.all(
                        color: isFilled
                            ? Colors.amber.shade700
                            : Colors.grey.shade400,
                        width: 2,
                      ),
                    ),
                  );
                }),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildNumButton("1"),
                        _buildNumButton("2"),
                        _buildNumButton("3"),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildNumButton("4"),
                        _buildNumButton("5"),
                        _buildNumButton("6"),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildNumButton("7"),
                        _buildNumButton("8"),
                        _buildNumButton("9"),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        const SizedBox(width: 70, height: 70),
                        _buildNumButton("0"),
                        Container(
                          width: 70,
                          height: 70,
                          alignment: Alignment.center,
                          child: IconButton(
                            onPressed: _isLoading ? null : _onBackspace,
                            icon: const Icon(
                              Icons.backspace_outlined,
                              size: 28,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () async {
                        await StorageHelper.clearToken();
                        if (!context.mounted) return;
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),
                          (route) => false,
                        );
                      },
                child: const Text(
                  "เปลี่ยนบัญชีผู้ใช้งาน / ลืมรหัส PIN",
                  style: TextStyle(
                    color: Colors.grey,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumButton(String number) {
    return SizedBox(
      width: 60,
      height: 60,
      child: ElevatedButton(
        onPressed: _isLoading ? null : () => _onNumberSelected(number),
        style: ElevatedButton.styleFrom(
          shape: const CircleBorder(),
          backgroundColor: Colors.grey[200],
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        child: Text(
          number,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
