import 'package:flutter/material.dart';

class PlantInfo {
  final bool identified;
  final String identificationMethod;
  final String species;
  final String commonName;
  final String watering;
  final String light;
  final String soil;
  final int minMoistureThreshold;
  final int maxMoistureThreshold;
  final bool autoWateringEnabled;
  final String? photoUrl;
  final DateTime? identifiedAt;
  final int? thresholdsVersion;

  PlantInfo({
    required this.identified,
    required this.identificationMethod,
    required this.species,
    required this.commonName,
    required this.watering,
    required this.light,
    required this.soil,
    required this.minMoistureThreshold,
    required this.maxMoistureThreshold,
    this.autoWateringEnabled = false,
    this.photoUrl,
    this.identifiedAt,
    this.thresholdsVersion,
  });

  factory PlantInfo.fromMap(Map<dynamic, dynamic> map) {
    return PlantInfo(
      identified: map['identified'] as bool? ?? false,
      identificationMethod: map['identificationMethod'] as String? ?? 'manual',
      species: map['species'] as String? ?? '',
      commonName: map['commonName'] as String? ?? 'Unknown Plant',
      watering: map['watering'] as String? ?? 'Water regularly',
      light: map['light'] as String? ?? 'Bright, indirect light',
      soil: map['soil'] as String? ?? 'Well-draining soil',
      minMoistureThreshold: map['minMoistureThreshold'] as int? ?? 30,
      maxMoistureThreshold: map['maxMoistureThreshold'] as int? ?? 70,
      autoWateringEnabled: map['autoWateringEnabled'] as bool? ?? false,
      photoUrl: map['photoUrl'] as String?,
      identifiedAt: map['identifiedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['identifiedAt'] as int)
          : null,
      thresholdsVersion: map['thresholdsVersion'] as int?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'identified': identified,
      'identificationMethod': identificationMethod,
      'species': species,
      'commonName': commonName,
      'watering': watering,
      'light': light,
      'soil': soil,
      'minMoistureThreshold': minMoistureThreshold,
      'maxMoistureThreshold': maxMoistureThreshold,
      'autoWateringEnabled': autoWateringEnabled,
      if (photoUrl != null) 'photoUrl': photoUrl,
      if (identifiedAt != null)
        'identifiedAt': identifiedAt!.millisecondsSinceEpoch,
      if (thresholdsVersion != null) 'thresholdsVersion': thresholdsVersion,
    };
  }

  PlantInfo copyWith({
    bool? identified,
    String? identificationMethod,
    String? species,
    String? commonName,
    String? watering,
    String? light,
    String? soil,
    int? minMoistureThreshold,
    int? maxMoistureThreshold,
    bool? autoWateringEnabled,
    String? photoUrl,
    DateTime? identifiedAt,
    int? thresholdsVersion,
  }) {
    return PlantInfo(
      identified: identified ?? this.identified,
      identificationMethod: identificationMethod ?? this.identificationMethod,
      species: species ?? this.species,
      commonName: commonName ?? this.commonName,
      watering: watering ?? this.watering,
      light: light ?? this.light,
      soil: soil ?? this.soil,
      minMoistureThreshold: minMoistureThreshold ?? this.minMoistureThreshold,
      maxMoistureThreshold: maxMoistureThreshold ?? this.maxMoistureThreshold,
      autoWateringEnabled: autoWateringEnabled ?? this.autoWateringEnabled,
      photoUrl: photoUrl ?? this.photoUrl,
      identifiedAt: identifiedAt ?? this.identifiedAt,
      thresholdsVersion: thresholdsVersion ?? this.thresholdsVersion,
    );
  }
}

// One physical sensor slot on an ESP32
class SensorSlot {
  final String sensorId; // 's0', 's1', etc.
  final int moisture;
  final int moistureRaw;
  final int temperature;
  final int timestamp;
  final int? lastWatered;
  final bool watering;
  final PlantInfo? plantInfo;

  SensorSlot({
    required this.sensorId,
    required this.moisture,
    required this.moistureRaw,
    required this.temperature,
    required this.timestamp,
    this.lastWatered,
    this.watering = false,
    this.plantInfo,
  });

  // Placeholder for a port that has never reported
  factory SensorSlot.empty(String sensorId) => SensorSlot(
        sensorId: sensorId,
        moisture: 0,
        moistureRaw: 0,
        temperature: 0,
        timestamp: 0,
      );

  factory SensorSlot.fromMap(String sensorId, Map<dynamic, dynamic> map) {
    return SensorSlot(
      sensorId: sensorId,
      moisture: map['moisture'] as int? ?? 0,
      moistureRaw: map['moistureRaw'] as int? ?? 0,
      temperature: map['temperature'] as int? ?? 0,
      timestamp: map['timestamp'] as int? ?? 0,
      lastWatered: map['lastWatered'] as int?,
      watering: _parseBool(map['watering']),
      plantInfo: map['plantInfo'] != null
          ? PlantInfo.fromMap(map['plantInfo'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'moisture': moisture,
      'moistureRaw': moistureRaw,
      'temperature': temperature,
      'timestamp': timestamp,
      if (lastWatered != null) 'lastWatered': lastWatered,
      'watering': watering,
      if (plantInfo != null) 'plantInfo': plantInfo!.toMap(),
    };
  }

  // True only when the ESP has posted at least one reading for this port
  bool get hasReading => timestamp > 0;

  // Human-readable physical port label: s0 → "Port 1", s1 → "Port 2"
  String get portLabel {
    final idx = int.tryParse(sensorId.replaceFirst('s', '')) ?? 0;
    return 'Port ${idx + 1}';
  }

  // Shows plant name when assigned, otherwise the port label
  String get displayName => plantInfo?.commonName ?? portLabel;

  int get minThreshold => plantInfo?.minMoistureThreshold ?? 30;
  int get maxThreshold => plantInfo?.maxMoistureThreshold ?? 70;

  MoistureState get moistureState {
    if (moisture <= minThreshold) return MoistureState.critical;
    if (moisture <= minThreshold + 5) return MoistureState.warning;
    if (moisture > maxThreshold) return MoistureState.overwatered;
    return MoistureState.healthy;
  }

  Color get moistureColor {
    switch (moistureState) {
      case MoistureState.critical:
        return const Color(0xFFE53935);
      case MoistureState.warning:
        return const Color(0xFFFB8C00);
      case MoistureState.overwatered:
        return const Color(0xFF1E88E5);
      case MoistureState.healthy:
        return const Color(0xFF43A047);
    }
  }

  String get moistureLabel {
    switch (moistureState) {
      case MoistureState.critical:
        return 'Needs water';
      case MoistureState.warning:
        return 'Getting dry';
      case MoistureState.overwatered:
        return 'Overwatered';
      case MoistureState.healthy:
        return 'Healthy';
    }
  }

  SensorSlot copyWith({
    int? moisture,
    int? moistureRaw,
    int? temperature,
    int? timestamp,
    int? lastWatered,
    bool? watering,
    PlantInfo? plantInfo,
  }) {
    return SensorSlot(
      sensorId: sensorId,
      moisture: moisture ?? this.moisture,
      moistureRaw: moistureRaw ?? this.moistureRaw,
      temperature: temperature ?? this.temperature,
      timestamp: timestamp ?? this.timestamp,
      lastWatered: lastWatered ?? this.lastWatered,
      watering: watering ?? this.watering,
      plantInfo: plantInfo ?? this.plantInfo,
    );
  }
}

enum MoistureState { critical, warning, healthy, overwatered }

// One ESP32 device with 1–5 sensor slots
class PlantDevice {
  final String deviceId;
  final String? name;
  final String status;
  final int lastSeen;
  final int? rssi;
  final bool wakeRequest;
  final Map<String, SensorSlot> sensors; // keyed by 's0'..'s4'
  final int numSensors; // reported by the ESP via Firebase

  PlantDevice({
    required this.deviceId,
    this.name,
    required this.status,
    required this.lastSeen,
    this.rssi,
    this.wakeRequest = false,
    required this.sensors,
    this.numSensors = 1,
  });

  String get displayName => (name != null && name!.isNotEmpty) ? name! : deviceId;

  factory PlantDevice.fromMap(String deviceId, Map<dynamic, dynamic> map) {
    final sensorsRaw = map['sensors'];
    final Map<String, SensorSlot> slots = {};
    if (sensorsRaw is Map) {
      sensorsRaw.forEach((k, v) {
        if (v is Map) slots[k as String] = SensorSlot.fromMap(k, v);
      });
    }
    return PlantDevice(
      deviceId: deviceId,
      name: map['name'] as String?,
      status: map['status'] as String? ?? 'unknown',
      lastSeen: map['lastSeen'] as int? ?? 0,
      rssi: map['rssi'] as int?,
      wakeRequest: _parseBool(map['wakeRequest']),
      sensors: slots,
      numSensors: map['numSensors'] as int? ?? 1,
    );
  }

  bool get isOffline {
    if (lastSeen == 0) return true;
    // Cloud Function writes 'offline' after 3 min of silence — trust it.
    if (status == 'offline') return true;
    // Safety net in case Cloud Function is delayed.
    return (DateTime.now().millisecondsSinceEpoch - lastSeen) > 25 * 60 * 1000;
  }

  // All ports the ESP has declared, filling in empty slots where no data exists yet.
  // This is the canonical list to display in the UI.
  List<SensorSlot> get allSlots {
    return List.generate(numSensors, (i) {
      final key = 's$i';
      return sensors[key] ?? SensorSlot.empty(key);
    });
  }

  // Sorted list of slots that have actually reported (for backward compat)
  List<SensorSlot> get sensorList {
    final list = sensors.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return list.map((e) => e.value).toList();
  }

  int get totalSensors => numSensors;

  // Only count slots that have reported — empty slots aren't really "critical"
  int get criticalCount => allSlots
      .where((s) => s.hasReading && s.moistureState == MoistureState.critical)
      .length;

  int get warningCount => allSlots
      .where((s) => s.hasReading && s.moistureState == MoistureState.warning)
      .length;

  int get dryCount => criticalCount + warningCount;

  String get lastSeenText {
    if (lastSeen == 0) return 'Never';
    final diff = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(lastSeen));
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  SensorSlot? get worstSensor {
    final active = allSlots.where((s) => s.hasReading).toList();
    if (active.isEmpty) return null;
    return active.reduce((a, b) => a.moisture < b.moisture ? a : b);
  }
}

bool _parseBool(dynamic v) {
  if (v is bool) return v;
  if (v is int) return v == 1;
  return false;
}
