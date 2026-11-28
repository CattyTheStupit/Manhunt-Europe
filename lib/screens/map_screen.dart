import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/location_service.dart';
import '../services/multiplayer_service.dart';

class MapScreen extends StatefulWidget {
  final bool isHunter;
  final String roomCode;
  final String playerName;

  const MapScreen({
    super.key,
    required this.isHunter,
    required this.roomCode,
    required this.playerName,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final LocationService _locationService = LocationService();
  final MultiplayerService _multiplayerService = MultiplayerService();
  final MapController _mapController = MapController();

  LatLng _currentPosition = const LatLng(53.5511, 9.9937);
  bool _hasGps = false;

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
          // Nur Gejagte senden automatisch Pings an die Jäger
          if (!widget.isHunter) {
            _triggerPing(isAutomatic: true);
          }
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

  Future<void> _triggerPing({bool isAutomatic = false}) async {
    try {
      await _multiplayerService.sendPingToCloud(
        roomCode: widget.roomCode,
        playerName: widget.playerName,
        position: _currentPosition,
      );

      if (!mounted) return;
      setState(() {
        if (!isAutomatic) {
          _secondsRemaining = _pingIntervalSeconds;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAutomatic
                ? 'AUTO-PING an Jäger gesendet!'
                : 'SOFORT-PING an Jäger gesendet!',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cloud-Fehler beim Senden: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.isHunter ? 'JÄGER' : 'GEJAGTER'} • ${widget.roomCode}'),
        backgroundColor: widget.isHunter ? Colors.redAccent : Colors.blueAccent,
      ),
      body: Stack(
        children: [
          // StreamBuilder hört live auf neue Pings aus der Supabase-Datenbank
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _multiplayerService.watchRoomPings(widget.roomCode),
            builder: (context, snapshot) {
              final cloudPings = snapshot.data ?? [];

              return FlutterMap(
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
                      // Eigener Live-Standort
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
                      // Alle Pings aus der Cloud für diese Lobby
                      ...cloudPings.map((ping) {
                        final lat = (ping['lat'] as num).toDouble();
                        final lng = (ping['lng'] as num).toDouble();
                        final name = ping['player_name'] ?? 'Runner';

                        return Marker(
                          point: LatLng(lat, lng),
                          width: 90,
                          height: 70,
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black87,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  name,
                                  style: const TextStyle(fontSize: 11, color: Colors.white),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(
                                Icons.location_on,
                                color: Colors.orangeAccent,
                                size: 40,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              );
            },
          ),
          // Countdown-Banner oben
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
      // Nur Gejagte haben den Ping-Button
      floatingActionButton: widget.isHunter
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _triggerPing(isAutomatic: false),
              backgroundColor: Colors.redAccent,
              icon: const Icon(Icons.radar),
              label: const Text('SOFORT-PING'),
            ),
    );
  }
}
