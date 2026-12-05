import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/utils/storage_helper.dart';
import 'package:frontend/utils/api_config.dart';

class ProviderGpsMapScreen extends StatefulWidget {
  const ProviderGpsMapScreen({super.key});

  @override
  State<ProviderGpsMapScreen> createState() => _ProviderGpsMapScreenState();
}

class _ProviderGpsMapScreenState extends State<ProviderGpsMapScreen> {
  static final String _baseUrl = ApiConfig.baseUrl;
  final MapController _mapController = MapController();

  List<dynamic> _drivers = [];
  bool _isLoading = true;
  Timer? _refreshTimer;

  // พิกัดเริ่มต้นบริเวณมาบตาพุด ระยอง
  LatLng _centerPosition = const LatLng(12.7167, 101.1500);

  @override
  void initState() {
    super.initState();
    _fetchDriversLocations(isInitial: true);
    // ตั้งเวลาดึงพิกัดใหม่ทุกๆ 5 วินาที
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchDriversLocations(isInitial: false);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchDriversLocations({required bool isInitial}) async {
    try {
      String? token = await StorageHelper.readToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/provider/drivers/locations'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        if (!mounted) return;
        setState(() {
          _drivers = data;
          if (isInitial) {
            _isLoading = false;
            // เลื่อนแผนที่ไปหารถคันแรกที่มีพิกัด GPS
            final activeDriver = _drivers.firstWhere(
              (d) => d['latitude'] != null && d['longitude'] != null,
              orElse: () => null,
            );
            if (activeDriver != null) {
              _centerPosition = LatLng(
                activeDriver['latitude'],
                activeDriver['longitude'],
              );
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error fetching live GPS locations: $e');
    } finally {
      if (mounted && isInitial) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _focusOnDriver(double lat, double lng) {
    _mapController.move(LatLng(lat, lng), 15.0);
  }

  @override
  Widget build(BuildContext context) {
    final isWideScreen = MediaQuery.of(context).size.width >= 800;

    // สร้างหมุด (Markers) สำหรับคนขับที่มีพิกัด GPS
    final List<Marker> markers = _drivers
        .where((d) => d['latitude'] != null && d['longitude'] != null)
        .map((d) {
          final bool isAvailable = d['is_available'] ?? true;
          return Marker(
            point: LatLng(d['latitude'], d['longitude']),
            width: 140,
            height: 75,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    d['full_name'] ?? 'Driver',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 2),
                Icon(
                  Icons.local_shipping,
                  size: 36,
                  color: isAvailable
                      ? Colors.green.shade700
                      : Colors.orange.shade800,
                ),
              ],
            ),
          );
        })
        .toList();

    Widget mapWidget = FlutterMap(
      mapController: _mapController,
      options: MapOptions(initialCenter: _centerPosition, initialZoom: 13.0),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.heavymachinery.app',
        ),
        MarkerLayer(markers: markers),
      ],
    );

    Widget driverListWidget = Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Icon(Icons.gps_fixed, color: Colors.teal),
                const SizedBox(width: 8),
                Text(
                  'พนักงานขับรถในสังกัด (${_drivers.length} คน)',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _drivers.isEmpty
                ? const Center(child: Text('ยังไม่มีพนักงานขับรถในสังกัด'))
                : ListView.separated(
                    itemCount: _drivers.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final d = _drivers[index];
                      final hasGps =
                          d['latitude'] != null && d['longitude'] != null;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: hasGps
                              ? Colors.green.shade100
                              : Colors.grey.shade200,
                          child: Icon(
                            Icons.local_shipping,
                            color: hasGps ? Colors.green.shade800 : Colors.grey,
                          ),
                        ),
                        title: Text(
                          d['full_name'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          hasGps
                              ? 'พิกัด: ${d['latitude'].toStringAsFixed(4)}, ${d['longitude'].toStringAsFixed(4)}'
                              : 'ยังไม่มีสัญญาณ GPS',
                          style: TextStyle(
                            color: hasGps ? Colors.teal.shade700 : Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                        trailing: hasGps
                            ? IconButton(
                                icon: const Icon(
                                  Icons.my_location,
                                  color: Colors.blue,
                                ),
                                tooltip: 'ซูมไปยังตำแหน่งรถ',
                                onPressed: () => _focusOnDriver(
                                  d['latitude'],
                                  d['longitude'],
                                ),
                              )
                            : null,
                      );
                    },
                  ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        title: const Text('ติดตามสถานะรถสด (Live GPS Map)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชพิกัดทันที',
            onPressed: () => _fetchDriversLocations(isInitial: false),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : isWideScreen
          ? Row(
              children: [
                Expanded(flex: 7, child: mapWidget),
                SizedBox(width: 340, child: driverListWidget),
              ],
            )
          : Column(
              children: [
                Expanded(flex: 6, child: mapWidget),
                Expanded(flex: 4, child: driverListWidget),
              ],
            ),
    );
  }
}
