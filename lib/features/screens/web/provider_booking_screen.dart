import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/utils/api_config.dart';

class ProviderBookingScreen extends StatefulWidget {
  final int
  initialTabIndex; // 0 = รออนุมัติ, 1 = กำลังดำเนินการ, 2 = ประวัติทั้งหมด
  const ProviderBookingScreen({super.key, this.initialTabIndex = 0});

  @override
  State<ProviderBookingScreen> createState() => _ProviderBookingScreenState();
}

class _ProviderBookingScreenState extends State<ProviderBookingScreen> {
  static final String _baseUrl = ApiConfig.baseUrl;
  List<dynamic> _bookings = [];
  List<dynamic> _drivers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      final responses = await Future.wait([
        http.get(Uri.parse('$_baseUrl/provider/bookings'), headers: headers),
        http.get(Uri.parse('$_baseUrl/provider/drivers'), headers: headers),
      ]);

      if (responses[0].statusCode == 200) {
        _bookings = jsonDecode(utf8.decode(responses[0].bodyBytes));
      }
      if (responses[1].statusCode == 200) {
        _drivers = jsonDecode(utf8.decode(responses[1].bodyBytes));
      }
    } catch (e) {
      debugPrint('Error loading bookings: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateBookingStatus(
    int bookingId,
    String status, {
    int? driverId,
  }) async {
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.patch(
        Uri.parse('$_baseUrl/provider/bookings/$bookingId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'status': status, 'driver_id': ?driverId}),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('อัปเดตสถานะงานสำเร็จ'),
          ),
        );
        _loadData();
      }
    } catch (e) {
      debugPrint('Error updating booking: $e');
    }
  }

  void _showAssignDialog(Map<String, dynamic> booking) {
    int? selectedDriverId = booking['driver_id'];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            'อนุมัติใบจอง #${booking['id']} (${booking['machinery_name']})',
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ลูกค้า: ${booking['customer_name']}'),
                Text('หน้างาน: ${booking['location']}'),
                Text(
                  'วันที่เริ่ม: ${booking['start_date']} (${booking['duration_days']} วัน)',
                ),
                const SizedBox(height: 16),
                const Text(
                  'เลือกพนักงานขับรถ / ผู้ควบคุม:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: selectedDriverId,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: '-- เลือกคนขับ --',
                  ),
                  items: _drivers.map<DropdownMenuItem<int>>((d) {
                    return DropdownMenuItem<int>(
                      value: d['id'],
                      child: Text('${d['full_name']} (${d['phone'] ?? '-'})'),
                    );
                  }).toList(),
                  onChanged: (val) =>
                      setDialogState(() => selectedDriverId = val),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ปิด'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              onPressed: selectedDriverId == null
                  ? null
                  : () {
                      Navigator.pop(context);
                      _updateBookingStatus(
                        booking['id'],
                        'assigned',
                        driverId: selectedDriverId,
                      );
                    },
              child: const Text('อนุมัติและจ่ายงาน'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingList(List<dynamic> items) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'ไม่มีรายการในหมวดหมู่นี้',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final b = items[index];
        final status = b['status'];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '#${b['id']} - ${b['machinery_name']}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Chip(label: Text(status.toString().toUpperCase())),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'ลูกค้า: ${b['customer_name']} | โทร: ${b['customer_phone'] ?? '-'}',
                ),
                Text(
                  'เริ่มงาน: ${b['start_date']} | ระยะเวลา: ${b['duration_days']} วัน | ยอดรวม: ${b['total_price']} บาท',
                ),
                Text('หน้างาน: ${b['location']}'),
                if (b['notes'] != null && b['notes'].toString().isNotEmpty)
                  Text(
                    'หมายเหตุ: ${b['notes']}',
                    style: const TextStyle(color: Colors.black54),
                  ),
                if (b['driver_name'] != null)
                  Text(
                    'คนขับที่ได้รับมอบหมาย: ${b['driver_name']}',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (status == 'pending') ...[
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                        onPressed: () =>
                            _updateBookingStatus(b['id'], 'cancelled'),
                        child: const Text('ปฏิเสธคำขอ'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _showAssignDialog(b),
                        icon: const Icon(Icons.check_circle),
                        label: const Text('อนุมัติ & มอบหมายคนขับ'),
                      ),
                    ],
                    if (status == 'assigned')
                      ElevatedButton(
                        onPressed: () =>
                            _updateBookingStatus(b['id'], 'in_progress'),
                        child: const Text('เริ่มปฏิบัติงาน (In Progress)'),
                      ),
                    if (status == 'in_progress')
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () =>
                            _updateBookingStatus(b['id'], 'completed'),
                        child: const Text('ปิดงานเสร็จสิ้น (Complete)'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingList = _bookings
        .where((b) => b['status'] == 'pending')
        .toList();
    final activeList = _bookings
        .where((b) => b['status'] == 'assigned' || b['status'] == 'in_progress')
        .toList();

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTabIndex,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.orange.shade800,
          foregroundColor: Colors.white,
          title: const Text('จัดการคำขอจอง & งานปฏิบัติการ'),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
          ],
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'รออนุมัติ (${pendingList.length})'),
              Tab(text: 'กำลังดำเนินงาน (${activeList.length})'),
              Tab(text: 'ทั้งหมด (${_bookings.length})'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildBookingList(pendingList),
                  _buildBookingList(activeList),
                  _buildBookingList(_bookings),
                ],
              ),
      ),
    );
  }
}
