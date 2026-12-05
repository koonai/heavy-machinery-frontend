import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:frontend/features/screens/web/web_forgot_password_screen.dart';
import 'package:frontend/features/screens/web/customer_home.dart';
import 'package:frontend/features/screens/web/driver_home.dart';
import 'package:frontend/features/screens/web/platform_admin_home.dart';
import 'package:frontend/features/screens/web/provider_admin_home.dart';
import 'package:frontend/utils/storage_helper.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/api_config.dart';

import 'web_register_screen.dart'; // นำเข้าหน้าลงทะเบียนที่เพิ่งสร้าง

class WebLoginScreen extends StatefulWidget {
  const WebLoginScreen({super.key});

  @override
  State<WebLoginScreen> createState() => _WebLoginScreenState();
}

class _WebLoginScreenState extends State<WebLoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;

  void _handleWebLogin() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกอีเมลและรหัสผ่านให้ครบถ้วน')),
      );
      return;
    }

    try {
      // 1. ส่งข้อมูลไปที่ FastAPI Backend (ปรับ URL ตามจริง เช่น ${ApiConfig.baseUrl}/api/v1/auth/login)
      final response = await http.post(
        //Uri.parse('${ApiConfig.baseUrl}/api/v1/auth/login'),
        Uri.parse('${ApiConfig.baseUrl}/auth/login'),

        body: {
          'username': email, // หรือ email ตามที่ Backend schema กำหนด
          'password': password,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String token = data['access_token'];
        String serverRole = data['role'];

        // บันทึก Token และ Email ลง StorageHelper
        await StorageHelper.saveToken(token);
        await StorageHelper.saveEmail(email);

        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('เข้าสู่ระบบสำเร็จ!')));

        // 3. พาไปหน้าจอตาม Role ที่ Backend กำหนดให้จริง
        _navigateBasedOnRole(context, serverRole);
      } else {
        // กรณี Login ไม่ผ่าน (เช่น รหัสผ่านผิด)
        final errorData = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'เข้าสู่ระบบไม่สำเร็จ: ${errorData['detail'] ?? 'ข้อมูลไม่ถูกต้อง'}',
            ),
          ),
        );
      }
    } catch (e) {
      // กรณีเชื่อมต่อ Backend ไม่ได้ (เช่น เซิร์ฟเวอร์ยังไม่เปิด)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาดในการเชื่อมต่อเซิร์ฟเวอร์: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Column(
        children: [
          // 🌟 1. ส่วน Header ด้านบนสุดของเว็บ
          Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 32),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(Icons.local_shipping, color: Colors.orange, size: 28),
                    SizedBox(width: 12),
                    Text(
                      'Heavy Machinery Portal',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () {
                    // เปิดหน้าลงทะเบียนจากปุ่มบน Header ได้เช่นกัน
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const WebRegisterScreen(),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.person_add_alt_1,
                    size: 18,
                    color: Colors.orange,
                  ),
                  label: const Text(
                    'ลงทะเบียนใช้งาน',
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 🌟 2. ส่วนฟอร์ม Login ตรงกลาง
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Container(
                  width: 480,
                  padding: const EdgeInsets.all(40.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Welcome",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "กรุณาเข้าสู่ระบบเพื่อจัดการระบบขนส่ง",
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                      const SizedBox(height: 32),

                      // ช่องกรอกอีเมล
                      TextField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'อีเมลผู้ใช้งาน',
                          hintText: 'user@email.com',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ช่องกรอกรหัสผ่าน
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'รหัสผ่าน',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // ลืมรหัสผ่าน
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            // 📌 เปิดหน้าลืมรหัสผ่าน
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const WebForgotPasswordScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            'ลืมรหัสผ่าน?',
                            style: TextStyle(color: Colors.blueAccent),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ปุ่มเข้าสู่ระบบ
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _handleWebLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange.shade800,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'เข้าสู่ระบบ',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ปุ่มไปหน้าลงทะเบียน
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'ยังไม่มีบัญชีผู้ใช้งาน?',
                            style: TextStyle(color: Colors.grey),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const WebRegisterScreen(),
                                ),
                              );
                            },
                            child: Text(
                              'ลงทะเบียนใช้งาน',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void _navigateBasedOnRole(BuildContext context, String role) {
  Widget targetScreen;

  switch (role) {
    case 'platform_admin':
      targetScreen = const PlatformAdminHomeScreen();
      break;
    case 'provider_admin':
      targetScreen = const ProviderAdminHomeScreen();
      break;
    case 'customer':
      targetScreen = const CustomerHomeScreen();
      break;
    case 'driver':
      targetScreen = const DriverHomeScreen();
      break;
    default:
      targetScreen = const CustomerHomeScreen(); // ค่าเริ่มต้น
  }

  // พาไปหน้าหลักและล้างประวัติหน้า Login ทิ้ง
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (context) => targetScreen),
    (route) => false,
  );
}
