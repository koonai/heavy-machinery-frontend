import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/utils/api_config.dart';

class GpsTrackerService {
  static Timer? _timer;
  static bool isConnected = false;

  /// เริ่มส่งพิกัด GPS ทุกๆ 5 วินาที (รองรับทั้ง Web และ Mobile)
  static void startTracking({
    required Function(bool connected, String statusText) onStatusChanged,
  }) {
    _timer?.cancel();
    _sendLocationOnce(onStatusChanged); // ส่งทันที 1 ครั้งตอนเริ่ม

    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      _sendLocationOnce(onStatusChanged);
    });
  }

  static void stopTracking() {
    _timer?.cancel();
    isConnected = false;
  }

  static Future<void> _sendLocationOnce(
    Function(bool connected, String statusText) onStatusChanged,
  ) async {
    double lat = 12.7167; // ค่าสำรองบริเวณมาบตาพุด กรณี PC ไม่มีชิป GPS
    double lng = 101.1500;
    String sourceNote = 'GPS จริง';

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        Position pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 5),
          ),
        );
        lat = pos.latitude;
        lng = pos.longitude;
      } else {
        sourceNote = 'พิกัดจำลอง (ไม่ได้เปิดสิทธิ์ GPS บนเบราว์เซอร์)';
      }
    } catch (e) {
      // กรณี PC จับสัญญาณ GPS ไม่ได้ ให้ใช้พิกัดจำลองแทนเพื่อไม่ให้หลุดการเชื่อมต่อ
      sourceNote = 'พิกัดจำลอง (PC)';
      debugPrint('Web GPS fallback: $e');
    }

    // ส่งพิกัดเข้า FastAPI Backend
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/drivers/me/location'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'latitude': lat, 'longitude': lng, 'speed': 0.0}),
      );

      if (response.statusCode == 200) {
        isConnected = true;
        onStatusChanged(
          true,
          'เชื่อมต่อแล้ว ($sourceNote: ${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})',
        );
      } else {
        isConnected = false;
        onStatusChanged(
          false,
          'Disconnect (Server ตอบกลับ ${response.statusCode})',
        );
      }
    } catch (e) {
      isConnected = false;
      onStatusChanged(false, 'Disconnect (ไม่สามารถติดต่อ FastAPI ได้)');
      debugPrint('API Location Error: $e');
    }
  }
}
