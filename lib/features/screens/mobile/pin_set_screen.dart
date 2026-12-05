import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:frontend/features/auth/data/services/auth_service.dart';

import 'pin_login_screen.dart';

// ==========================================
// 📌 หน้าจอที่ 1: กำหนดรหัส PIN ครั้งแรก
// ==========================================
class PinSetScreen extends StatefulWidget {
  final String token;
  final String email;
  const PinSetScreen({super.key, required this.token, required this.email});

  @override
  State<PinSetScreen> createState() => _PinSetScreenState();
}

class _PinSetScreenState extends State<PinSetScreen> {
  final TextEditingController _pinController = TextEditingController();

  void _onNumberSelected(String number) {
    setState(() {
      if (_pinController.text.length < 6) {
        _pinController.text += number;
      }

      // เมื่อกรอกครบ 6 หลัก ให้เด้งไปหน้ายืนยัน PIN ทันที
      if (_pinController.text.length == 6) {
        String firstPin = _pinController.text;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PinConfirmScreen(
              originalPin: firstPin,
              token: widget.token,
              email: widget.email,
            ),
          ),
        ).then((_) {
          // พอกลับมาจากหน้ายืนยัน (กรณีผู้ใช้กด Back กลับมา) ให้เคลียร์ช่องกรอก
          _pinController.clear();
        });
      }
    });
  }

  void _onBackspace() {
    setState(() {
      if (_pinController.text.isNotEmpty) {
        _pinController.text = _pinController.text.substring(
          0,
          _pinController.text.length - 1,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    int currentLength = _pinController.text.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text("ตั้งค่ารหัส PIN ส่วนตัว (1/2)"),
        backgroundColor: Colors.amber,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const Icon(Icons.lock_reset, size: 48, color: Colors.amber),
              const SizedBox(height: 8),
              const Text(
                "กำหนดรหัส PIN 6 หลักใหม่",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),

              // ✅ แสดงวงกลม 6 ตำแหน่ง พร้อมเปลี่ยนสีตามการคีย์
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

              // แผง Numpad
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
                            onPressed: _onBackspace,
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
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumButton(String number) {
    return SizedBox(
      width: 70,
      height: 70,
      child: ElevatedButton(
        onPressed: () => _onNumberSelected(number),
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

// ==========================================
// 📌 หน้าจอที่ 2: ยืนยันรหัส PIN อีกครั้ง
// ==========================================
class PinConfirmScreen extends StatefulWidget {
  final String originalPin;
  final String token;
  final String email;

  const PinConfirmScreen({
    super.key,
    required this.originalPin,
    required this.token,
    required this.email,
  });

  @override
  State<PinConfirmScreen> createState() => _PinConfirmScreenState();
}

class _PinConfirmScreenState extends State<PinConfirmScreen> {
  final TextEditingController _confirmController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  void _onNumberSelected(String number) {
    if (_isLoading) return;

    setState(() {
      if (_confirmController.text.length < 6) {
        _confirmController.text += number;
        developer.log("🔢 กำลังกรอก PIN ยืนยัน: ${_confirmController.text}");
      }

      // เมื่อกรอกครบ 6 หลัก ให้เรียกตรวจสอบและบันทึกอัตโนมัติ
      if (_confirmController.text.length == 6) {
        developer.log("🎯 กรอกครบ 6 หลักแล้ว! กำลังเรียก _submitPin()...");
        _submitPin();
      }
    });
  }

  void _onBackspace() {
    if (_isLoading) return;
    setState(() {
      if (_confirmController.text.isNotEmpty) {
        _confirmController.text = _confirmController.text.substring(
          0,
          _confirmController.text.length - 1,
        );
      }
    });
  }

  void _submitPin() async {
    String confirmPin = _confirmController.text.trim();

    if (confirmPin != widget.originalPin) {
      developer.log("⚠️ PIN ไม่ตรงกัน");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("รหัส PIN ทั้งสองครั้งไม่ตรงกัน กรุณาลองใหม่อีกครั้ง"),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _confirmController.clear();
      });
      return;
    }

    // 📌 ป้องกันการกดปุ่มหรือยิงซ้ำขณะกำลังโหลด
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      developer.log("🚀 กำลังเรียก _authService.setPin...");
      bool success = await _authService.setPin(confirmPin, widget.token);
      developer.log(
        "📡 ค่า success ที่ได้รับกลับมาคือ: $success (ประเภท: ${success.runtimeType})",
      );

      if (!mounted) {
        developer.log("⚠️ Widget ถูก Dispose ไปแล้ว (mounted = false)");
        return;
      }

      if (success == true) {
        developer.log(
          "✅ เข้าเงื่อนไข success == true แล้ว กำลังโชว์ SnackBar...",
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("ตั้งค่ารหัส PIN สำเร็จ!"),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 1),
          ),
        );

        // รอให้ SnackBar แสดงผลสักครู่
        await Future.delayed(const Duration(milliseconds: 500));

        if (!mounted) return;

        developer.log(
          "🔄 กำลังเตรียมเปลี่ยนไปหน้า PinLoginScreen (Email: ${widget.email})...",
        );

        // 📌 สั่งเปลี่ยนหน้าพร้อมดักจับ Error เผื่อเกิดข้อผิดพลาดภายในหน้าปลายทาง
        try {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (context) {
                developer.log("🏗️ กำลังสร้าง Widget PinLoginScreen สำเร็จ");
                return PinLoginScreen(email: widget.email);
              },
            ),
            (route) =>
                false, // ล้างประวัติหน้าเก่าทั้งหมด ป้องกันการกด Back กลับมา
          );
          developer.log("🎉 สั่ง Navigator สำเร็จเรียบร้อยแล้ว!");
        } catch (navError) {
          developer.log("🚨 เกิด Error ตอนสั่งเปลี่ยนหน้า: $navError");
        }
      } else {
        developer.log("❌ ทำงานเข้าเงื่อนไข else (เพราะ success ไม่เป็น true)");
        setState(() {
          _isLoading = false;
          _confirmController.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("ไม่สามารถบันทึก PIN ได้ กรุณาลองใหม่อีกครั้ง"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      developer.log("🚨 เกิด Exception ในบล็อก catch: $e");
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _confirmController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll("Exception: ", "")),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    int currentLength = _confirmController.text.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text("ยืนยันรหัส PIN (2/2)"),
        backgroundColor: Colors.amber,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const Icon(Icons.lock_outline, size: 48, color: Colors.amber),
              const SizedBox(height: 8),
              const Text(
                "กรอกรหัส PIN อีกครั้งเพื่อยืนยัน",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),

              // ✅ แสดงวงกลม 6 ตำแหน่ง พร้อมเปลี่ยนสีตามการคีย์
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

              // แผง Numpad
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
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumButton(String number) {
    return SizedBox(
      width: 70,
      height: 70,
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
