import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/utils/api_config.dart';

class MachineryManagementScreen extends StatefulWidget {
  const MachineryManagementScreen({super.key});

  @override
  State<MachineryManagementScreen> createState() =>
      _MachineryManagementScreenState();
}

class _MachineryManagementScreenState extends State<MachineryManagementScreen> {
  List<dynamic> _machineries = [];
  bool _isLoading = true;

  final List<String> _categories = [
    'รถขุด (Excavator)',
    'รถเครน (Crane)',
    'รถบรรทุกสิบล้อ / ดั๊มพ์ (Dump Truck)',
    'รถตักล้อยาง (Wheel Loader)',
    'รถบดถนน (Road Roller)',
    'รถแบคโฮหน้าตักหลังขุด (Backhoe)',
    'อื่นๆ',
  ];

  @override
  void initState() {
    super.initState();
    _fetchMachineries();
  }

  Future<void> _fetchMachineries() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.get(
        Uri.parse(
          '${ApiConfig.baseUrl}'
          '/machinery/',
        ),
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
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteMachinery(int id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบเครื่องจักร'),
        content: Text('คุณต้องการลบ "$name" ออกจากระบบใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'ลบข้อมูล',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      String? token = await StorageHelper.readToken();
      final response = await http.delete(
        Uri.parse(
          '${ApiConfig.baseUrl}'
          '/machinery/$id',
        ),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('ลบข้อมูลเครื่องจักรสำเร็จ'),
          ),
        );
        _fetchMachineries();
      }
    } catch (e) {
      debugPrint('Error deleting machinery: $e');
    }
  }

  void _showMachineryFormDialog({Map<String, dynamic>? item}) {
    final isEdit = item != null;
    final nameCtrl = TextEditingController(text: item?['name'] ?? '');
    final plateCtrl = TextEditingController(text: item?['license_plate'] ?? '');
    final hourlyCtrl = TextEditingController(
      text: item != null ? item['hourly_rate'].toString() : '0',
    );
    final dailyCtrl = TextEditingController(
      text: item != null ? item['daily_rate'].toString() : '0',
    );
    final descCtrl = TextEditingController(text: item?['description'] ?? '');

    String selectedCategory =
        (item != null && _categories.contains(item['category']))
        ? item['category']
        : _categories.first;
    String selectedStatus = item?['status'] ?? 'available';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            isEdit ? 'แก้ไขข้อมูลเครื่องจักร' : 'เพิ่มเครื่องจักรใหม่',
          ),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText:
                          'ชื่อ / รุ่นเครื่องจักร * (เช่น Komatsu PC200)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'ประเภทเครื่องจักร *',
                      border: OutlineInputBorder(),
                    ),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) =>
                        setDialogState(() => selectedCategory = val!),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: plateCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ทะเบียนรถ / รหัสเครื่องจักร',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hourlyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'ค่าเช่า / ชั่วโมง (บาท)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: dailyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'ค่าเช่า / วัน (บาท)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'สถานะความพร้อมใช้งาน',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'available',
                        child: Text('ว่างพร้อมรับงาน (Available)'),
                      ),
                      DropdownMenuItem(
                        value: 'busy',
                        child: Text('กำลังปฏิบัติงาน (Busy)'),
                      ),
                      DropdownMenuItem(
                        value: 'maintenance',
                        child: Text('ซ่อมบำรุง (Maintenance)'),
                      ),
                    ],
                    onChanged: (val) =>
                        setDialogState(() => selectedStatus = val!),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'รายละเอียดเพิ่มเติม / สเปคเครื่องจักร',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade800,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('กรุณากรอกชื่อเครื่องจักร')),
                  );
                  return;
                }

                String? token = await StorageHelper.readToken();
                final body = jsonEncode({
                  'name': nameCtrl.text.trim(),
                  'category': selectedCategory,
                  'license_plate': plateCtrl.text.trim(),
                  'hourly_rate': double.tryParse(hourlyCtrl.text) ?? 0.0,
                  'daily_rate': double.tryParse(dailyCtrl.text) ?? 0.0,
                  'status': selectedStatus,
                  'description': descCtrl.text.trim(),
                });

                final headers = {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                };

                final url = isEdit
                    ? Uri.parse(
                        '${ApiConfig.baseUrl}'
                        '/machinery/${item['id']}',
                      )
                    : Uri.parse(
                        '${ApiConfig.baseUrl}'
                        '/machinery/',
                      );

                final response = isEdit
                    ? await http.put(url, headers: headers, body: body)
                    : await http.post(url, headers: headers, body: body);

                if (response.statusCode == 200) {
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: Colors.green,
                      content: Text(
                        isEdit
                            ? 'อัปเดตข้อมูลสำเร็จ'
                            : 'เพิ่มเครื่องจักรสำเร็จ',
                      ),
                    ),
                  );
                  _fetchMachineries();
                } else {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: Colors.red,
                      content: Text('บันทึกข้อมูลไม่สำเร็จ'),
                    ),
                  );
                }
              },
              child: Text(isEdit ? 'บันทึกการแก้ไข' : 'เพิ่มเครื่องจักร'),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'available':
        return Colors.green;
      case 'busy':
        return Colors.orange;
      case 'maintenance':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'available':
        return 'ว่างพร้อมรับงาน';
      case 'busy':
        return 'กำลังปฏิบัติงาน';
      case 'maintenance':
        return 'ซ่อมบำรุง';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.orange.shade800,
        foregroundColor: Colors.white,
        title: const Text('จัดการเครื่องจักรของฉัน (My Machinery)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูล',
            onPressed: _fetchMachineries,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.orange.shade800,
        foregroundColor: Colors.white,
        onPressed: () => _showMachineryFormDialog(),
        icon: const Icon(Icons.add),
        label: const Text('เพิ่มเครื่องจักร'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _machineries.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.precision_manufacturing_outlined,
                    size: 72,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ยังไม่มีรายการเครื่องจักรในระบบ',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'กดปุ่ม "+ เพิ่มเครื่องจักร" ด้านล่างขวาเพื่อเริ่มต้น',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: ListView.builder(
                itemCount: _machineries.length,
                itemBuilder: (context, index) {
                  final item = _machineries[index];
                  final status = item['status'] ?? 'available';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      leading: CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.orange.shade100,
                        child: Icon(
                          Icons.precision_manufacturing,
                          color: Colors.orange.shade800,
                        ),
                      ),
                      title: Row(
                        children: [
                          Text(
                            item['name'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(status)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _getStatusText(status),
                              style: TextStyle(
                                color: _getStatusColor(status),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'ประเภท: ${item['category']} | ทะเบียน: ${item['license_plate'] ?? '-'} | ค่าเช่า: ${item['hourly_rate']} บ./ชม. (${item['daily_rate']} บ./วัน)',
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            tooltip: 'แก้ไข',
                            onPressed: () =>
                                _showMachineryFormDialog(item: item),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            tooltip: 'ลบ',
                            onPressed: () =>
                                _deleteMachinery(item['id'], item['name']),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
