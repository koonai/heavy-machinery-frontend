import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/utils/api_config.dart';

class ProviderIncidentScreen extends StatefulWidget {
  const ProviderIncidentScreen({super.key});

  @override
  State<ProviderIncidentScreen> createState() => _ProviderIncidentScreenState();
}

class _ProviderIncidentScreenState extends State<ProviderIncidentScreen> {
  static final String _baseUrl = ApiConfig.baseUrl;
  List<dynamic> _incidents = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchIncidents();
  }

  Future<void> _fetchIncidents() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.get(
        Uri.parse(
          '$_baseUrl/provider/incidents',
        ), // ปรับ prefix ให้ตรงกับ provider_router ของคุณ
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
      debugPrint('Error fetching provider incidents: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(int id, String newStatus) async {
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.patch(
        Uri.parse(
          '$_baseUrl/provider/incidents/$id',
        ), // ปรับ prefix ให้ตรงกับ provider_router ของคุณ
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'status': newStatus}),
      );
      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('อัปเดตสถานะการซ่อมสำเร็จ'),
          ),
        );
        _fetchIncidents();
      }
    } catch (e) {
      debugPrint('Error updating incident status: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        title: const Text('รายการแจ้งซ่อม / เหตุฉุกเฉินจากคนขับ'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchIncidents,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _incidents.isEmpty
          ? const Center(
              child: Text(
                'ไม่มีรายการแจ้งซ่อมหรือเหตุฉุกเฉินในขณะนี้',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _incidents.length,
              itemBuilder: (context, index) {
                final item = _incidents[index];
                final status = item['status'] ?? 'pending';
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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${item['issue_type']} (ผู้แจ้ง: ${item['driver_name']})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            DropdownButton<String>(
                              value: status,
                              items: const [
                                DropdownMenuItem(
                                  value: 'pending',
                                  child: Text('รอการตรวจสอบ'),
                                ),
                                DropdownMenuItem(
                                  value: 'in_progress',
                                  child: Text('กำลังดำเนินการซ่อม'),
                                ),
                                DropdownMenuItem(
                                  value: 'resolved',
                                  child: Text('แก้ไขเรียบร้อย'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null && val != status) {
                                  _updateStatus(item['id'], val);
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if ((item['machinery_name'] ?? '').isNotEmpty)
                          Text('เครื่องจักร: ${item['machinery_name']}'),
                        if ((item['location'] ?? '').isNotEmpty)
                          Text('สถานที่: ${item['location']}'),
                        Text('รายละเอียด: ${item['description']}'),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
