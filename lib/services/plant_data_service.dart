import 'package:firebase_database/firebase_database.dart';
import '../config.dart';
import '../mock/mock_data.dart';

class PlantDataService {
  static Stream<Map<String, dynamic>?> devicesStream() {
    if (kMockMode) return _tick(() => MockData.devices);
    return FirebaseDatabase.instance.ref('devices').onValue.map(
          (e) => e.snapshot.value != null
              ? Map<String, dynamic>.from(e.snapshot.value as Map)
              : null,
        );
  }

  static Stream<Map<String, dynamic>?> deviceStream(String id) {
    if (kMockMode) return _tick(() => MockData.device(id));
    return FirebaseDatabase.instance.ref('devices/$id').onValue.map(
          (e) => e.snapshot.value != null
              ? Map<String, dynamic>.from(e.snapshot.value as Map)
              : null,
        );
  }

  static Stream<Map<String, dynamic>?> sensorStream(String deviceId, String sensorId) {
    if (kMockMode) return _tick(() => MockData.sensor(deviceId, sensorId));
    return FirebaseDatabase.instance
        .ref('devices/$deviceId/sensors/$sensorId')
        .onValue
        .map(
          (e) => e.snapshot.value != null
              ? Map<String, dynamic>.from(e.snapshot.value as Map)
              : null,
        );
  }

  // Emits immediately, then every 5 seconds (picks up any mock state changes).
  static Stream<T> _tick<T>(T Function() fn) async* {
    yield fn();
    yield* Stream.periodic(const Duration(seconds: 5), (_) => fn());
  }
}
