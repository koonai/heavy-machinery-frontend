import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/features/screens/web/web_login_screen.dart';
import 'package:frontend/utils/api_config.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen>
    with SingleTickerProviderStateMixin {
  static final String _baseUrl = ApiConfig.baseUrl;

  late TabController _tabController;
  List<dynamic> _machineries = [];
  List<dynamic> _myBookings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    await Future.wait([_fetchMachineries(), _fetchMyBookings()]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _fetchMachineries() async {
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/customer/machineries'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      if (response.statusCode == 200) {
        setState(() {
          _machineries = jsonDecode(utf8.decode(response.bodyBytes));
        });
      }
    } catch (e) {
      debugPrint('Error fetching machineries: $e');
    }
  }

  Future<void> _fetchMyBookings() async {
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/customer/bookings'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      if (response.statusCode == 200) {
        setState(() {
          _myBookings = jsonDecode(utf8.decode(response.bodyBytes));
        });
      }
    } catch (e) {
      debugPrint('Error fetching bookings: $e');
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

  void _showBookingDialog(Map<String, dynamic> machinery) {
    final dateCtrl = TextEditingController(
      text: DateTime.now()
          .add(const Duration(days: 1))
          .toString()
          .split(' ')[0],
    );
    final daysCtrl = TextEditingController(text: '1');
    final locationCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    bool isSubmitting = false;

    final double dailyRate = (machinery['daily_rate'] ?? 0).toDouble();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          int days = int.tryParse(daysCtrl.text) ?? 1;
          if (days < 1) days = 1;
          double estimatedTotal = dailyRate * days;

          return AlertDialog(
            title: Text('จองรถ: ${machinery['name']}'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ผู้ให้บริการ: ${machinery['company_name']}',
                      style: TextStyle(
                        color: Colors.orange.shade800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'อัตราค่าเช่า: ${dailyRate.toStringAsFixed(0)} บาท / วัน',
                    ),
                    const Divider(height: 24),
                    TextField(
                      controller: dateCtrl,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'วันที่เริ่มใช้งาน *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      onTap: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now().add(
                            const Duration(days: 1),
                          ),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            dateCtrl.text = picked.toString().split(' ')[0];
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: daysCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'จำนวนวันที่เช่า (วัน) *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.timelapse),
                      ),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationCtrl,
                      decoration: const InputDecoration(
                        labelText: 'สถานที่ปฏิบัติงาน / หน้างาน *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'รายละเอียดลักษณะงานเพิ่มเติม (ถ้ามี)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Text(
                        'ยอดประเมินเบื้องต้น: ${estimatedTotal.toStringAsFixed(0)} บาท',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(context),
                child: const Text('ยกเลิก'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade800,
                  foregroundColor: Colors.white,
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (locationCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('กรุณาระบุสถานที่ปฏิบัติงาน'),
                            ),
                          );
                          return;
                        }
                        setDialogState(() => isSubmitting = true);
                        try {
                          String? token = await StorageHelper.readToken();
                          final response = await http.post(
                            Uri.parse('$_baseUrl/customer/bookings'),
                            headers: {
                              'Authorization': 'Bearer $token',
                              'Content-Type': 'application/json',
                            },
                            body: jsonEncode({
                              'machinery_id': machinery['id'],
                              'start_date': dateCtrl.text.trim(),
                              'duration_days': int.tryParse(daysCtrl.text) ?? 1,
                              'location': locationCtrl.text.trim(),
                              'notes': notesCtrl.text.trim(),
                            }),
                          );

                          if (response.statusCode == 200) {
                            if (!context.mounted) return;
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: Colors.green,
                                content: Text(
                                  'ส่งคำขอจองรถหรือเครื่องจักรสำเร็จ!',
                                ),
                              ),
                            );
                            _loadAllData();
                          }
                        } catch (e) {
                          debugPrint('Error creating booking: $e');
                        } finally {
                          if (context.mounted) {
                            setDialogState(() => isSubmitting = false);
                          }
                        }
                      },
                child: Text(isSubmitting ? 'กำลังส่งคำขอ...' : 'ยืนยันการจอง'),
              ),
            ],
          );
        },
      ),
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
    int activeBookingsCount = _myBookings.where((b) {
      final status = (b['status'] ?? '').toString().toLowerCase().trim();
      return status == 'pending' ||
          status == 'approved' ||
          status == 'confirmed' ||
          status == 'assigned' ||
          status == 'มอบหมายงาน' ||
          status == 'in_progress' ||
          status == 'กำลังปฏิบัติงาน';
    }).length;


    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.orange.shade800,
        foregroundColor: Colors.white,
        title: const Text('ศูนย์บริการเช่าเครื่องจักรหนัก'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูล',
            onPressed: _loadAllData,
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
                    'ค้นหาและจองเครื่องจักรกลหนักพร้อมผู้ควบคุม',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _buildStatCard(
                        'เครื่องจักรพร้อมเช่า',
                        '${_machineries.length} คัน',
                        Icons.precision_manufacturing,
                        Colors.orange.shade800,
                      ),
                      const SizedBox(width: 12),
                      _buildStatCard(
                        'รายการจองกำลังดำเนินการ',
                        '$activeBookingsCount งาน',
                        Icons.sync,
                        Colors.blue.shade700,
                      ),
                      const SizedBox(width: 12),
                      _buildStatCard(
                        'ประวัติการจองทั้งหมด',
                        '${_myBookings.length} รายการ',
                        Icons.receipt_long,
                        Colors.green.shade700,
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
                              'เครื่องจักรพร้อมให้เช่า (${_machineries.length})',
                        ),
                        Tab(text: 'รายการจองของฉัน (${_myBookings.length})'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [_buildMachineriesTab(), _buildMyBookingsTab()],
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

  Widget _buildMachineriesTab() {
    if (_machineries.isEmpty) {
      return const Center(
        child: Text(
          'ยังไม่มีเครื่องจักรเปิดให้เช่าในระบบขณะนี้',
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      itemCount: _machineries.length,
      itemBuilder: (context, index) {
        final m = _machineries[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 10,
            ),
            leading: CircleAvatar(
              radius: 26,
              backgroundColor: Colors.orange.shade100,
              child: Icon(
                Icons.precision_manufacturing,
                color: Colors.orange.shade800,
                size: 28,
              ),
            ),
            title: Text(
              m['name'] ?? 'เครื่องจักร',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text('ผู้ให้บริการ: ${m['company_name']}'),
                Text(
                  'อัตราค่าเช่า: ${m['daily_rate']} บาท/วัน',
                  style: TextStyle(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            trailing: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade800,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _showBookingDialog(m),
              icon: const Icon(Icons.event_available),
              label: const Text('จองใช้งาน'),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMyBookingsTab() {
    if (_myBookings.isEmpty) {
      return const Center(
        child: Text(
          'คุณยังไม่มีรายการจองเครื่องจักร',
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      itemCount: _myBookings.length,
      itemBuilder: (context, index) {
        final b = _myBookings[index];
        final status = (b['status'] ?? 'pending').toString();
        final color = _getBookingStatusColor(status);

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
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
              backgroundColor: color.withValues(alpha: 0.12),
              child: Text(
                '#${b['id']}',
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              '${b['machinery_name']} (${b['company_name']})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'เริ่มงาน: ${b['start_date']} | ระยะเวลา: ${b['duration_days']} วัน | หน้างาน: ${b['location']}',
              ),
            ),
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
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _getBookingStatusText(status),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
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
