import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/utils/api_config.dart';

class DriverIncidentScreen extends StatefulWidget {
  const DriverIncidentScreen({super.key});

  @override
  State<DriverIncidentScreen> createState() => _DriverIncidentScreenState();
}

class _DriverIncidentScreenState extends State<DriverIncidentScreen> {
  static final String _baseUrl = ApiConfig.baseUrl;

  final TextEditingController _machineryCtrl = TextEditingController();
  final TextEditingController _locationCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();

  String _selectedType = 'เครื่องจักรขัดข้อง / เสียหาย';
  String _selectedUrgency = 'normal';
  bool _isSubmitting = false;
  bool _isLoadingList = true;
  List<dynamic> _incidents = [];

  final List<String> _issueTypes = [
    'เครื่องจักรขัดข้อง / เสียหาย',
    'อุบัติเหตุหน้างาน / เส้นทาง',
    'ระบบไฮดรอลิก / เครื่องยนต์มีปัญหา',
    'ยางรั่ว / ระบบช่วงล่าง',
    'อื่นๆ / ขอความช่วยเหลือฉุกเฉิน',
  ];

  @override
  void initState() {
    super.initState();
    _fetchIncidents();
  }

  @override
  void dispose() {
    _machineryCtrl.dispose();
    _locationCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchIncidents() async {
    setState(() => _isLoadingList = true);
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/drivers/me/incidents'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      if (response.statusCode == 200) {
        setState(() {
          _incidents = jsonDecode(utf8.decode(response.bodyBytes));
        });
      }
    } catch (e) {
      debugPrint('Error fetching incidents: $e');
    } finally {
      if (mounted) setState(() => _isLoadingList = false);
    }
  }

  Future<void> _submitIncident() async {
    if (_descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text('กรุณากรอกรายละเอียดอาการหรือเหตุการณ์'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.post(
        Uri.parse('$_baseUrl/drivers/me/incidents'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'machinery_name': _machineryCtrl.text.trim(),
          'issue_type': _selectedType,
          'urgency': _selectedUrgency,
          'location': _locationCtrl.text.trim(),
          'description': _descCtrl.text.trim(),
        }),
      );

      if (response.statusCode == 200) {
        _machineryCtrl.clear();
        _locationCtrl.clear();
        _descCtrl.clear();
        setState(() {
          _selectedUrgency = 'normal';
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('ส่งรายงานแจ้งซ่อม/เหตุฉุกเฉินเรียบร้อยแล้ว'),
          ),
        );
        _fetchIncidents();
      }
    } catch (e) {
      debugPrint('Error submitting incident: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
        title: const Text('แจ้งเหตุฉุกเฉิน / แจ้งซ่อม'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชประวัติ',
            onPressed: _fetchIncidents,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // กล่องฟอร์มกรอกแจ้งซ่อมด้านบน
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Colors.red.shade700,
                              size: 28,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'ส่งรายงานแจ้งซ่อม / เหตุฉุกเฉินใหม่',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedType,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'ประเภทปัญหา *',
                            border: OutlineInputBorder(),
                          ),
                          items: _issueTypes
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(
                                    t,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedType = val!),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedUrgency,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'ระดับความเร่งด่วน *',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'normal',
                              child: Text('ปกติ'),
                            ),
                            DropdownMenuItem(
                              value: 'urgent',
                              child: Text('เร่งด่วน'),
                            ),
                            DropdownMenuItem(
                              value: 'critical',
                              child: Text('ฉุกเฉินมาก (หยุดงานทันที)'),
                            ),
                          ],
                          onChanged: (val) =>
                              setState(() => _selectedUrgency = val!),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _machineryCtrl,
                          decoration: const InputDecoration(
                            labelText: 'ชื่อเครื่องจักร / ทะเบียนรถ (ถ้ามี)',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.agriculture),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _locationCtrl,
                          decoration: const InputDecoration(
                            labelText: 'ตำแหน่งหน้างาน / จุดเกิดเหตุ',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.location_on),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _descCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'รายละเอียดอาการ / เหตุการณ์ *',
                            border: OutlineInputBorder(),
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade700,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: _isSubmitting ? null : _submitIncident,
                            icon: const Icon(Icons.send),
                            label: Text(
                              _isSubmitting
                                  ? 'กำลังส่งข้อมูล...'
                                  : 'ส่งแจ้งเตือนผู้ดูแลทันที',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'ประวัติการแจ้งเหตุของคุณ',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (_isLoadingList)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_incidents.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Center(
                        child: Text(
                          'ยังไม่มีประวัติการแจ้งซ่อมหรือเหตุฉุกเฉิน',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _incidents.length,
                    itemBuilder: (context, index) {
                      final item = _incidents[index];
                      final urgency = item['urgency'] ?? 'normal';
                      final color = _getUrgencyColor(urgency);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.build_circle, color: color),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item['issue_type'] ?? '',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if ((item['machinery_name'] ?? '').isNotEmpty)
                                Text('เครื่องจักร: ${item['machinery_name']}'),
                              if ((item['location'] ?? '').isNotEmpty)
                                Text('สถานที่: ${item['location']}'),
                              Text('รายละเอียด: ${item['description']}'),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Chip(
                                    label: Text(
                                      _getUrgencyLabel(urgency),
                                      style: TextStyle(
                                        color: color,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    backgroundColor: color.withValues(
                                      alpha: 0.1,
                                    ),
                                  ),
                                  Chip(
                                    label: Text(
                                      _getStatusLabel(
                                        item['status'] ?? 'pending',
                                      ),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getUrgencyLabel(String urgency) {
    switch (urgency) {
      case 'critical':
        return 'ฉุกเฉินมาก (หยุดงานทันที)';
      case 'urgent':
        return 'เร่งด่วน';
      default:
        return 'ปกติ';
    }
  }

  Color _getUrgencyColor(String urgency) {
    switch (urgency) {
      case 'critical':
        return Colors.red;
      case 'urgent':
        return Colors.orange.shade800;
      default:
        return Colors.blue;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'resolved':
        return 'แก้ไขเรียบร้อย';
      case 'in_progress':
        return 'กำลังดำเนินการ';
      default:
        return 'รอการตรวจสอบ';
    }
  }
}
