import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'dart:convert';
import 'package:frontend/utils/api_config.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  // 1. เพิ่ม Controller ให้ครบถ้วนตามที่ Backend ต้องการ (full_name, phone)
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String _selectedRole = 'customer';
  bool _isLoading = false;

  void _submitRegister() async {
    // 2. ตรวจสอบว่ากรอกข้อมูลครบทุกช่องหรือไม่
    if (_fullNameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _confirmPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("กรุณากรอกข้อมูลให้ครบทุกช่อง (รวมถึงชื่อและเบอร์โทร)"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // 3. ตรวจสอบรหัสผ่านตรงกันไหม
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("รหัสผ่านและยืนยันรหัสผ่านไม่ตรงกัน"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 4. เชื่อมต่อ API จริงไปที่ FastAPI Backend
      // *หมายเหตุ: ถ้าใช้ Android Emulator ให้ใช้ http://10.0.2.2:8000/auth/register
      // *ถ้าใช้เครื่องจริง/Windows ให้ใช้ ${ApiConfig.baseUrl}/auth/register หรือ IP เครื่อง
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'full_name': _fullNameController.text.trim(),
          'email': _emailController.text.trim(),
          'phone': _phoneController.text.trim(),
          'password': _passwordController.text.trim(),
          'role': _selectedRole, // 'customer', 'provider', 'driver'
        }),
      );

      final responseData = jsonDecode(
        response.statusCode == 200 || response.statusCode == 201
            ? response.body
            : response.body,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("ลงทะเบียนสำเร็จและบันทึกลงระบบแล้ว!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // กลับไปหน้า Login
      } else {
        // แสดงข้อความ Error ที่มาจาก Backend
        throw Exception(
          responseData['detail'] ?? "เกิดข้อผิดพลาดในการลงทะเบียน",
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll("Exception: ", "")),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("สมัครสมาชิก"),
        backgroundColor: Colors.amber,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.person_add, size: 64, color: Colors.amber),
              const SizedBox(height: 24),

              // ฟิลด์ชื่อ-นามสกุล (เพิ่มใหม่)
              TextField(
                controller: _fullNameController,
                decoration: const InputDecoration(
                  labelText: "ชื่อ - นามสกุล",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),

              // ฟิลด์อีเมล
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: "อีเมล",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
              ),
              const SizedBox(height: 16),

              // ฟิลด์เบอร์โทรศัพท์ (เพิ่มใหม่ - จำเป็นต้องส่งเพราะ Backend บังคับ)
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: "เบอร์โทรศัพท์",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
              ),
              const SizedBox(height: 16),

              // ฟิลด์รหัสผ่าน
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword, // 📌 ใช้ตัวแปรควบคุมการซ่อน/แสดง
                decoration: InputDecoration(
                  labelText: 'รหัสผ่าน',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                  // 📌 เพิ่มปุ่มไอคอนรูปตาที่ด้านขวาของช่องกรอก
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword =
                            !_obscurePassword; // สลับสถานะเมื่อกดปุ่ม
                      });
                    },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'กรุณากรอกรหัสผ่าน';
                  }
                  if (value.length < 6) {
                    return 'รหัสผ่านต้องมีความยาวอย่างน้อย 6 ตัวอักษร';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // ฟิลด์ยืนยันรหัสผ่าน
              TextFormField(
                controller: _confirmPasswordController,
                obscureText:
                    _obscureConfirmPassword, // ใช้ตัวแปรควบคุมแยกต่างหาก
                decoration: InputDecoration(
                  labelText: 'ยืนยันรหัสผ่าน',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'กรุณายืนยันรหัสผ่าน';
                  }
                  // เช็คว่ารหัสผ่านตรงกันไหม
                  if (value != _passwordController.text) {
                    return 'รหัสผ่านไม่ตรงกัน';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Dropdown เลือกประเภทผู้ใช้งาน
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                items: const [
                  DropdownMenuItem(
                    value: 'customer',
                    child: Text('ลูกค้าทั่วไป (Customer)'),
                  ),
                  DropdownMenuItem(
                    value: 'provider_admin',
                    child: Text('ผู้ให้บริการเครื่องจักร (Provider)'),
                  ),
                  DropdownMenuItem(
                    value: 'driver',
                    child: Text('พนักงานขับรถ (Driver)'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedRole = value);
                  }
                },
                decoration: const InputDecoration(
                  labelText: 'ประเภทผู้ใช้งาน',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge),
                ),
              ),
              const SizedBox(height: 16),

              // ปุ่มกดสมัครสมาชิก
              ElevatedButton(
                onPressed: _isLoading ? null : _submitRegister,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.black)
                    : const Text(
                        "ลงทะเบียน",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
