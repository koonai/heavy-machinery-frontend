import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/api_config.dart';
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/features/screens/web/web_login_screen.dart';

class PlatformAdminHomeScreen extends StatefulWidget {
  const PlatformAdminHomeScreen({super.key});

  @override
  State<PlatformAdminHomeScreen> createState() =>
      _PlatformAdminHomeScreenState();
}

class _PlatformAdminHomeScreenState extends State<PlatformAdminHomeScreen>
    with SingleTickerProviderStateMixin {
  static String get _baseUrl => ApiConfig.baseUrl;

  late TabController _tabController;
  bool _isLoading = true;

  Map<String, dynamic> _overview = {};
  List<dynamic> _providers = [];
  List<dynamic> _users = [];
  List<dynamic> _bookings = [];
  List<dynamic> _machineries = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchAllAdminData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchAllAdminData() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      final responses = await Future.wait([
        http.get(Uri.parse('$_baseUrl/admin/overview'), headers: headers),
        http.get(Uri.parse('$_baseUrl/admin/providers'), headers: headers),
        http.get(Uri.parse('$_baseUrl/admin/users'), headers: headers),
        http.get(Uri.parse('$_baseUrl/admin/bookings'), headers: headers),
        http.get(Uri.parse('$_baseUrl/admin/machineries'), headers: headers),
      ]);

      if (responses[0].statusCode == 200) {
        _overview = jsonDecode(utf8.decode(responses[0].bodyBytes));
      }
      if (responses[1].statusCode == 200) {
        _providers = jsonDecode(utf8.decode(responses[1].bodyBytes));
      }
      if (responses[2].statusCode == 200) {
        _users = jsonDecode(utf8.decode(responses[2].bodyBytes));
      }
      if (responses[3].statusCode == 200) {
        _bookings = jsonDecode(utf8.decode(responses[3].bodyBytes));
      }
      if (responses[4].statusCode == 200) {
        _machineries = jsonDecode(utf8.decode(responses[4].bodyBytes));
      }
    } catch (e) {
      debugPrint('Error fetching admin data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleUserStatus(int userId) async {
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.patch(
        Uri.parse('$_baseUrl/admin/users/$userId/toggle-active'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('อัปเดตสถานะผู้ใช้งานสำเร็จ'),
          ),
        );
        _fetchAllAdminData();
      } else {
        final err = jsonDecode(utf8.decode(response.bodyBytes));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text(err['detail'] ?? 'ไม่สามารถเปลี่ยนสถานะได้'),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error toggling user: $e');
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
        title: const Text('ศูนย์ควบคุมระบบกลาง'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูลทั้งระบบ',
            onPressed: _fetchAllAdminData,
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
                  const Text(
                    'ภาพรวมแพลตฟอร์มให้บริการรถและเครื่องจักร',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final bool isNarrow = constraints.maxWidth < 850;
                      final cards = [
                        _buildStatCard(
                          'บริษัทผู้ให้บริการ',
                          '${_overview['total_providers'] ?? 0} บริษัท',
                          Icons.business,
                          Colors.orange.shade800,
                        ),
                        _buildStatCard(
                          'ผู้ใช้งานทั้งหมด',
                          '${_overview['total_users'] ?? 0} บัญชี',
                          Icons.people,
                          Colors.blue.shade700,
                        ),
                        _buildStatCard(
                          'รถและเครื่องจักรในระบบ',
                          '${_overview['total_machineries'] ?? 0} คัน',
                          Icons.precision_manufacturing,
                          Colors.teal.shade700,
                        ),
                        _buildStatCard(
                          'รายการจองทั้งหมด',
                          '${_overview['total_bookings'] ?? 0} งาน',
                          Icons.assignment_turned_in,
                          Colors.indigo.shade700,
                        ),
                      ];

                      if (isNarrow) {
                        return Column(
                          children: [
                            Row(
                              children: [
                                cards[0],
                                const SizedBox(width: 12),
                                cards[1],
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                cards[2],
                                const SizedBox(width: 12),
                                cards[3],
                              ],
                            ),
                          ],
                        );
                      }
                      return Row(
                        children: [
                          cards[0],
                          const SizedBox(width: 12),
                          cards[1],
                          const SizedBox(width: 12),
                          cards[2],
                          const SizedBox(width: 12),
                          cards[3],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      isScrollable: false,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicatorWeight: 3,
                      labelColor: Colors.indigo.shade900,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Colors.indigo.shade900,
                      tabs: [
                        _buildEqualTab('บริษัทผู้ให้บริการ (${_providers.length})'),
                        _buildEqualTab('ผู้ใช้งานทั้งหมด (${_users.length})'),
                        _buildEqualTab(
                          'รถและเครื่องจักรในระบบ (${_machineries.length})',
                        ),
                        _buildEqualTab('รายการจองในระบบ (${_bookings.length})'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildProvidersTab(),
                        _buildUsersTab(),
                        _buildMachineriesTab(),
                        _buildBookingsTab(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
  
  Widget _buildEqualTab(String text) {
    return Tab(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text),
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
          padding: const EdgeInsets.all(14.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProvidersTab() {
    if (_providers.isEmpty) {
      return const Center(child: Text('ยังไม่มีบริษัทผู้ให้บริการในระบบ'));
    }
    return ListView.builder(
      itemCount: _providers.length,
      itemBuilder: (context, index) {
        final p = _providers[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.orange.shade100,
              child: Icon(Icons.business, color: Colors.orange.shade800),
            ),
            title: Text(
              '${p['company_name']} (เลขผู้เสียภาษี: ${p['tax_id'] ?? '-'})',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'ผู้ดูแล: ${p['owner_name']} (${p['owner_email']}) | โทร: ${p['phone']}\nที่อยู่: ${p['address']}',
            ),
            isThreeLine: true,
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'รถและเครื่องจักร: ${p['machinery_count']} คัน',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'พนักงานขับรถ: ${p['driver_count']} คน',
                  style: const TextStyle(color: Colors.blue),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  Widget _buildUsersTab() {
    if (_users.isEmpty) {
      return const Center(child: Text('ไม่พบข้อมูลผู้ใช้งาน'));
    }
    return ListView.builder(
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final u = _users[index];
        final bool isActive = u['is_active'] ?? true;
        final String role = (u['role'] ?? '').toString().toUpperCase();

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.indigo.shade100,
              child: Icon(Icons.person, color: Colors.indigo.shade800),
            ),
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    u['full_name'] ?? '',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    role,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo.shade800,
                    ),
                  ),
                ),
              ],
            ),
            subtitle: Text('อีเมล: ${u['email']} | เบอร์โทร: ${u['phone']}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isActive ? 'ปกติ' : 'ถูกระงับ',
                  style: TextStyle(
                    color: isActive ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Switch(
                  value: isActive,
                  activeThumbColor: Colors.green,
                  onChanged: (_) => _toggleUserStatus(u['id']),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMachineriesTab() {
    if (_machineries.isEmpty) {
      return const Center(child: Text('ยังไม่มีรถและเครื่องจักรในระบบ'));
    }
    return ListView.builder(
      itemCount: _machineries.length,
      itemBuilder: (context, index) {
        final m = _machineries[index];
        final String status = (m['status'] ?? 'available')
            .toString()
            .toUpperCase();
        final bool isAvailable = status == 'AVAILABLE';

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.teal.shade100,
              child: Icon(
                Icons.precision_manufacturing,
                color: Colors.teal.shade800,
              ),
            ),
            title: Text(
              '${m['name']} (${m['brand'] ?? '-'} ${m['model'] ?? ''}) — บริษัท: ${m['company_name']}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'ประเภท: ${m['category'] ?? '-'} | ทะเบียน/รหัส: ${m['license_plate'] ?? '-'} | ค่าเช่ารายวัน: ฿${m['daily_rate']}',
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: (isAvailable ? Colors.green : Colors.orange).withValues(
                  alpha: 0.15,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                status,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isAvailable
                      ? Colors.green.shade800
                      : Colors.orange.shade800,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
  Widget _buildBookingsTab() {
    if (_bookings.isEmpty) {
      return const Center(child: Text('ยังไม่มีรายการจองในระบบ'));
    }
    return ListView.builder(
      itemCount: _bookings.length,
      itemBuilder: (context, index) {
        final b = _bookings[index];
        final String status = (b['status'] ?? '').toString().toUpperCase();

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.teal.shade100,
              child: Text(
                '#${b['id']}',
                style: TextStyle(
                  color: Colors.teal.shade900,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              '${b['machinery_name']} — บริษัท: ${b['company_name']}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'ลูกค้า: ${b['customer_name']} | คนขับ: ${b['driver_name']} | เริ่มงาน: ${b['start_date']}\nหน้างาน: ${b['site_location']}',
            ),
            isThreeLine: true,
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade800,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '฿${b['total_price']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
