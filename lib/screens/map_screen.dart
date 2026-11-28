import 'dart:async';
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

  // Startposition (Hamburg / Mitte Europa, bis GPS geladen ist)
  LatLng _currentPosition = const LatLng(53.5511, 9.9937);
  LatLng? _lastPingPosition;
  bool _hasGps = false;

  // Timer-Einstellungen: 15 Minuten = 900 Sekunden
  static const int _pingIntervalSeconds = 15 * 60;
  int _secondsRemaining = _pingIntervalSeconds;
  Timer? _pingTimer;

  @override
  void initState() {
    super.initState();
    _initGps();
    _startAutoPingTimer();
  }

  @override
  void dispose() {
    _pingTimer?.cancel();
    super.dispose();
  }

  void _startAutoPingTimer() {
    _pingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_secondsRemaining > 1) {
          _secondsRemaining--;
        } else {
          // Zeit abgelaufen -> Automatischen Ping auslösen & Timer zurücksetzen
          _triggerPing(isAutomatic: true);
          _secondsRemaining = _pingIntervalSeconds;
        }
      });
    });
  }

  String _formatCountdown(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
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

  void _triggerPing({bool isAutomatic = false}) {
    setState(() {
      _lastPingPosition = _currentPosition;
      if (!isAutomatic) {
        _secondsRemaining = _pingIntervalSeconds; // Bei manuellem Ping Timer neu starten
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAutomatic
              ? 'AUTO-PING! 15 Minuten um – Standort gesendet.'
              : 'MANUELLER PING! Standort gesendet.',
        ),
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
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPosition,
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://openstreetmap.org{z}/{x}/{y}.png',
                userAgentPackageName: 'com.manhunt.europe',
              ),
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
          // Countdown-Banner oben auf der Karte
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.redAccent, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.timer, color: Colors.redAccent),
                      SizedBox(width: 8),
                      Text(
                        'Nächster Auto-Ping:',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  Text(
                    _formatCountdown(_secondsRemaining),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.redAccent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _triggerPing(isAutomatic: false),
        backgroundColor: Colors.redAccent,
        icon: const Icon(Icons.radar),
        label: const Text('SOFORT-PING'),
      ),
    );
  }
}
