import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/features/screens/web/web_login_screen.dart';
import 'package:frontend/features/screens/web/provider_profile_screen.dart';
import 'package:frontend/features/screens/web/machinery_management_screen.dart';
import 'package:frontend/features/screens/web/driver_management_screen.dart';
import 'package:frontend/features/screens/web/provider_incident_screen.dart';
import 'package:frontend/features/screens/web/provider_booking_screen.dart';
import 'package:frontend/features/screens/web/provider_gps_map_screen.dart';
import 'package:frontend/utils/api_config.dart'; // <-- เช็ก Path ของไฟล์ api_config.dart ให้ตรงนะครับ

class ProviderAdminHomeScreen extends StatefulWidget {
  const ProviderAdminHomeScreen({super.key});

  @override
  State<ProviderAdminHomeScreen> createState() =>
      _ProviderAdminHomeScreenState();
}

class _ProviderAdminHomeScreenState extends State<ProviderAdminHomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool _isLoading = true;
  bool _hasProfile = true;
  String _companyName = 'กำลังโหลดข้อมูล...';
  int _machineryCount = 0;
  int _driverCount = 0;
  int _quotationCount = 0;
  int _activeJobsCount = 0;
  int _pendingIncidentsCount = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchDashboardStats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchDashboardStats() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final url = Uri.parse('${ApiConfig.baseUrl}/provider/dashboard-stats');
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        setState(() {
          _hasProfile = data['has_profile'] ?? false;
          _companyName = data['company_name'] ?? 'Provider Admin';
          _machineryCount = data['machinery_count'] ?? 0;
          _driverCount = data['driver_count'] ?? 0;
          _quotationCount = data['quotation_count'] ?? 0;
          _activeJobsCount = data['active_jobs_count'] ?? 0;
          _pendingIncidentsCount = data['pending_incidents_count'] ?? 0;
        });
      } else {
        debugPrint('Stats API failed: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      debugPrint('Error fetching stats: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLogout() async {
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
        title: const Text('ศูนย์จัดการงานขนส่ง'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูล',
            onPressed: _fetchDashboardStats,
          ),
          IconButton(
            icon: const Icon(Icons.business),
            tooltip: 'ข้อมูลบริษัท',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProviderProfileScreen(),
                ),
              );
              _fetchDashboardStats();
            },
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
                  if (!_hasProfile)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.shade700),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.amber.shade900,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'คุณยังไม่ได้ตั้งค่าข้อมูลบริษัทผู้ให้บริการ กรุณากรอกข้อมูลบริษัทก่อนเริ่มใช้งานระบบ',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange.shade800,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const ProviderProfileScreen(),
                                ),
                              );
                              _fetchDashboardStats();
                            },
                            child: const Text('ตั้งค่าข้อมูลบริษัท'),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    'ยินดีต้อนรับ, $_companyName',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _buildStatCard(
                        'เครื่องจักรของฉัน',
                        '$_machineryCount คัน',
                        Icons.precision_manufacturing,
                        Colors.orange.shade800,
                      ),
                      const SizedBox(width: 12),
                      _buildStatCard(
                        'พนักงานขับรถ',
                        '$_driverCount คน',
                        Icons.badge,
                        Colors.blue.shade700,
                      ),
                      const SizedBox(width: 12),
                      _buildStatCard(
                        'ใบเสนอราคารออนุมัติ',
                        '$_quotationCount รายการ',
                        Icons.request_quote,
                        Colors.green.shade700,
                      ),
                      const SizedBox(width: 12),
                      _buildStatCard(
                        'กำลังปฏิบัติงาน',
                        '$_activeJobsCount งาน',
                        Icons.sync,
                        Colors.indigo.shade700,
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
                          text:
                              'งานจอง & ติดตาม GPS (${_quotationCount + _activeJobsCount})',
                        ),
                        Tab(
                          text:
                              'เครื่องจักร & คนขับ (${_machineryCount + _driverCount})',
                        ),
                        Tab(
                          text:
                              'แจ้งซ่อม & ตั้งค่าบริษัท ($_pendingIncidentsCount)',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildOperationsTab(),
                        _buildFleetTab(),
                        _buildSupportAndProfileTab(),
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

  Widget _buildOperationsTab() {
    return ListView(
      children: [
        _buildMenuTile(
          title: 'ใบเสนอราคา & คำขอจองใหม่ (Quotations)',
          subtitle: 'ตรวจสอบคำขอเช่าเครื่องจักรจากลูกค้าและกดอนุมัติใบเสนอราคา',
          badgeText: '$_quotationCount รายการ',
          icon: Icons.request_quote,
          color: Colors.green.shade700,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    const ProviderBookingScreen(initialTabIndex: 0),
              ),
            );
            _fetchDashboardStats();
          },
        ),
        _buildMenuTile(
          title: 'งานที่กำลังปฏิบัติงาน & จ่ายงานคนขับ',
          subtitle: 'มอบหมายคนขับรถให้แต่ละงาน และติดตามความคืบหน้าหน้างาน',
          badgeText: '$_activeJobsCount งาน',
          icon: Icons.sync,
          color: Colors.indigo.shade700,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    const ProviderBookingScreen(initialTabIndex: 1),
              ),
            );
            _fetchDashboardStats();
          },
        ),
        _buildMenuTile(
          title: 'แผนที่ติดตามตำแหน่งรถสด (GPS / WebSocket)',
          subtitle: 'ตรวจสอบพิกัด GPS ของคนขับและเครื่องจักรแบบเรียลไทม์',
          badgeText: 'ออนไลน์',
          icon: Icons.map,
          color: Colors.teal.shade700,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ProviderGpsMapScreen(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFleetTab() {
    return ListView(
      children: [
        _buildMenuTile(
          title: 'จัดการเครื่องจักรของฉัน (Machinery Fleet)',
          subtitle: 'เพิ่ม แก้ไข อัปโหลดรูปภาพ และตั้งราคาเช่าเครื่องจักรรายชั่วโมง/รายวัน',
          badgeText: '$_machineryCount คัน',
          icon: Icons.precision_manufacturing,
          color: Colors.orange.shade800,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const MachineryManagementScreen(),
              ),
            );
            _fetchDashboardStats();
          },
        ),
        _buildMenuTile(
          title: 'จัดการพนักงานขับรถ / ผู้ควบคุมเครื่องจักร',
          subtitle: 'สร้างบัญชีเข้าสู่ระบบให้คนขับรถ และตรวจสอบสถานะความพร้อมปฏิบัติงาน',
          badgeText: '$_driverCount คน',
          icon: Icons.badge,
          color: Colors.blue.shade700,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const DriverManagementScreen(),
              ),
            );
            _fetchDashboardStats();
          },
        ),
      ],
    );
  }

  Widget _buildSupportAndProfileTab() {
    return ListView(
      children: [
        _buildMenuTile(
          title: 'รายการแจ้งซ่อม / เหตุฉุกเฉินจากคนขับ',
          subtitle: 'ตรวจสอบรายงานปัญหาเครื่องจักรขัดข้องหรือเหตุฉุกเฉินระหว่างปฏิบัติงาน',
          badgeText: '$_pendingIncidentsCount รายการใหม่',
          icon: Icons.warning_amber_rounded,
          color: Colors.red.shade700,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProviderIncidentScreen(),
              ),
            );
            _fetchDashboardStats();
          },
        ),
        _buildMenuTile(
          title: 'ข้อมูลบริษัทผู้ให้บริการ (Company Profile)',
          subtitle: 'จัดการชื่อบริษัท เลขประจำตัวผู้เสียภาษี เบอร์ติดต่อ และที่ตั้งสำนักงาน',
          badgeText: _hasProfile ? 'ตั้งค่าแล้ว' : 'ยังไม่ตั้งค่า',
          icon: Icons.business_center,
          color: Colors.amber.shade800,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProviderProfileScreen(),
              ),
            );
            _fetchDashboardStats();
          },
        ),
      ],
    );
  }

  Widget _buildMenuTile({
    required String title,
    required String subtitle,
    required String badgeText,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color, size: 26),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(subtitle),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                badgeText,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
