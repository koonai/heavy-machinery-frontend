import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/utils/api_config.dart';
import 'package:frontend/utils/storage_helper.dart';

import 'login_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static String get _baseUrl => ApiConfig.baseUrl;

  int _currentIndex = 0;
  bool _isLoading = true;

  List<dynamic> _users = [];
  List<dynamic> _providers = [];
  List<dynamic> _machineries = [];
  List<dynamic> _bookings = [];

  @override
  void initState() {
    super.initState();
    _fetchAdminData();
  }

  Future<void> _fetchAdminData() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      final responses = await Future.wait([
        http.get(Uri.parse('$_baseUrl/admin/users'), headers: headers),
        http.get(Uri.parse('$_baseUrl/admin/providers'), headers: headers),
        http.get(Uri.parse('$_baseUrl/admin/machineries'), headers: headers),
        http.get(Uri.parse('$_baseUrl/admin/bookings'), headers: headers),
      ]);

      if (responses[0].statusCode == 200) {
        _users = jsonDecode(utf8.decode(responses[0].bodyBytes));
      }
      if (responses[1].statusCode == 200) {
        _providers = jsonDecode(utf8.decode(responses[1].bodyBytes));
      }
      if (responses[2].statusCode == 200) {
        _machineries = jsonDecode(utf8.decode(responses[2].bodyBytes));
      }
      if (responses[3].statusCode == 200) {
        _bookings = jsonDecode(utf8.decode(responses[3].bodyBytes));
      }
    } catch (e) {
      debugPrint('Error fetching admin mobile data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _approveProvider(int providerId) async {
    try {
      String? token = await StorageHelper.readToken();
      final res = await http.patch(
        Uri.parse('$_baseUrl/admin/providers/$providerId/approve'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      if (res.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('อนุมัติผู้ให้บริการเรียบร้อยแล้ว'),
          ),
        );
        _fetchAdminData();
      }
    } catch (e) {
      debugPrint('Error approving provider: $e');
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
    final pendingProvidersCount = _providers
        .where((p) => p['is_active'] == false)
        .length;

    final List<Widget> pages = [
      _buildOverviewPage(pendingProvidersCount),
      _buildProvidersApprovalPage(),
      _buildUsersListPage(),
    ];

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.amber,
        foregroundColor: Colors.black,
        title: const Text(
          'Admin Mobile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูล',
            onPressed: _fetchAdminData,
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
              onRefresh: _fetchAdminData,
              child: pages[_currentIndex],
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.amber.shade900,
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'ภาพรวมระบบ',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              label: Text('$pendingProvidersCount'),
              isLabelVisible: pendingCountCheck(pendingProvidersCount),
              child: const Icon(Icons.verified_user),
            ),
            label: 'อนุมัติผู้ให้บริการ',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'ผู้ใช้งาน',
          ),
        ],
      ),
    );
  }

  bool pendingCountCheck(int count) => count > 0;

  Widget _buildOverviewPage(int pendingProvidersCount) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        const Text(
          'สรุปภาพรวมแพลตฟอร์ม',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.9,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildStatCard(
              'ผู้ใช้งานทั้งหมด',
              '${_users.length}',
              Icons.people,
              Colors.blue,
              () => setState(() => _currentIndex = 2),
            ),
            _buildStatCard(
              'เครื่องจักรทั้งหมด',
              '${_machineries.length}',
              Icons.local_shipping,
              Colors.orange,
              () {},
            ),
            _buildStatCard(
              'รายการจองบริการ',
              '${_bookings.length}',
              Icons.book_online,
              Colors.green,
              () {},
            ),
            _buildStatCard(
              'รออนุมัติผู้ให้บริการ',
              '$pendingProvidersCount',
              Icons.pending_actions,
              Colors.redAccent,
              () => setState(() => _currentIndex = 1),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String count,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 30, color: color),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 4),
              Text(
                count,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _buildProvidersApprovalPage() {
    if (_providers.isEmpty) {
      return const Center(
        child: Text(
          'ยังไม่มีข้อมูลผู้ให้บริการในระบบ\n(ลากลงเพื่อรีเฟรช)',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: _providers.length,
      itemBuilder: (context, index) {
        final p = _providers[index];
        final bool isApproved = p['is_active'] == true;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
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
                        p['company_name'] ??
                            p['owner_name'] ??
                            'บริษัทผู้ให้บริการ',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        isApproved ? 'อนุมัติแล้ว' : 'รออนุมัติ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isApproved
                              ? Colors.green.shade800
                              : Colors.orange.shade900,
                        ),
                      ),
                      backgroundColor:
                          (isApproved ? Colors.green : Colors.orange)
                              .withValues(alpha: 0.15),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('เจ้าของบัญชี: ${p['owner_name'] ?? '-'}'),
                Text('อีเมล: ${p['owner_email'] ?? p['email'] ?? '-'}'),
                Text('เบอร์โทร: ${p['phone'] ?? '-'}'),
                if (!isApproved) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.check_circle),
                      label: const Text('อนุมัติผู้ให้บริการรายนี้'),
                      onPressed: () => _approveProvider(p['id']),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildUsersListPage() {
    if (_users.isEmpty) {
      return const Center(
        child: Text(
          'ยังไม่มีข้อมูลผู้ใช้งานในระบบ',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final u = _users[index];
        final role = (u['role'] ?? 'customer').toString();

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.amber.withValues(alpha: 0.25),
              child: const Icon(Icons.person, color: Colors.black87),
            ),
            title: Text(
              u['full_name'] ?? u['email'] ?? '-',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${u['email'] ?? '-'}\nบทบาท: $role'),
            isThreeLine: true,
          ),
        );
      },
    );
  }
}
