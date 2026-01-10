import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import 'package:flutter/material.dart';
import 'package:frontend_stage/core/configuration.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/io_client.dart';

class DevicePage extends StatefulWidget {
  const DevicePage({super.key});

  @override
  State<DevicePage> createState() => _DevicePageState();
}

class _DevicePageState extends State<DevicePage> {
  List<dynamic> devices = [];
  bool isLoading = true;
  late final http.Client _httpClient;

  @override
  void initState() {
    super.initState();
    _httpClient = _createHttpClient();
    // Create HTTP client with SSL bypass (same as LoginPage)

    _fetchDevices();
  }

  http.Client _createHttpClient() {
    final ioClient = HttpClient()
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        // WARNING: This accepts ALL certificates - only use in development!
        print('Accepting certificate for $host:$port');
        return true;
      };
    return IOClient(ioClient);
  }

  @override
  void dispose() {
    _httpClient.close();
    super.dispose();
  }

  Future<void> _fetchDevices() async {
    setState(() {
      isLoading = true;
    });

    try {
      final baseUrl = Configuration.getBaseUrl();
      final uri = Uri.parse('$baseUrl/cm/device/lists?page=1&size=10');

      print('Attempting to fetch devices from: $uri');

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('Token')?.trim();
      print(token);

      if (token == null || token.isEmpty) {
        throw Exception('No authentication token found');
      }

      print('Full token: $token'); // Print full token to compare with Postman
      print('Token length: ${token.length}');

      // Make sure headers match exactly what works in Postman
      final headers = {
        'Authorization': 'Bearer ${token.trim()}',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

      print('Request headers: $headers');

      final response = await _httpClient
          .get(uri, headers: headers)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw Exception(
                'Connection timeout - check if server is running',
              );
            },
          );

      print('Response status: ${response.statusCode}');
      print('Response headers: ${response.headers}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        print('Device fetch success: ${decoded['success']}');

        setState(() {
          devices = decoded['data']?['devices'] ?? [];
          isLoading = false;
        });

        print('Loaded ${devices.length} devices');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Loaded ${devices.length} devices'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        print('Device fetch failed: ${response.statusCode}');
        print('Response body: ${response.body}');

        String errorMessage = 'Failed to load devices: ${response.statusCode}';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded['message'] != null) {
            errorMessage = decoded['message'];
          }
        } catch (_) {
          // Ignore JSON parsing errors
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } on SocketException catch (e) {
      print('Network error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Network error: Cannot reach server. Check your connection.',
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } on HttpException catch (e) {
      print('HTTP error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('HTTP error: ${e.message}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } on FormatException catch (e) {
      print('Invalid response format: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid server response format'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('Error during device fetch: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Devices'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchDevices),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : devices.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('No devices found'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _fetchDevices,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchDevices,
              child: ListView.builder(
                itemCount: devices.length,
                itemBuilder: (context, index) {
                  final device = devices[index];
                  return DeviceLine(
                    deviceId: device['deviceId'] ?? '',
                    deviceName: device['deviceName'] ?? 'Unknown',
                    matricule: device['matricule'] ?? '',
                    longitude: device['longitude']?.toString() ?? '',
                    latitude: device['latitude']?.toString() ?? '',
                    sondesCount: (device['sondes'] as List?)?.length ?? 0,
                  );
                },
              ),
            ),
    );
  }
}

class DeviceLine extends StatelessWidget {
  final String deviceId;
  final String deviceName;
  final String matricule;
  final String longitude;
  final String latitude;
  final int sondesCount;

  const DeviceLine({
    super.key,
    required this.deviceId,
    required this.deviceName,
    required this.matricule,
    required this.longitude,
    required this.latitude,
    required this.sondesCount,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    deviceName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                Chip(
                  label: Text('$sondesCount sondes'),
                  backgroundColor: Colors.blue.shade100,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Matricule: $matricule'),
            const SizedBox(height: 4),
            Text('Position: $latitude, $longitude'),
            const SizedBox(height: 4),
            Text(
              'ID: $deviceId',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
