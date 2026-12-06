import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/utils/api_config.dart';
import 'package:frontend/utils/storage_helper.dart';

import 'login_screen.dart';

class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({super.key});

  @override
  State<CustomerDashboardScreen> createState() =>
      _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  static String get _baseUrl => ApiConfig.baseUrl;

  int _currentIndex = 0;
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'ทั้งหมด';

  List<dynamic> _machineries = [];
  List<dynamic> _myBookings = [];

  @override
  void initState() {
    super.initState();
    _fetchCustomerData();
  }

  Future<void> _fetchCustomerData() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      final responses = await Future.wait([
        http.get(Uri.parse('$_baseUrl/customer/machineries'), headers: headers),
        http.get(Uri.parse('$_baseUrl/customer/bookings'), headers: headers),
      ]);

      if (responses[0].statusCode == 200) {
        _machineries = jsonDecode(utf8.decode(responses[0].bodyBytes));
      }
      if (responses[1].statusCode == 200) {
        _myBookings = jsonDecode(utf8.decode(responses[1].bodyBytes));
      }
    } catch (e) {
      debugPrint('Error fetching customer mobile data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _cancelBooking(int bookingId) async {
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.patch(
        Uri.parse('$_baseUrl/customer/bookings/$bookingId/cancel'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('ยกเลิกรายการจองเรียบร้อยแล้ว'),
          ),
        );
        _fetchCustomerData();
      }
    } catch (e) {
      debugPrint('Error cancelling booking: $e');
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

  String _getBookingStatusText(String status) {
    switch (status.toLowerCase().trim()) {
      case 'pending':
        return 'รอผู้ให้บริการอนุมัติ';
      case 'approved':
      case 'confirmed':
        return 'อนุมัติแล้ว (รอมอบหมายคนขับ)';
      case 'assigned':
      case 'มอบหมายงาน':
        return 'มอบหมายพนักงานขับรถแล้ว';
      case 'in_progress':
      case 'กำลังปฏิบัติงาน':
        return 'กำลังปฏิบัติงาน';
      case 'completed':
      case 'เสร็จสิ้น':
        return 'เสร็จสิ้นงาน';
      case 'cancelled':
      case 'rejected':
        return 'ยกเลิกแล้ว';
      default:
        return status.isEmpty ? 'รอผู้ให้บริการอนุมัติ' : status;
    }
  }

  Color _getBookingStatusColor(String status) {
    switch (status.toLowerCase().trim()) {
      case 'approved':
      case 'confirmed':
      case 'assigned':
      case 'มอบหมายงาน':
        return Colors.blue;
      case 'in_progress':
      case 'กำลังปฏิบัติงาน':
        return Colors.orange.shade800;
      case 'completed':
      case 'เสร็จสิ้น':
        return Colors.green;
      case 'cancelled':
      case 'rejected':
        return Colors.red;
      default:
        return Colors.amber.shade800;
    }
  }
  @override
  Widget build(BuildContext context) {
    final activeCount = _myBookings.where((b) {
      final st = (b['status'] ?? '').toString().toLowerCase().trim();
      return st != 'completed' &&
          st != 'เสร็จสิ้น' &&
          st != 'cancelled' &&
          st != 'rejected';
    }).length;

    final List<Widget> pages = [
      _buildBrowseMachineryPage(),
      _buildMyBookingsPage(),
      _buildProfilePage(),
    ];

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.amber,
        foregroundColor: Colors.black,
        title: const Text(
          'Heavy Machinery Rental',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูล',
            onPressed: _fetchCustomerData,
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
              onRefresh: _fetchCustomerData,
              child: pages[_currentIndex],
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.amber.shade900,
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: 'เช่าเครื่องจักร',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              label: Text('$activeCount'),
              isLabelVisible: activeCount > 0,
              child: const Icon(Icons.bookmark_added),
            ),
            label: 'รายการจองของฉัน',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'บัญชีผู้ใช้',
          ),
        ],
      ),
    );
  }

  Widget _buildBrowseMachineryPage() {
    final categories = [
      'ทั้งหมด',
      'รถขุด',
      'รถเครน',
      'รถตัก',
      'รถบด',
      'รถบรรทุก',
    ];

    final filtered = _machineries.where((m) {
      final name = (m['name'] ?? '').toString().toLowerCase();
      final brand = (m['brand'] ?? '').toString().toLowerCase();
      final cat = (m['category'] ?? m['type'] ?? '').toString().toLowerCase();

      final matchSearch =
          name.contains(_searchQuery.toLowerCase()) ||
          brand.contains(_searchQuery.toLowerCase());

      if (_selectedCategory == 'ทั้งหมด') return matchSearch;

      final categoryKeywords = <String, List<String>>{
        'รถขุด': ['รถขุด', 'excavator', 'แบคโฮ', 'backhoe'],
        'รถเครน': ['รถเครน', 'crane', 'ปั้นจั่น'],
        'รถตัก': ['รถตัก', 'loader', 'wheel loader'],
        'รถบด': ['รถบด', 'roller', 'compactor'],
        'รถบรรทุก': ['รถบรรทุก', 'truck', 'dump'],
      };

      final keywords =
          categoryKeywords[_selectedCategory] ?? [_selectedCategory.toLowerCase()];
      final matchCat =
          keywords.any((kw) => cat.contains(kw) || name.contains(kw));

      return matchSearch && matchCat;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'ค้นหาชื่อเครื่องจักร, ยี่ห้อ...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          onChanged: (val) => setState(() => _searchQuery = val),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = categories[index];
              final isSelected = _selectedCategory == cat;
              return ChoiceChip(
                label: Text(cat),
                selected: isSelected,
                selectedColor: Colors.amber,
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'ไม่พบเครื่องจักรที่ตรงกับเงื่อนไข',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          )
        else
          ...filtered.map((m) => _buildMachineryCard(m)),
      ],
    );
  }
  Widget _buildMachineryCard(dynamic m) {
    final status = (m['status'] ?? 'available').toString().toLowerCase();
    final isAvailable = status == 'available';
    final imageUrl = m['image_url']?.toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty)
            Image.network(
              imageUrl.startsWith('http') ? imageUrl : '$_baseUrl$imageUrl',
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildImagePlaceholder(),
            )
          else
            _buildImagePlaceholder(),
          Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        m['name'] ?? '-',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (isAvailable ? Colors.green : Colors.orange)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isAvailable ? 'ว่างพร้อมเช่า' : 'ติดภารกิจ',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isAvailable
                              ? Colors.green.shade800
                              : Colors.orange.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'บริษัท: ${m['company_name'] ?? '-'} • ประเภท: ${m['type'] ?? m['category'] ?? '-'}',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '฿${m['daily_rate'] ?? 0}/วัน',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.orange.shade900,
                        fontSize: 15,
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: isAvailable
                          ? () => _showBookingBottomSheet(m)
                          : null,
                      child: const Text(
                        'จองเครื่องจักร',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      height: 130,
      width: double.infinity,
      color: Colors.grey.shade200,
      child: Icon(
        Icons.precision_manufacturing,
        size: 54,
        color: Colors.grey.shade400,
      ),
    );
  }
  void _showBookingBottomSheet(dynamic machinery) {
    final dateController = TextEditingController(
      text: DateTime.now()
          .add(const Duration(days: 1))
          .toString()
          .split(' ')[0],
    );
    final durationController = TextEditingController(text: '1');
    final locationController = TextEditingController();
    final notesController = TextEditingController();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final double rate = (machinery['daily_rate'] ?? 0).toDouble();
          final int duration = int.tryParse(durationController.text) ?? 1;
          final double estimatedTotal = rate * duration;

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'จอง: ${machinery['name']}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: dateController,
                          decoration: const InputDecoration(
                            labelText: 'วันที่เริ่มงาน (YYYY-MM-DD)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: durationController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'จำนวนวัน',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationController,
                    decoration: const InputDecoration(
                      labelText: 'สถานที่หน้างาน',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'รายละเอียดงานเพิ่มเติม (ถ้ามี)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'ราคาประเมินเบื้องต้น: ฿${estimatedTotal.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: isSubmitting
                          ? null
                          : () => _submitBookingRequest(
                              ctx: ctx,
                              machineryId: machinery['id'],
                              startDate: dateController.text.trim(),
                              durationDays: duration,
                              location: locationController.text.trim(),
                              notes: notesController.text.trim(),
                              onLoading: (v) =>
                                  setModalState(() => isSubmitting = v),
                            ),
                      child: isSubmitting
                          ? const CircularProgressIndicator()
                          : const Text(
                              'ยืนยันส่งคำขอจอง',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _submitBookingRequest({
    required BuildContext ctx,
    required int machineryId,
    required String startDate,
    required int durationDays,
    required String location,
    required String notes,
    required Function(bool) onLoading,
  }) async {
    if (location.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('กรุณาระบุสถานที่หน้างาน')));
      return;
    }
    onLoading(true);
    try {
      String? token = await StorageHelper.readToken();
      final res = await http.post(
        Uri.parse('$_baseUrl/customer/bookings'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'machinery_id': machineryId,
          'start_date': startDate,
          'duration_days': durationDays,
          'location': location,
          'notes': notes,
        }),
      );
      if (res.statusCode == 200 || res.statusCode == 201) {
        if (!ctx.mounted) return;
        Navigator.pop(ctx);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('ส่งคำขอจองสำเร็จแล้ว'),
          ),
        );
        _fetchCustomerData();
        setState(() => _currentIndex = 1);
      }
    } finally {
      if (ctx.mounted) onLoading(false);
    }
  }
  Widget _buildMyBookingsPage() {
    if (_myBookings.isEmpty) {
      return const Center(
        child: Text(
          'คุณยังไม่มีรายการจองในระบบ\n(ลากลงเพื่อรีเฟรช)',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: _myBookings.length,
      itemBuilder: (context, index) {
        final b = _myBookings[index];
        final status = (b['status'] ?? '').toString().toLowerCase().trim();
        final statusColor = _getBookingStatusColor(status);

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
                        '#${b['id']} - ${b['machinery_name'] ?? 'เครื่องจักร'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        _getBookingStatusText(status),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                      backgroundColor: statusColor.withValues(alpha: 0.15),
                    ),
                  ],
                ),
                Text('บริษัท: ${b['company_name'] ?? '-'}'),
                Text(
                  'วันที่เริ่มงาน: ${b['start_date'] ?? '-'} (${b['duration_days'] ?? 1} วัน)',
                ),
                Text('หน้างาน: ${b['location'] ?? b['site_location'] ?? '-'}'),
                Text(
                  'ยอดรวม: ฿${b['total_price'] ?? b['estimated_price'] ?? 0}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                if (status == 'pending') ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                      icon: const Icon(Icons.cancel, size: 18),
                      label: const Text('ยกเลิกคำขอจอง'),
                      onPressed: () => _cancelBooking(b['id']),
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

  Widget _buildProfilePage() {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: const ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.amber,
              child: Icon(Icons.person, color: Colors.black),
            ),
            title: Text(
              'บัญชีลูกค้า (Customer Mobile)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('ใช้งานระบบจองเครื่องจักรกลหนัก'),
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
