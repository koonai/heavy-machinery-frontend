import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/utils/api_config.dart';
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/features/screens/web/provider_incident_screen.dart';

import 'login_screen.dart';

class ProviderDashboardScreen extends StatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  State<ProviderDashboardScreen> createState() =>
      _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends State<ProviderDashboardScreen> {
  static String get _baseUrl => ApiConfig.baseUrl;

  int _currentIndex = 0;
  bool _isLoading = true;
  final String _companyName = 'ผู้ให้บริการเครื่องจักรกลหนัก';

  List<dynamic> _bookings = [];
  List<dynamic> _machineries = [];
  List<dynamic> _drivers = [];

  @override
  void initState() {
    super.initState();
    _fetchProviderData();
  }

  Future<void> _fetchProviderData() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      final responses = await Future.wait([
        http.get(
          Uri.parse('$_baseUrl/provider/bookings'),
          headers: headers,
        ),
        http.get(
          Uri.parse('$_baseUrl/machinery/'),
          headers: headers,
        ),
        http.get(
          Uri.parse('$_baseUrl/drivers/'),
          headers: headers,
        ),
      ]);

      if (responses[0].statusCode == 200) {
        _bookings = jsonDecode(utf8.decode(responses[0].bodyBytes));
      }
      if (responses[1].statusCode == 200) {
        _machineries = jsonDecode(utf8.decode(responses[1].bodyBytes));
      }
      if (responses[2].statusCode == 200) {
        _drivers = jsonDecode(utf8.decode(responses[2].bodyBytes));
      }
    } catch (e) {
      debugPrint('Error fetching provider mobile data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateBookingStatus(int bookingId, String action) async {
    try {
      String? token = await StorageHelper.readToken();
      final String newStatus = action == 'approve' ? 'approved' : 'rejected';

      final res = await http.patch(
        Uri.parse('$_baseUrl/provider/bookings/$bookingId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'status': newStatus}),
      );
      if (res.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green,
            content: Text(
              action == 'approve'
                  ? 'อนุมัติรายการจองเรียบร้อยแล้ว'
                  : 'ปฏิเสธรายการจองเรียบร้อยแล้ว',
            ),
          ),
        );
        _fetchProviderData();
      }
    } catch (e) {
      debugPrint('Error updating booking status: $e');
    }
  }
  Future<void> _assignDriver(int bookingId, int driverId) async {
    try {
      String? token = await StorageHelper.readToken();
      final res = await http.patch(
        Uri.parse('$_baseUrl/provider/bookings/$bookingId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'driver_id': driverId,
          'status': 'assigned',
        }),
      );
      if (res.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('มอบหมายพนักงานขับรถเรียบร้อยแล้ว'),
          ),
        );
        _fetchProviderData();
      }
    } catch (e) {
      debugPrint('Error assigning driver: $e');
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_email');
    await StorageHelper.clearToken();

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _bookings
        .where((b) => (b['status'] ?? '').toString().toLowerCase() == 'pending')
        .length;

    final List<Widget> pages = [
      _buildBookingsQueuePage(),
      _buildFleetAndDriversPage(),
      _buildToolsAndProfilePage(),
    ];

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.amber,
        foregroundColor: Colors.black,
        title: const Text(
          'Provider Mobile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูล',
            onPressed: _fetchProviderData,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'ออกจากระบบ',
            onPressed: _logout,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchProviderData,
              child: pages[_currentIndex],
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.amber.shade900,
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          BottomNavigationBarItem(
            icon: Badge(
              label: Text('$pendingCount'),
              isLabelVisible: pendingCount > 0,
              child: const Icon(Icons.book_online),
            ),
            label: 'คิวจองงาน',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.local_shipping),
            label: 'เครื่องจักร & คนขับ',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.build_circle),
            label: 'แจ้งซ่อม & บัญชี',
          ),
        ],
      ),
    );
  }

  Widget _buildBookingsQueuePage() {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Row(
          children: [
            _buildStatBox(
              'เครื่องจักร',
              '${_machineries.length}',
              Icons.local_shipping,
              Colors.orange,
            ),
            const SizedBox(width: 8),
            _buildStatBox(
              'พนักงานขับ',
              '${_drivers.length}',
              Icons.badge,
              Colors.green,
            ),
            const SizedBox(width: 8),
            _buildStatBox(
              'คิวงานทั้งหมด',
              '${_bookings.length}',
              Icons.assignment,
              Colors.blue,
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'รายการจองของบริษัท',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (_bookings.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'ยังไม่มีรายการจองเข้ามา\n(ลากลงเพื่อรีเฟรช)',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
          )
        else
          ..._bookings.map((b) => _buildBookingCard(b)),
      ],
    );
  }

  Widget _buildStatBox(String title, String count, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              count,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildBookingCard(dynamic b) {
    final status = (b['status'] ?? '').toString().toLowerCase();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '#${b['id']} ${b['machinery_name'] ?? 'เครื่องจักร'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Chip(
                  label: Text(
                    status.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: Colors.amber.withValues(alpha: 0.2),
                ),
              ],
            ),
            Text('ลูกค้า: ${b['customer_name'] ?? '-'}'),
            Text(
              'เริ่มงาน: ${b['start_date'] ?? '-'} | หน้างาน: ${b['location'] ?? b['site_location'] ?? '-'}',
            ),
            Text(
              'ยอดรวม: ฿${b['total_price'] ?? b['estimated_price'] ?? 0}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            if (status == 'pending') ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                      onPressed: () => _updateBookingStatus(b['id'], 'reject'),
                      child: const Text('ปฏิเสธ'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _updateBookingStatus(b['id'], 'approve'),
                      child: const Text('อนุมัติงาน'),
                    ),
                  ),
                ],
              ),
            ],
            if (status == 'approved' || status == 'confirmed') ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.person_add),
                  label: const Text('มอบหมายพนักงานขับรถ'),
                  onPressed: () => _showAssignDriverDialog(b['id']),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAssignDriverDialog(int bookingId) {
    final availableDrivers = _drivers
        .where((d) => d['is_available'] == true)
        .toList();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('เลือกพนักงานขับรถที่พร้อมงาน'),
        content: availableDrivers.isEmpty
            ? const Text('ไม่มีพนักงานขับรถที่สถานะพร้อมปฏิบัติงานในขณะนี้')
            : SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: availableDrivers.length,
                  itemBuilder: (_, index) {
                    final d = availableDrivers[index];
                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(d['full_name'] ?? d['email'] ?? '-'),
                      subtitle: Text('โทร: ${d['phone'] ?? '-'}'),
                      onTap: () {
                        Navigator.pop(ctx);
                        _assignDriver(bookingId, d['id']);
                      },
                    );
                  },
                ),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ปิด'),
          ),
        ],
      ),
    );
  }

  Widget _buildFleetAndDriversPage() {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        const Text(
          'เครื่องจักรในสังกัด',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (_machineries.isEmpty)
          const Text(
            'ยังไม่มีข้อมูลเครื่องจักร',
            style: TextStyle(color: Colors.grey),
          )
        else
          ..._machineries.map(
            (m) => Card(
              child: ListTile(
                leading: const Icon(
                  Icons.precision_manufacturing,
                  color: Colors.orange,
                ),
                title: Text(m['name'] ?? '-'),
                subtitle: Text(
                  'สถานะ: ${m['status'] ?? '-'} | ฿${m['daily_rate'] ?? 0}/วัน',
                ),
              ),
            ),
          ),
        const SizedBox(height: 20),
        const Text(
          'พนักงานขับรถในสังกัด',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (_drivers.isEmpty)
          const Text(
            'ยังไม่มีข้อมูลพนักงานขับรถ',
            style: TextStyle(color: Colors.grey),
          )
        else
          ..._drivers.map(
            (d) => Card(
              child: ListTile(
                leading: Icon(
                  Icons.person,
                  color: d['is_available'] == true ? Colors.green : Colors.grey,
                ),
                title: Text(d['full_name'] ?? d['email'] ?? '-'),
                subtitle: Text(
                  d['is_available'] == true
                      ? 'พร้อมปฏิบัติงาน'
                      : 'พักปฏิบัติงาน',
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildToolsAndProfilePage() {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.amber,
              child: Icon(Icons.business, color: Colors.black),
            ),
            title: Text(
              _companyName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('จัดการคิวงานและเครื่องจักรผ่านมือถือ'),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.red.withValues(alpha: 0.12),
              child: const Icon(Icons.warning, color: Colors.red),
            ),
            title: const Text(
              'รายการแจ้งซ่อม / เหตุฉุกเฉินของบริษัท',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('ตรวจสอบและอัปเดตสถานะการซ่อมเครื่องจักร'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProviderIncidentScreen(),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              'ออกจากระบบ (Logout)',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            onTap: _logout,
          ),
        ),
      ],
    );
  }
}
