import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/location_service.dart';

class MapScreen extends StatefulWidget {
  final bool isHunter; // true = Jäger, false = Gejagter

  const MapScreen({super.key, required this.isHunter});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final LocationService _locationService = LocationService();
  final MapController _mapController = MapController();

  // Startposition (z. B. Mitte Europa / Deutschland, bis GPS geladen ist)
  LatLng _currentPosition = const LatLng(51.1657, 10.4515);
  LatLng? _lastPingPosition;
  bool _hasGps = false;

  @override
  void initState() {
    super.initState();
    _initGps();
  }

  Future<void> _initGps() async {
    try {
      final pos = await _locationService.getCurrentLocation();
      if (pos != null && mounted) {
        setState(() {
          _currentPosition = LatLng(pos.latitude, pos.longitude);
          _hasGps = true;
        });
        _mapController.move(_currentPosition, 15.0);
      }

      // Live-Standort dauerhaft verfolgen
      _locationService.getLiveLocationStream().listen((pos) {
        if (mounted) {
          setState(() {
            _currentPosition = LatLng(pos.latitude, pos.longitude);
          });
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('GPS-Fehler: $e')),
        );
      }
    }
  }

  void _sendPing() {
    setState(() {
      _lastPingPosition = _currentPosition;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PING GESENDET! Standort wurde aktualisiert.'),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isHunter ? 'JÄGER-RADAR' : 'FLUCHT-KARTE'),
        backgroundColor: widget.isHunter ? Colors.redAccent : Colors.blueAccent,
      ),
      body: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: _currentPosition,
          initialZoom: 15.0,
        ),
        children: [
          // Kostenlose OpenStreetMap-Kartenkacheln
          TileLayer(
            urlTemplate: 'https://openstreetmap.org{z}/{x}/{y}.png',
            userAgentPackageName: 'com.manhunt.europe',
          ),
          // Marker für eigenen Standort & letzten Ping
          MarkerLayer(
            markers: [
              if (_hasGps)
                Marker(
                  point: _currentPosition,
                  width: 50,
                  height: 50,
                  child: Icon(
                    widget.isHunter ? Icons.gps_fixed : Icons.directions_run,
                    color: widget.isHunter ? Colors.red : Colors.blue,
                    size: 40,
                  ),
                ),
              if (_lastPingPosition != null)
                Marker(
                  point: _lastPingPosition!,
                  width: 60,
                  height: 60,
                  child: const Icon(
                    Icons.location_on,
                    color: Colors.orangeAccent,
                    size: 45,
                  ),
                ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _sendPing,
        backgroundColor: Colors.redAccent,
        icon: const Icon(Icons.radar),
        label: const Text('PING AUSLÖSEN'),
      ),
    );
  }
}
