import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

class ApiConfig {
  // เปลี่ยนเป็น true เมื่อขึ้นเซิร์ฟเวอร์จริงบน Render.com
  static const bool isProduction = true;

  // ลิงก์ที่ได้จาก Render.com (เอา / ด้านหลังสุดออกแล้ว)
  static const String _prodUrl = 'https://heavy-machinery-api.onrender.com';

  // หากทดสอบบน "มือถือจริง" ผ่าน Wi-Fi วงเดียวกัน ให้ใส่ IP เครื่องคอมพ์ที่นี่ (เช่น 'http://192.168.0.108:8000')
  // หากทดสอบบน "Web" หรือ "Android Emulator" ให้ปล่อยเป็นค่าว่าง '' ไว้ได้เลยครับ
  static const String _customLanUrl = '';

  static String get _localUrl {
    if (_customLanUrl.isNotEmpty) {
      return _customLanUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  static String get baseUrl => isProduction ? _prodUrl : _localUrl;
}
