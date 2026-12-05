import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';


class ProviderTrackingScreen extends StatefulWidget {
  final int providerId; // ส่ง providerId ของบริษัทเข้ามา
  const ProviderTrackingScreen({super.key, required this.providerId});

  @override
  State<ProviderTrackingScreen> createState() => _ProviderTrackingScreenState();
}

class _ProviderTrackingScreenState extends State<ProviderTrackingScreen> {
  WebSocketChannel? _channel;
  final Map<int, Map<String, dynamic>> _fleetData = {};
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();
    _connectWebSocket();
  }

  void _connectWebSocket() {
    try {
      final wsUrl = Uri.parse(
        'ws://127.0.0.1:8000/ws/provider/${widget.providerId}',
      );
      _channel = WebSocketChannel.connect(wsUrl);
      setState(() => _isConnected = true);

      _channel!.stream.listen(
        (message) {
          final decoded = jsonDecode(message);
          setState(() {
            if (decoded['type'] == 'INITIAL_FLEET') {
              for (var item in decoded['data']) {
                _fleetData[item['machinery_id']] = Map<String, dynamic>.from(
                  item,
                );
              }
            } else if (decoded['type'] == 'VEHICLE_UPDATE') {
              final item = Map<String, dynamic>.from(decoded['data']);
              _fleetData[item['machinery_id']] = item;
            }
          });
        },
        onDone: () => setState(() => _isConnected = false),
        onError: (_) => setState(() => _isConnected = false),
      );
    } catch (e) {
      debugPrint('WebSocket Error: $e');
    }
  }

  // ฟังก์ชันจำลองการส่งพิกัดจากรถ (สำหรับทดสอบระบบโดยไม่ต้องเปิดแอปคนขับ)
  void _simulateDriverPing() {
    final testChannel = WebSocketChannel.connect(
      Uri.parse('ws://127.0.0.1:8000/ws/driver/${widget.providerId}'),
    );
    final random = Random();
    final statuses = ['traveling', 'working', 'idle'];
    final samplePayload = {
      'machinery_id': 101,
      'machinery_name': 'รถบรรทุกสิบล้อ Hino #01',
      'driver_name': 'สมชาย ขับดี',
      'status': statuses[random.nextInt(statuses.length)],
      'lat': 12.7100 + (random.nextDouble() * 0.01),
      'lng': 101.1400 + (random.nextDouble() * 0.01),
      'speed': random.nextInt(65),
      'location_text': 'ถนนสุขุมวิท ช่วงมาบตาพุด',
    };
    testChannel.sink.add(jsonEncode(samplePayload));
    Future.delayed(
      const Duration(milliseconds: 500),
      () => testChannel.sink.close(),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'traveling':
        return Colors.blue;
      case 'working':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'traveling':
        return 'กำลังเดินทาง';
      case 'working':
        return 'กำลังปฏิบัติงานหน้างาน';
      default:
        return 'จอดพัก / สแตนด์บาย';
    }
  }

  @override
  void dispose() {
    _channel?.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vehicles = _fleetData.values.toList();

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const Text('ติดตามสถานะรถแบบเรียลไทม์ (Live Fleet)'),
            const SizedBox(width: 12),
            Icon(
              Icons.circle,
              size: 12,
              color: _isConnected ? Colors.lightGreenAccent : Colors.redAccent,
            ),
            const SizedBox(width: 4),
            Text(
              _isConnected ? 'Live' : 'Disconnected',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: _simulateDriverPing,
            icon: const Icon(Icons.sensors),
            label: const Text('จำลองสัญญาณรถ'),
          ),
        ],
      ),
      body: vehicles.isEmpty
          ? const Center(
              child: Text(
                'ยังไม่มีสัญญาณ GPS จากรถในสังกัด\n(ลองกดปุ่ม "จำลองสัญญาณรถ" มุมขวาบนเพื่อทดสอบ)',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: vehicles.length,
              itemBuilder: (context, index) {
                final v = vehicles[index];
                final status = v['status'] ?? 'idle';
                final color = _getStatusColor(status);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      radius: 26,
                      backgroundColor: color.withValues(alpha: 0.15),
                      child: Icon(Icons.local_shipping, color: color, size: 28),
                    ),
                    title: Text(
                      '${v['machinery_name']} (คนขับ: ${v['driver_name']})',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 6),
                        Text('ตำแหน่งล่าสุด: ${v['location_text'] ?? '-'}'),
                        Text(
                          'พิกัด GPS: ${v['lat']?.toStringAsFixed(5)}, ${v['lng']?.toStringAsFixed(5)} | ความเร็ว: ${v['speed']} กม./ชม.',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'อัปเดตเมื่อ: ${v['updated_at'] ?? '-'}',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    trailing: Chip(
                      backgroundColor: color.withValues(alpha: 0.15),
                      label: Text(
                        _getStatusText(status),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
