import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/utils/api_config.dart';

class ProviderProfileScreen extends StatefulWidget {
  const ProviderProfileScreen({super.key});

  @override
  State<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  final _companyNameController = TextEditingController();
  final _taxIdController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _hasExistingProfile = false;

  @override
  void initState() {
    super.initState();
    _fetchExistingProfile();
  }

  // 1. ดึงข้อมูลบริษัทเดิมมาแสดง (ถ้าเคยบันทึกไว้แล้ว)
  Future<void> _fetchExistingProfile() async {
    setState(() => _isLoading = true);
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/provider/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        setState(() {
          _hasExistingProfile = true;
          _companyNameController.text = data['company_name'] ?? '';
          _taxIdController.text = data['tax_id'] ?? '';
          _phoneController.text = data['phone'] ?? '';
          _addressController.text = data['address'] ?? '';
        });
      }
    } catch (e) {
      debugPrint('Error fetching provider profile: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 2. บันทึกข้อมูลใหม่ (POST) หรืออัปเดตข้อมูลเดิม (PUT)
  Future<void> _saveProviderProfile() async {
    String companyName = _companyNameController.text.trim();
    String taxId = _taxIdController.text.trim();
    String phone = _phoneController.text.trim();
    String address = _addressController.text.trim();

    if (companyName.isEmpty || taxId.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'กรุณากรอกชื่อบริษัท เลขผู้เสียภาษี และเบอร์โทรศัพท์ให้ครบถ้วน',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      String? token = await StorageHelper.readToken();
      final url = Uri.parse('${ApiConfig.baseUrl}/provider/profile');
      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };
      final body = jsonEncode({
        'company_name': companyName,
        'tax_id': taxId,
        'phone': phone,
        'address': address,
      });

      // ถ้าเคยมีข้อมูลแล้วให้ใช้ PUT เพื่อแก้ไข ถ้ายังไม่เคยมีให้ใช้ POST เพื่อสร้างใหม่
      final response = _hasExistingProfile
          ? await http.put(url, headers: headers, body: body)
          : await http.post(url, headers: headers, body: body);

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('บันทึกข้อมูลผู้ให้บริการ (Provider) สำเร็จ!'),
          ),
        );
        // ปิดหน้านี้เพื่อกลับไปหน้า Dashboard และอัปเดตชื่อบริษัททันที
        Navigator.pop(context, true);
      } else {
        final errorData = jsonDecode(utf8.decode(response.bodyBytes));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text(errorData['detail'] ?? 'บันทึกข้อมูลไม่สำเร็จ'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาดในการเชื่อมต่อ: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _taxIdController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.orange.shade800,
        foregroundColor: Colors.white,
        title: const Text('ตั้งค่าข้อมูลบริษัทผู้ให้บริการ (Provider Profile)'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: Container(
                width: 600,
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'ข้อมูลธุรกิจ / กองยานพาหนะ',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'ระบุรายละเอียดบริษัทของคุณเพื่อให้ลูกค้าสามารถติดต่อและจองเครื่องจักรได้',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _companyNameController,
                        decoration: const InputDecoration(
                          labelText: 'ชื่อบริษัท / ห้างหุ้นส่วน *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.business),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _taxIdController,
                        decoration: const InputDecoration(
                          labelText: 'เลขประจำตัวผู้เสียภาษี (13 หลัก) *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.badge),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'เบอร์โทรศัพท์ติดต่อบริษัท *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.phone),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _addressController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'ที่อยู่สำนักงาน / ลานจอดเครื่องจักร',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.location_on),
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange.shade800,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _isSaving ? null : _saveProviderProfile,
                          child: _isSaving
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : Text(
                                  _hasExistingProfile
                                      ? 'อัปเดตข้อมูล Provider'
                                      : 'บันทึกข้อมูล Provider',
                                  style: const TextStyle(
                                    color: Colors.white,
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
            ),
    );
  }
}
