import 'package:geolocator/geolocator.dart';

/// Requests (if needed) and returns the device's current position, or throws
/// a plain [Exception] with a message safe to show directly to the user —
/// used by staff/teacher clock-in to verify they're on school grounds.
Future<Position> getCurrentPosition() async {
  final serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    throw Exception('Turn on Location Services to clock in.');
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw Exception('Location permission was denied. Allow location access to clock in.');
  }
  if (permission == LocationPermission.deniedForever) {
    throw Exception('Location permission is permanently denied — enable it for Vecion in your device settings.');
  }

  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
    );
  } catch (_) {
    throw Exception("Could not get your location. Check your device's location settings and try again.");
  }
}
