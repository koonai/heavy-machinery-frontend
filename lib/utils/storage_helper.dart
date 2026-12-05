import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageHelper {
  static Future<File?> _getLocalFile(String fileName) async {
    if (kIsWeb) return null;
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$fileName');
  }

  // 1. บันทึกอีเมล
  static Future<void> saveEmail(String email) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_email', email);
    } else {
      try {
        final file = await _getLocalFile('saved_email.txt');
        if (file != null) await file.writeAsString(email);
      } catch (e) {
        print("❌ SAVE EMAIL ERROR: $e");
      }
    }
  }

  // 2. อ่านอีเมล
  static Future<String?> readEmail() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('saved_email');
    } else {
      try {
        final file = await _getLocalFile('saved_email.txt');
        if (file != null && await file.exists()) {
          return (await file.readAsString()).trim();
        }
      } catch (e) {
        print("❌ READ EMAIL ERROR: $e");
      }
      return null;
    }
  }

  // 3. บันทึก Access Token (เพิ่มใหม่)
  static Future<void> saveToken(String token) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', token);
    } else {
      try {
        final file = await _getLocalFile('access_token.txt');
        if (file != null) await file.writeAsString(token);
      } catch (e) {
        print("❌ SAVE TOKEN ERROR: $e");
      }
    }
  }

  // 4. อ่าน Access Token (เพิ่มใหม่)
  static Future<String?> readToken() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('access_token');
    } else {
      try {
        final file = await _getLocalFile('access_token.txt');
        if (file != null && await file.exists()) {
          return (await file.readAsString()).trim();
        }
      } catch (e) {
        print("❌ READ TOKEN ERROR: $e");
      }
      return null;
    }
  }

  // 5. ลบ Token ตอน Logout (เพิ่มใหม่)
  static Future<void> clearToken() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('access_token');
    } else {
      try {
        final file = await _getLocalFile('access_token.txt');
        if (file != null && await file.exists()) await file.delete();
      } catch (e) {
        print("❌ CLEAR TOKEN ERROR: $e");
      }
    }
  }
}
