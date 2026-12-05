import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/utils/api_config.dart';

class DriverManagementScreen extends StatefulWidget {
  const DriverManagementScreen({super.key});

  @override
  State<DriverManagementScreen> createState() => _DriverManagementScreenState();
}

class _DriverManagementScreenState extends State<DriverManagementScreen> {
  List<dynamic> _drivers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDrivers();
  }

  Future<void> _fetchDrivers() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.get(
        Uri.parse(
          '${ApiConfig.baseUrl}'
          '/drivers/',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          _drivers = jsonDecode(utf8.decode(response.bodyBytes));
        });
      }
    } catch (e) {
      debugPrint('Error fetching drivers: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteDriver(int id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบพนักงานขับรถ'),
        content: Text('คุณต้องการลบ "$name" ออกจากสังกัดใช่หรือไม่?'),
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
          '/drivers/$id',
        ),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('ลบข้อมูลพนักงานขับรถสำเร็จ'),
          ),
        );
        _fetchDrivers();
      }
    } catch (e) {
      debugPrint('Error deleting driver: $e');
    }
  }

  void _showDriverFormDialog({Map<String, dynamic>? item}) {
    final isEdit = item != null;
    final nameCtrl = TextEditingController(text: item?['full_name'] ?? '');
    final emailCtrl = TextEditingController(text: item?['email'] ?? '');
    final phoneCtrl = TextEditingController(text: item?['phone'] ?? '');
    final lineIdCtrl = TextEditingController(
      text: item?['line_user_id'] ?? '',
    ); // <-- เพิ่มบรรทัดนี้
    final passwordCtrl = TextEditingController();
    bool isActive = item?['is_active'] ?? true;
    bool obscurePassword = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            isEdit ? 'แก้ไขข้อมูลพนักงานขับรถ' : 'เพิ่มพนักงานขับรถใหม่',
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ชื่อ-นามสกุล พนักงานขับรถ *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    enabled: !isEdit, // ไม่อนุญาตให้แก้ไขอีเมลที่ใช้ล็อกอิน
                    decoration: const InputDecoration(
                      labelText: 'อีเมล (สำหรับใช้ล็อกอินเข้าแอป) *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'เบอร์โทรศัพท์ติดต่อ *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.phone),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: lineIdCtrl,
                    decoration: const InputDecoration(
                      labelText:
                          'LINE User ID (สำหรับรับแจ้งเตือนงานอัตโนมัติ)',
                      hintText: 'เช่น U4af4980629...',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.chat),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordCtrl,
                    obscureText: obscurePassword,
                    decoration: InputDecoration(
                      labelText: isEdit
                          ? 'รหัสผ่านใหม่ (เว้นว่างไว้หากไม่ต้องการเปลี่ยน)'
                          : 'รหัสผ่านสำหรับเข้าใช้งาน *',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setDialogState(() {
                            obscurePassword = !obscurePassword;
                          });
                        },
                      ),
                    ),
                  ),
                  if (isEdit) ...[
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('สถานะบัญชีพร้อมปฏิบัติงาน'),
                      subtitle: Text(
                        isActive
                            ? 'เปิดใช้งาน (คนขับสามารถล็อกอินรับงานได้)'
                            : 'ระงับชั่วคราว (ไม่สามารถล็อกอินได้)',
                      ),
                      value: isActive,
                      activeThumbColor: Colors.green,
                      onChanged: (val) => setDialogState(() => isActive = val),
                    ),
                  ],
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
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    emailCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().isEmpty ||
                    (!isEdit && passwordCtrl.text.trim().isEmpty)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('กรุณากรอกข้อมูลที่จำเป็นให้ครบถ้วน'),
                    ),
                  );
                  return;
                }

                String? token = await StorageHelper.readToken();
                final headers = {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                };

                final Map<String, dynamic> payloadMap = {
                  'full_name': nameCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'line_user_id': lineIdCtrl.text.trim(),
                };

                if (!isEdit) {
                  payloadMap['email'] = emailCtrl.text.trim();
                  payloadMap['password'] = passwordCtrl.text.trim();
                } else {
                  payloadMap['is_active'] = isActive;
                  if (passwordCtrl.text.trim().isNotEmpty) {
                    payloadMap['password'] = passwordCtrl.text.trim();
                  }
                }

                final url = isEdit
                    ? Uri.parse(
                        '${ApiConfig.baseUrl}'
                        '/drivers/${item['id']}',
                      )
                    : Uri.parse(
                        '${ApiConfig.baseUrl}'
                        '/drivers/',
                      );

                final response = isEdit
                    ? await http.put(
                        url,
                        headers: headers,
                        body: jsonEncode(payloadMap),
                      )
                    : await http.post(
                        url,
                        headers: headers,
                        body: jsonEncode(payloadMap),
                      );

                if (response.statusCode == 200) {
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: Colors.green,
                      content: Text(
                        isEdit
                            ? 'อัปเดตข้อมูลพนักงานขับรถสำเร็จ'
                            : 'เพิ่มพนักงานขับรถสำเร็จ',
                      ),
                    ),
                  );
                  _fetchDrivers();
                } else {
                  final errData = jsonDecode(utf8.decode(response.bodyBytes));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: Colors.red,
                      content: Text(
                        errData['detail']?.toString() ??
                            'บันทึกข้อมูลไม่สำเร็จ',
                      ),
                    ),
                  );
                }
              },
              child: Text(isEdit ? 'บันทึกการแก้ไข' : 'เพิ่มพนักงานขับรถ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        title: const Text('จัดการพนักงานขับรถในสังกัด (Drivers)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูล',
            onPressed: _fetchDrivers,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        onPressed: () => _showDriverFormDialog(),
        icon: const Icon(Icons.person_add),
        label: const Text('เพิ่มพนักงานขับรถ'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _drivers.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.badge_outlined,
                    size: 72,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ยังไม่มีพนักงานขับรถในสังกัด',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'กดปุ่ม "+ เพิ่มพนักงานขับรถ" ด้านล่างขวาเพื่อสร้างบัญชีให้พนักงาน',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: ListView.builder(
                itemCount: _drivers.length,
                itemBuilder: (context, index) {
                  final item = _drivers[index];
                  final bool isActive = item['is_active'] ?? true;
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
                        backgroundColor: Colors.blue.shade100,
                        child: Icon(Icons.person, color: Colors.blue.shade800),
                      ),
                      title: Row(
                        children: [
                          Text(
                            item['full_name'] ?? '',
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
                              color: (isActive ? Colors.green : Colors.red)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isActive ? 'พร้อมปฏิบัติงาน' : 'ระงับการใช้งาน',
                              style: TextStyle(
                                color: isActive ? Colors.green : Colors.red,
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
                          'อีเมล: ${item['email']} | เบอร์โทร: ${item['phone']}',
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            tooltip: 'แก้ไขข้อมูล / เปลี่ยนรหัสผ่าน',
                            onPressed: () => _showDriverFormDialog(item: item),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            tooltip: 'ลบออกจากสังกัด',
                            onPressed: () =>
                                _deleteDriver(item['id'], item['full_name']),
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
