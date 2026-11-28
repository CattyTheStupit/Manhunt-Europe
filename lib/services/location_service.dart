import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Prüft GPS-Berechtigungen und holt den aktuellen Standort (z. B. für einen Ping)
  Future<Position?> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 1. Prüfen, ob GPS am Handy überhaupt eingeschaltet ist
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Standortdienste (GPS) sind deaktiviert.');
    }

    // 2. Berechtigungs-Status prüfen und ggf. anfragen
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Standort-Berechtigung wurde verweigert.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error(
        'Standort-Berechtigung dauerhaft verweigert. Bitte in den Einstellungen aktivieren.',
      );
    }

    // 3. Aktuelle Position mit höchster Genauigkeit abrufen
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  /// Liefert einen dauerhaften Stream von GPS-Updates (z. B. für Jäger-Live-Tracking)
  Stream<Position> getLiveLocationStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5, // Aktualisiert alle 5 Meter Bewegung
      ),
    );
  }
}
