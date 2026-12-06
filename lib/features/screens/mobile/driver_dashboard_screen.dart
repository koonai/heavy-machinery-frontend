import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/utils/api_config.dart';
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/utils/gps_tracker_service.dart';
import 'package:frontend/features/screens/web/driver_incident_screen.dart';

import 'login_screen.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  static String get _baseUrl => ApiConfig.baseUrl;

  int _currentIndex = 0;
  bool _isLoading = true;
  String _driverName = 'พนักงานขับรถ / ผู้ปฏิบัติงาน';
  String _companyName = '';
  bool _isAvailable = true;
  int _todayJobsCount = 0;
  int _completedJobsCount = 0;

  List<dynamic> _activeJobs = [];
  List<dynamic> _completedJobs = [];

  String _gpsStatus = 'กำลังเชื่อมต่อ GPS...';
  bool _isGpsConnected = false;

  @override
  void initState() {
    super.initState();
    _fetchAllDriverData();
    GpsTrackerService.startTracking(
      onStatusChanged: (connected, statusText) {
        if (mounted) {
          setState(() {
            _isGpsConnected = connected;
            _gpsStatus = statusText;
          });
        }
      },
    );
  }

  @override
  void dispose() {
    GpsTrackerService.stopTracking();
    super.dispose();
  }

  Future<void> _fetchAllDriverData() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      final responses = await Future.wait([
        http.get(Uri.parse('$_baseUrl/drivers/me/dashboard'), headers: headers),
        http.get(Uri.parse('$_baseUrl/drivers/me/jobs'), headers: headers),
      ]);

      if (responses[0].statusCode == 200) {
        final data = jsonDecode(utf8.decode(responses[0].bodyBytes));
        _driverName = data['full_name'] ?? _driverName;
        _companyName = data['company_name'] ?? '';
        _isAvailable = data['is_available'] ?? true;
        _todayJobsCount = data['today_jobs'] ?? 0;
        _completedJobsCount = data['completed_jobs'] ?? 0;
      }

      if (responses[1].statusCode == 200) {
        final allJobs = jsonDecode(utf8.decode(responses[1].bodyBytes)) as List;
        _activeJobs = allJobs.where((j) {
          final st = (j['status'] ?? '').toString().toLowerCase().trim();
          return st == 'assigned' ||
              st == 'in_progress' ||
              st == 'มอบหมายงาน' ||
              st == 'กำลังปฏิบัติงาน';
        }).toList();

        _completedJobs = allJobs.where((j) {
          final st = (j['status'] ?? '').toString().toLowerCase().trim();
          return st == 'completed' || st == 'เสร็จสิ้น';
        }).toList();
      }
    } catch (e) {
      debugPrint('Error fetching driver data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleAvailability() async {
    final nextStatus = !_isAvailable;
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.patch(
        Uri.parse('$_baseUrl/drivers/me/availability'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'is_available': nextStatus}),
      );

      if (response.statusCode == 200) {
        setState(() => _isAvailable = nextStatus);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: nextStatus ? Colors.green : Colors.orange.shade800,
            content: Text(
              nextStatus
                  ? 'เปลี่ยนสถานะเป็น: พร้อมปฏิบัติงาน'
                  : 'เปลี่ยนสถานะเป็น: พักปฏิบัติงานชั่วคราว',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error updating availability: $e');
    }
  }

  Future<void> _updateJobStatus(int jobId, String newStatus) async {
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.put(
        Uri.parse(
          '$_baseUrl/drivers/me/jobs/$jobId/status?new_status=$newStatus',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green,
            content: Text(
              newStatus == 'in_progress'
                  ? 'เริ่มปฏิบัติงานเรียบร้อยแล้ว'
                  : 'ส่งงานเสร็จสิ้นเรียบร้อยแล้ว',
            ),
          ),
        );
        _fetchAllDriverData();
      }
    } catch (e) {
      debugPrint('Error updating job status: $e');
    }
  }

  Future<void> _logout() async {
    GpsTrackerService.stopTracking();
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

  String _getStatusThaiLabel(String status) {
    switch (status.toLowerCase().trim()) {
      case 'assigned':
      case 'มอบหมายงาน':
        return 'มอบหมายงาน';
      case 'in_progress':
      case 'กำลังปฏิบัติงาน':
        return 'กำลังปฏิบัติงาน';
      case 'completed':
      case 'เสร็จสิ้น':
        return 'เสร็จสิ้น';
      default:
        return status.toUpperCase();
    }
  }
  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildActiveJobsPage(),
      _buildCompletedJobsPage(),
      _buildProfileAndIncidentPage(),
    ];

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.orange.shade800,
        foregroundColor: Colors.white,
        title: const Text(
          'Driver Mobile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูล',
            onPressed: _fetchAllDriverData,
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
              onRefresh: _fetchAllDriverData,
              child: pages[_currentIndex],
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.orange.shade800,
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          BottomNavigationBarItem(
            icon: Badge(
              label: Text('${_activeJobs.length}'),
              isLabelVisible: _activeJobs.isNotEmpty,
              child: const Icon(Icons.assignment),
            ),
            label: 'งานของฉัน',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'ประวัติงาน',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.build_circle),
            label: 'แจ้งซ่อม & ตั้งค่า',
          ),
        ],
      ),
    );
  }

  Widget _buildActiveJobsPage() {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'สวัสดี, $_driverName',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_companyName.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'สังกัด: $_companyName',
                    style: TextStyle(
                      color: Colors.orange.shade900,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _isGpsConnected
                      ? Colors.green.shade50
                      : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isGpsConnected ? Icons.gps_fixed : Icons.gps_off,
                      size: 16,
                      color: _isGpsConnected ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _gpsStatus,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _isGpsConnected
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildMiniStatCard(
              'งานที่ได้รับมอบหมาย',
              '$_todayJobsCount งาน',
              Icons.assignment,
              Colors.orange.shade800,
            ),
            const SizedBox(width: 10),
            _buildMiniStatCard(
              'งานที่เสร็จสิ้น',
              '$_completedJobsCount งาน',
              Icons.task_alt,
              Colors.blue.shade700,
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'รายการงานที่ต้องปฏิบัติ',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (_activeJobs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'ไม่มีงานที่ได้รับมอบหมายในขณะนี้\n(ลากลงเพื่อรีเฟรช)',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
          )
        else
          ..._activeJobs.map((job) => _buildJobCard(job, isCompleted: false)),
      ],
    );
  }
  Widget _buildMiniStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJobCard(dynamic job, {required bool isCompleted}) {
    final status = (job['status'] ?? '').toString().toLowerCase().trim();
    final isAssigned = status == 'assigned' || status == 'มอบหมายงาน';
    final isInProgress =
        status == 'in_progress' || status == 'กำลังปฏิบัติงาน';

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
                    '#${job['id']} ${job['machinery_name']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (isAssigned
                                ? Colors.orange
                                : isInProgress
                                    ? Colors.blue
                                    : Colors.green)
                            .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _getStatusThaiLabel(status),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isAssigned
                          ? Colors.orange.shade800
                          : isInProgress
                              ? Colors.blue.shade800
                              : Colors.green.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 18),
            Text('ลูกค้า: ${job['customer_name']} (${job['customer_phone']})'),
            const SizedBox(height: 4),
            Text(
              'เริ่มงาน: ${job['start_date']} (${job['duration']} ${job['rental_type'] == 'hourly' ? 'ชั่วโมง' : 'วัน'})',
            ),
            const SizedBox(height: 4),
            Text('หน้างาน: ${job['site_location']}'),
            if (job['notes'] != null &&
                job['notes'].toString().trim().isNotEmpty &&
                job['notes'] != '-') ...[
              const SizedBox(height: 4),
              Text('หมายเหตุ: ${job['notes']}'),
            ],
            if (!isCompleted) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: isAssigned
                    ? ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text(
                          'เริ่มปฏิบัติงาน',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () =>
                            _updateJobStatus(job['id'], 'in_progress'),
                      )
                    : ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle),
                        label: const Text(
                          'ส่งงานเสร็จสิ้น',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () =>
                            _updateJobStatus(job['id'], 'completed'),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  Widget _buildCompletedJobsPage() {
    if (_completedJobs.isEmpty) {
      return const Center(
        child: Text(
          'ยังไม่มีประวัติงานที่ปฏิบัติเสร็จสิ้น',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: _completedJobs.length,
      itemBuilder: (context, index) =>
          _buildJobCard(_completedJobs[index], isCompleted: true),
    );
  }

  Widget _buildProfileAndIncidentPage() {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            secondary: CircleAvatar(
              backgroundColor: (_isAvailable ? Colors.green : Colors.grey)
                  .withValues(alpha: 0.15),
              child: Icon(
                Icons.directions_car,
                color: _isAvailable ? Colors.green : Colors.grey,
              ),
            ),
            title: const Text(
              'สถานะความพร้อมปฏิบัติงาน',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              _isAvailable
                  ? 'พร้อมรับงาน (บริษัทจ่ายงานให้คุณได้)'
                  : 'พักปฏิบัติงานชั่วคราว',
            ),
            value: _isAvailable,
            activeThumbColor: Colors.green,
            onChanged: (_) => _toggleAvailability(),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            leading: CircleAvatar(
              backgroundColor: Colors.red.withValues(alpha: 0.12),
              child: const Icon(Icons.warning, color: Colors.red),
            ),
            title: const Text(
              'แจ้งเหตุฉุกเฉิน / แจ้งซ่อมเครื่องจักร',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('ส่งรายงานปัญหาหน้างานถึงบริษัททันที'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DriverIncidentScreen(),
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
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor: Colors.grey.shade200,
              child: const Icon(Icons.logout, color: Colors.red),
            ),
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
