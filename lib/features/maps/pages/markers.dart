import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:frontend_stage/core/configuration.dart';
import 'package:frontend_stage/features/maps/misc/tile_providers.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MarkerPage extends StatefulWidget {
  static const String route = '/markers';

  const MarkerPage({super.key});

  @override
  State<MarkerPage> createState() => _MarkerPageState();
}

class _MarkerPageState extends State<MarkerPage> {
  Alignment selectedAlignment = Alignment.topCenter;
  bool counterRotate = false;
  late final http.Client _httpClient;
  @override
  void initState() {
    super.initState();
    _httpClient = _createHttpClient();
    // Create HTTP client with SSL bypass (same as LoginPage)
    _fetchDevices();
  }

  @override
  void dispose() {
    _httpClient.close();
    mapController.dispose();
    super.dispose();
  }

  List<dynamic> devices = [];

  http.Client _createHttpClient() {
    final ioClient = HttpClient()
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        // WARNING: This accepts ALL certificates - only use in development!
        print('Accepting certificate for $host:$port');
        return true;
      };
    return IOClient(ioClient);
  }

  Future<void> _fetchDevices() async {
    try {
      final baseUrl = Configuration.getBaseUrl();
      final uri = Uri.parse('$baseUrl/cm/device/lists?page=1&size=10');

      print('Attempting to fetch devices from: $uri');

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('Token')?.trim();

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
          devices = decoded['data']['devices'] ?? [];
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
        generate(devices);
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
    }
  }

  void generate(List<dynamic> devices) {
    for (var i = 0; i < devices.length; i++) {
      customMarkers.add(
        buildPin(
          LatLng(devices[i]['latitude'], devices[i]['longitude']),
          devices[i]['deviceName'],
          devices[i]['matricule'],
          Colors.green,
        ),
      );
    }
  }

  // Add MapController
  final MapController mapController = MapController();

  late final customMarkers = <Marker>[];

  Marker buildPin(
    LatLng point,
    String deviceName,
    String matricule,
    Color color,
  ) => Marker(
    point: point,
    width: 80,
    height: 80,
    alignment: selectedAlignment,
    child: GestureDetector(
      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Device: $deviceName\nMatricule: $matricule'),
          duration: const Duration(seconds: 2),
          showCloseIcon: true,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.location_pin, size: 40, color: color),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: color, width: 2),
            ),
            child: Text(
              deviceName,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: const LatLng(
                36.844,
                9.734,
              ), // Centered on D1 device
              initialZoom: 2,
              interactionOptions: const InteractionOptions(
                flags: ~InteractiveFlag.doubleTapZoom,
              ),
            ),
            children: [
              openStreetMapTileLayer,
              MarkerLayer(
                markers: customMarkers,
                rotate: counterRotate,
                alignment: selectedAlignment,
              ),
            ],
          ),
          // Zoom controls positioned on the right side
          Positioned(
            right: 16,
            top: 16,
            child: Column(
              children: [
                FloatingActionButton(
                  heroTag: 'zoom_in',
                  mini: true,
                  onPressed: () {
                    final currentZoom = mapController.camera.zoom;
                    mapController.move(
                      mapController.camera.center,
                      currentZoom + 1,
                    );
                  },
                  child: const Icon(Icons.add),
                ),
                const SizedBox(height: 8),
                FloatingActionButton(
                  heroTag: 'zoom_out',
                  mini: true,
                  onPressed: () {
                    final currentZoom = mapController.camera.zoom;
                    mapController.move(
                      mapController.camera.center,
                      currentZoom - 1,
                    );
                  },
                  child: const Icon(Icons.remove),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
