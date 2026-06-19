class MockData {
  static final Map<String, dynamic> _store = {
    'PS_1234': {
      'status': 'online',
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
      'ipAddress': '192.168.1.101',
      'rssi': -58,
      'wakeRequest': false,
      'sensors': {
        's0': {
          'moisture': 45,
          'moistureRaw': 1800,
          'temperature': 22,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'watering': false,
          'lastWatered': DateTime.now()
              .subtract(const Duration(hours: 3))
              .millisecondsSinceEpoch,
          'plantInfo': {
            'identified': true,
            'identificationMethod': 'gemini_api',
            'commonName': 'Monstera',
            'species': 'Monstera deliciosa',
            'watering':
                'Water every 1–2 weeks. Allow the top inch of soil to dry out between waterings.',
            'light': 'Bright indirect light. Tolerates lower light but grows slower.',
            'soil': 'Well-draining potting mix with added perlite.',
            'minMoistureThreshold': 30,
            'maxMoistureThreshold': 60,
            'autoWateringEnabled': false,
          },
        },
        's1': {
          'moisture': 12,
          'moistureRaw': 3100,
          'temperature': 22,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'watering': false,
          'lastWatered': DateTime.now()
              .subtract(const Duration(days: 14))
              .millisecondsSinceEpoch,
          'plantInfo': {
            'identified': true,
            'identificationMethod': 'manual',
            'commonName': 'Cactus',
            'species': 'Opuntia microdasys',
            'watering': 'Water very sparingly. Allow soil to dry completely between waterings.',
            'light': 'Full sun. At least 6 hours of direct sunlight.',
            'soil': 'Sandy, fast-draining cactus mix.',
            'minMoistureThreshold': 10,
            'maxMoistureThreshold': 30,
            'autoWateringEnabled': false,
          },
        },
      },
    },
    'PS_5678': {
      'status': 'online',
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
      'ipAddress': '192.168.1.102',
      'rssi': -72,
      'wakeRequest': false,
      'sensors': {
        's0': {
          'moisture': 78,
          'moistureRaw': 1200,
          'temperature': 20,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'watering': false,
          'lastWatered': DateTime.now()
              .subtract(const Duration(minutes: 30))
              .millisecondsSinceEpoch,
          'plantInfo': {
            'identified': true,
            'identificationMethod': 'gemini_api',
            'commonName': 'Basil',
            'species': 'Ocimum basilicum',
            'watering': 'Keep soil evenly moist. Water when the top feels dry.',
            'light': 'Full sun, at least 6 hours of direct light per day.',
            'soil': 'Rich, well-draining potting mix.',
            'minMoistureThreshold': 50,
            'maxMoistureThreshold': 80,
            'autoWateringEnabled': true,
          },
        },
      },
    },
  };

  static Map<String, dynamic> get devices => _deepCopy(_store);

  static Map<String, dynamic>? device(String id) {
    final d = _store[id];
    return d != null ? _deepCopy(d as Map<String, dynamic>) : null;
  }

  static Map<String, dynamic>? sensor(String deviceId, String sensorId) {
    final sensors = (_store[deviceId] as Map<String, dynamic>?)?['sensors'];
    if (sensors == null) return null;
    final s = (sensors as Map<String, dynamic>)[sensorId];
    return s != null ? _deepCopy(s as Map<String, dynamic>) : null;
  }

  static void update(String id, String key, dynamic value) {
    (_store[id] as Map<String, dynamic>?)?[key] = value;
  }

  static void updateSensor(String deviceId, String sensorId, String key, dynamic value) {
    final sensors = (_store[deviceId] as Map<String, dynamic>?)?['sensors'];
    if (sensors == null) return;
    ((sensors as Map<String, dynamic>)[sensorId] as Map<String, dynamic>?)?[key] = value;
  }

  static void updateNested(String id, List<String> keys, dynamic value) {
    dynamic node = _store[id];
    for (int i = 0; i < keys.length - 1; i++) {
      node = (node as Map<String, dynamic>?)?[keys[i]];
    }
    (node as Map<String, dynamic>?)?[keys.last] = value;
  }

  static void remove(String id) => _store.remove(id);

  static Map<String, dynamic> _deepCopy(Map<String, dynamic> src) {
    return src.map((k, v) {
      if (v is Map<String, dynamic>) return MapEntry(k, _deepCopy(v));
      return MapEntry(k, v);
    });
  }
}
