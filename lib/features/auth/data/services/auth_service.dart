import 'dart:async';
import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:frontend/utils/api_config.dart';

class AuthService {
  String get baseUrl => ApiConfig.baseUrl;

  late final Dio _dio;

  AuthService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {'Content-Type': 'application/json'},
      ),
    );
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String role,
    String? companyName,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/register',
        data: {
          "full_name": fullName,
          "email": email,
          "password": password,
          "phone": phone,
          "role": role,
          "company_name": companyName, // ส่งไปด้วยเฉพาะกรณีเป็น provider_admin
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        developer.log(
          "Register Success: ${response.data}",
          name: 'AuthService',
        );
        return true;
      }
      return false;
    } on DioException catch (e) {
      developer.log(
        "Register Error: ${e.response?.data ?? e.message}",
        name: 'AuthService',
        error: e,
      );
      // สามารถดึง error message จาก Backend มาแสดงผลได้ (เช่น Email ซ้ำ)
      throw Exception(
        e.response?.data["detail"] ?? "เกิดข้อผิดพลาดในการลงทะเบียน",
      );
    }
  }

  // ฟังก์ชัน Login ด้วย Email และ Password
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {
          'username': email.trim(), // Backend FastAPI (OAuth2PasswordRequestForm) ใช้ชื่อฟิลด์ username
          'password': password,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
        ),
      );

      if (response.statusCode == 200) {
        developer.log("Login Success: ${response.data}", name: 'AuthService');
        return Map<String, dynamic>.from(response.data);
      }
      throw Exception("เข้าสู่ระบบไม่สำเร็จ");
    } on DioException catch (e) {
      developer.log(
        "Login Error: ${e.response?.statusCode} - ${e.response?.data ?? e.message}",
        name: 'AuthService',
        error: e,
      );
      final data = e.response?.data;
      if (data is Map && data['detail'] != null) {
        throw Exception(data['detail'].toString());
      }
      throw Exception("อีเมลหรือรหัสผ่านไม่ถูกต้อง (${e.response?.statusCode ?? e.message})");
    }
  }

  // ตั้งค่า PIN (ต้องส่ง Token ไปด้วย)
  Future<bool> setPin(String pin, String token) async {
    try {
      final response = await _dio.post(
        '/auth/set-pin',
        data: {'pin': pin},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        developer.log("Set PIN Success: ${response.data}", name: 'AuthService');

        // ถ้า Backend ส่ง Map กลับมา ให้เช็กคีย์ success ถ้ามี
        if (response.data is Map && response.data['success'] == true) {
          return true;
        }
        // หรือถ้าสถานะเป็น 200 OK ถือว่าสำเร็จเช่นกัน
        return true;
      }
      return false;
    } on DioException catch (e) {
      developer.log(
        "Set PIN Error: ${e.response?.data ?? e.message}",
        name: 'AuthService',
        error: e,
      );
      throw Exception(
        e.response?.data["detail"] ?? "เกิดข้อผิดพลาดในการตั้งค่า PIN",
      );
    }
  }

  // เข้าสู่ระบบด้วย PIN
  Future<Map> loginWithPin({required String email, required String pin}) async {
    try {
      final response = await _dio.post(
        '/auth/login-pin',
        data: {"email": email, "pin": pin},
      );
      return response.data;
    } on DioException catch (e) {
      throw Exception(
        e.response?.data["detail"] ?? "เข้าสู่ระบบด้วย PIN ไม่สำเร็จ",
      );
    }
  }
}
