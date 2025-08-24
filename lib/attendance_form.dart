import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

/// ==================== API SERVICE ====================
class ApiService {
  static const String _baseUrl = 'http://146.190.196.168:9090/api';
  static const String _dailyRoutineEndpoint = '$_baseUrl/college-daily-routine';
  static const String _attendanceEndpoint =
      '$_baseUrl/CollegeAttendenceManager/submit';
  static const String _deviceEndpoint = '$_baseUrl/sms-device/devices';

  /// Fetch all available classrooms from daily routine
  static Future<List<String>> fetchClassrooms() async {
    try {
      final response = await http.get(Uri.parse(_dailyRoutineEndpoint));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> routines = data['routines'] ?? [];
        return routines
            .map((r) => r['drclassroomid']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList();
      }
    } catch (e) {
      debugPrint("❌ Error fetching classrooms: $e");
    }
    return [];
  }

  /// Fetch devices
  static Future<List<String>> fetchDevices() async {
    try {
      final response = await http.get(Uri.parse(_deviceEndpoint));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Debug log to check raw API response
        debugPrint("📡 Device API raw: $data");

        // If API returns a Map (e.g. { "devices": [...] })
        if (data is Map<String, dynamic>) {
          final List<dynamic> devices = data['devices'] ?? [];
          return devices
              .map((d) => d['device_id']?.toString() ?? '') // 🔹 updated
              .where((id) => id.isNotEmpty)
              .toList();
        }

        // If API directly returns a List
        if (data is List) {
          return data
              .map((d) => d['device_id']?.toString() ?? '') // 🔹 updated
              .where((id) => id.isNotEmpty)
              .toList();
        }
      }
    } catch (e) {
      debugPrint("❌ Error fetching devices: $e");
    }
    return [];
  }

  /// Submit attendance
  static Future<bool> submitAttendance(Map<String, dynamic> attendance) async {
    try {
      final res = await http.post(
        Uri.parse(_attendanceEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode([attendance]),
      );
      debugPrint("📡 Submit response: ${res.statusCode} ${res.body}");
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint("❌ Submit error: $e");
      return false;
    }
  }
}

/// ==================== FORM ====================
class AttendanceForm extends StatefulWidget {
  const AttendanceForm({super.key});

  @override
  State<AttendanceForm> createState() => _AttendanceFormState();
}

class _AttendanceFormState extends State<AttendanceForm> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedClassroom;
  TimeOfDay? _selectedTime;

  List<String> _classrooms = [];

  double? _lat;
  double? _long;

  bool _loading = false;

  String? _deviceId; // 🔹 Auto-fetched Device ID

  @override
  void initState() {
    super.initState();
    _fetchInitialData();
    _getLocation(); // 🔹 Auto fetch location
    _setDeviceTime(); // 🔹 Auto fetch device time
    _fetchDeviceId(); // 🔹 Auto fetch Device ID
  }

  Future<void> _fetchInitialData() async {
    setState(() => _loading = true);
    final classrooms = await ApiService.fetchClassrooms();
    setState(() {
      _classrooms = classrooms;
      if (classrooms.isNotEmpty) {
        _selectedClassroom = classrooms.first;
      }
      _loading = false;
    });
  }

  /// Auto set device time
  void _setDeviceTime() {
    final now = TimeOfDay.now();
    setState(() {
      _selectedTime = now;
    });
  }

  /// Auto fetch Device ID
  Future<void> _fetchDeviceId() async {
    final devices = await ApiService.fetchDevices();
    if (devices.isNotEmpty) {
      setState(() {
        _deviceId = devices.first; // pick first available device ID
      });
    }
  }

  /// Auto Get location
  Future<void> _getLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location services are disabled")),
        );
        return;
      }

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location permission denied")),
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      setState(() {
        _lat = pos.latitude;
        _long = pos.longitude;
      });
    } catch (e) {
      debugPrint("❌ Location fetch error: $e");
    }
  }

  /// Submit attendance record
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_lat == null || _long == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("📍 Location not available yet")),
      );
      return;
    }
    if (_selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Select class time")),
      );
      return;
    }
    if (_deviceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⚠️ Device ID not available")),
      );
      return;
    }

    final record = {
      "present": true,
      "attclassid": _selectedClassroom,
      "attlat": _lat!.toStringAsFixed(6),
      "attlong": _long!.toStringAsFixed(6),
      "attts": DateTime.now().toIso8601String(),
      "attvalid": true,
      "attvaliddesc": "Valid GPS location",
      "device_id": _deviceId, // 🔹 updated key
      "time":
      "${_selectedTime!.hour}:${_selectedTime!.minute.toString().padLeft(2, '0')}",
    };

    setState(() => _loading = true);
    final success = await ApiService.submitAttendance(record);
    setState(() => _loading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? "✅ Attendance Submitted (Device: $_deviceId)"
            : "❌ Submission Failed"),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Mark Attendance")),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              /// Classroom Dropdown
              DropdownButtonFormField<String>(
                value: _selectedClassroom,
                items: _classrooms
                    .map((c) => DropdownMenuItem<String>(
                  value: c,
                  child: Text(c),
                ))
                    .toList(),
                onChanged: (val) =>
                    setState(() => _selectedClassroom = val),
                decoration: const InputDecoration(
                  labelText: "Select Classroom",
                  border: OutlineInputBorder(),
                ),
                validator: (val) =>
                val == null ? "Please select a classroom" : null,
              ),

              const SizedBox(height: 16),

              /// 🔹 Auto Device ID Display
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.devices, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _deviceId == null
                              ? "Fetching Device ID..."
                              : "Device ID: $_deviceId",
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              /// Auto Device Time Display
              Row(
                children: [
                  Expanded(
                    child: Text(_selectedTime == null
                        ? "No time detected"
                        : "Device Time: ${_selectedTime!.format(context)}"),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              /// Auto Location Display
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.location_on,
                              color: Colors.red, size: 28),
                          SizedBox(width: 8),
                          Text(
                            "Current Location",
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (_lat != null && _long != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Latitude : ${_lat!.toStringAsFixed(6)}",
                                style: const TextStyle(fontSize: 14)),
                            Text("Longitude: ${_long!.toStringAsFixed(6)}",
                                style: const TextStyle(fontSize: 14)),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                "✅ GPS location fetched",
                                style: TextStyle(color: Colors.green),
                              ),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: const [
                            CircularProgressIndicator(strokeWidth: 2),
                            SizedBox(width: 12),
                            Text("Fetching GPS location..."),
                          ],
                        ),

                      const SizedBox(height: 12),

                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          onPressed: _getLocation,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text("Refresh Location"),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              /// Submit Button
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.all(16)),
                child: const Text(
                  "Submit Attendance",
                  style: TextStyle(fontSize: 16),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}