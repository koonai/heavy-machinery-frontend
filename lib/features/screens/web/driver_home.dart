import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/utils/gps_tracker_service.dart';
import 'package:frontend/features/screens/web/driver_incident_screen.dart';
import 'package:frontend/features/screens/web/web_login_screen.dart';
import 'package:frontend/utils/api_config.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen>
    with SingleTickerProviderStateMixin {
  static final String _baseUrl = ApiConfig.baseUrl;

  late TabController _tabController;
  bool _isLoading = true;
  String _driverName = 'พนักงานขับรถ / ผู้ควบคุมเครื่องจักร';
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
    _tabController = TabController(length: 3, vsync: this);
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
    _tabController.dispose();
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
  String _getStatusThaiLabel(String status) {
    switch (status.toLowerCase().trim()) {
      case 'assigned':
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

  Future<void> _handleLogout() async {
    GpsTrackerService.stopTracking();
    await StorageHelper.clearToken();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const WebLoginScreen()),
      (route) => false,
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.orange.shade800,
        foregroundColor: Colors.white,
        title: const Text('ศูนย์ปฏิบัติงานพนักงานขับรถ / ผู้ควบคุมเครื่องจักร'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูล',
            onPressed: _fetchAllDriverData,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'ออกจากระบบ',
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ยินดีต้อนรับ, $_driverName',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_companyName.isNotEmpty)
                            Text(
                              'สังกัด: $_companyName',
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.orange.shade900,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _isGpsConnected
                              ? Colors.green.shade50
                              : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _isGpsConnected
                                ? Colors.green.shade300
                                : Colors.red.shade300,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isGpsConnected ? Icons.gps_fixed : Icons.gps_off,
                              size: 18,
                              color: _isGpsConnected
                                  ? Colors.green
                                  : Colors.red,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _gpsStatus,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _isGpsConnected
                                    ? Colors.green.shade800
                                    : Colors.red.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _buildStatCard(
                        'งานที่ได้รับมอบหมาย',
                        '$_todayJobsCount งาน',
                        Icons.assignment,
                        Colors.orange.shade800,
                      ),
                      const SizedBox(width: 12),
                      _buildStatCard(
                        'งานที่เสร็จสิ้นแล้ว',
                        '$_completedJobsCount งาน',
                        Icons.task_alt,
                        Colors.blue.shade700,
                      ),
                      const SizedBox(width: 12),
                      _buildStatCard(
                        'สถานะปัจจุบัน',
                        _isAvailable ? 'พร้อมปฏิบัติงาน' : 'พักปฏิบัติงาน',
                        Icons.directions_car,
                        _isAvailable ? Colors.green.shade700 : Colors.grey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      labelColor: Colors.orange.shade900,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Colors.orange.shade800,
                      tabs: [
                        Tab(
                          text: 'งานที่ได้รับมอบหมาย (${_activeJobs.length})',
                        ),
                        Tab(
                          text:
                              'ประวัติงานที่เสร็จสิ้น (${_completedJobs.length})',
                        ),
                        const Tab(text: 'สถานะ & แจ้งเหตุฉุกเฉิน'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildJobsListTab(_activeJobs, isCompletedTab: false),
                        _buildJobsListTab(_completedJobs, isCompletedTab: true),
                        _buildSettingsAndIncidentTab(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJobsListTab(
    List<dynamic> jobsList, {
    required bool isCompletedTab,
  }) {
    if (jobsList.isEmpty) {
      return Center(
        child: Text(
          isCompletedTab
              ? 'ยังไม่มีประวัติงานที่ปฏิบัติเสร็จสิ้น'
              : 'ไม่มีงานที่ได้รับมอบหมายในขณะนี้',
          style: const TextStyle(color: Colors.grey, fontSize: 15),
        ),
      );
    }

    return ListView.builder(
      itemCount: jobsList.length,
      itemBuilder: (context, index) {
        final job = jobsList[index];
        final status = (job['status'] ?? '').toString().toLowerCase().trim();
        final isAssigned = status == 'assigned';
        final isInProgress =
            status == 'in_progress' || status == 'กำลังปฏิบัติงาน';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '#${job['id']} - ${job['machinery_name']}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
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
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _getStatusThaiLabel(status),
                        style: TextStyle(
                          fontSize: 12,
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
                const SizedBox(height: 8),
                Text(
                  'ลูกค้า: ${job['customer_name']} | เบอร์โทร: ${job['customer_phone']}',
                ),
                Text(
                  'เริ่มงาน: ${job['start_date']} | ระยะเวลา: ${job['duration']} ${job['rental_type'] == 'hourly' ? 'ชั่วโมง' : 'วัน'}',
                ),
                Text('สถานที่หน้างาน: ${job['site_location']}'),
                if (job['notes'] != null &&
                    job['notes'].toString().trim().isNotEmpty &&
                    job['notes'] != '-')
                  Text('หมายเหตุ: ${job['notes']}'),
                if (!isCompletedTab) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (isAssigned)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade700,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('เริ่มปฏิบัติงาน'),
                          onPressed: () =>
                              _updateJobStatus(job['id'], 'in_progress'),
                        ),
                      if (isInProgress)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.check_circle),
                          label: const Text('ส่งงานเสร็จสิ้น'),
                          onPressed: () =>
                              _updateJobStatus(job['id'], 'completed'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
  Widget _buildSettingsAndIncidentTab() {
    return ListView(
      children: [
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 10,
            ),
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: (_isAvailable ? Colors.green : Colors.grey)
                  .withValues(alpha: 0.15),
              child: Icon(
                Icons.directions_car,
                color: _isAvailable ? Colors.green : Colors.grey,
                size: 26,
              ),
            ),
            title: const Text(
              'สถานะความพร้อมปฏิบัติงาน (พร้อม)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Text(
              _isAvailable
                  ? 'กำลังเปิดรับงานตามปกติ (บริษัทสามารถจ่ายงานให้คุณได้)'
                  : 'กำลังพักปฏิบัติงานชั่วคราว',
            ),
            trailing: Switch(
              value: _isAvailable,
              activeThumbColor: Colors.green,
              onChanged: (_) => _toggleAvailability(),
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 10,
            ),
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: Colors.red.withValues(alpha: 0.12),
              child: const Icon(Icons.warning, color: Colors.red, size: 26),
            ),
            title: const Text(
              'แจ้งเหตุฉุกเฉิน / แจ้งซ่อมรถ',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: const Text(
              'ส่งรายงานปัญหารถหรือเครื่องจักรขัดข้องหรืออุบัติเหตุถึงผู้ดูแลบริษัททันที',
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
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
      ],
    );
  }
}
