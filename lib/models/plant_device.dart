import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PlantInfo {
  final bool identified;
  final String identificationMethod; // 'gemini_api' or 'manual'
  final String species;
  final String commonName;
  final String watering;
  final String light;
  final String soil;
  final int minMoistureThreshold;
  final int maxMoistureThreshold;
  final bool autoWateringEnabled; // Control automatic watering relay
  final String? photoUrl;
  final DateTime? identifiedAt;
  final int? thresholdsVersion; // Timestamp for ESP32 to detect threshold changes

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

class PlantDevice {
  final String deviceId;
  final String deviceName;
  final int moisture;
  final int moistureRaw;
  final int temperature;
  final String ipAddress;
  final int rssi;
  final DateTime timestamp;
  final PlantInfo? plantInfo;

  PlantDevice({
    required this.deviceId,
    required this.deviceName,
    required this.moisture,
    required this.moistureRaw,
    required this.temperature,
    required this.ipAddress,
    required this.rssi,
    required this.timestamp,
    this.plantInfo,
  });

  factory PlantDevice.fromMap(String deviceId, Map<dynamic, dynamic> map) {
    return PlantDevice(
      deviceId: deviceId,
      deviceName: map['deviceName'] as String? ?? 'Unknown Plant',
      moisture: map['moisture'] as int? ?? 0,
      moistureRaw: map['moistureRaw'] as int? ?? 0,
      temperature: map['temperature'] as int? ?? 0,
      ipAddress: map['ipAddress'] as String? ?? '0.0.0.0',
      rssi: map['rssi'] as int? ?? -100,
      timestamp: map['timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int)
          : DateTime.now(),
      plantInfo: map['plantInfo'] != null
          ? PlantInfo.fromMap(map['plantInfo'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'deviceName': deviceName,
      'moisture': moisture,
      'moistureRaw': moistureRaw,
      'temperature': temperature,
      'ipAddress': ipAddress,
      'rssi': rssi,
      'timestamp': timestamp.millisecondsSinceEpoch,
      if (plantInfo != null) 'plantInfo': plantInfo!.toMap(),
    };
  }

  String get moistureStatus {
    if (plantInfo != null) {
      if (moisture < plantInfo!.minMoistureThreshold) {
        return 'Needs Water';
      } else if (moisture > plantInfo!.maxMoistureThreshold) {
        return 'Well Watered';
      } else {
        return 'Good';
      }
    } else {
      // Default thresholds
      if (moisture < 30) return 'Needs Water';
      if (moisture > 70) return 'Well Watered';
      return 'Good';
    }
  }

  Color get moistureColor {
    if (plantInfo != null) {
      if (moisture < plantInfo!.minMoistureThreshold) {
        return Colors.red;
      } else if (moisture > plantInfo!.maxMoistureThreshold) {
        return Colors.blue;
      } else {
        return Colors.green;
      }
    } else {
      if (moisture < 30) return Colors.red;
      if (moisture > 70) return Colors.blue;
      return Colors.green;
    }
  }

  String get signalStrengthText {
    if (rssi >= -50) return 'Excellent';
    if (rssi >= -60) return 'Good';
    if (rssi >= -70) return 'Fair';
    return 'Weak';
  }

  int get signalStrengthBars {
    if (rssi >= -50) return 4;
    if (rssi >= -60) return 3;
    if (rssi >= -70) return 2;
    return 1;
  }

  String get lastUpdatedText {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inSeconds < 60) {
      return '${difference.inSeconds}s ago';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return DateFormat('MMM d, HH:mm').format(timestamp);
    }
  }

  bool get isIdentified => plantInfo?.identified ?? false;
  
  String get displayName => plantInfo?.commonName ?? deviceName;

  PlantDevice copyWith({
    String? deviceName,
    int? moisture,
    int? moistureRaw,
    int? temperature,
    String? ipAddress,
    int? rssi,
    DateTime? timestamp,
    PlantInfo? plantInfo,
  }) {
    return PlantDevice(
      deviceId: deviceId,
      deviceName: deviceName ?? this.deviceName,
      moisture: moisture ?? this.moisture,
      moistureRaw: moistureRaw ?? this.moistureRaw,
      temperature: temperature ?? this.temperature,
      ipAddress: ipAddress ?? this.ipAddress,
      rssi: rssi ?? this.rssi,
      timestamp: timestamp ?? this.timestamp,
      plantInfo: plantInfo ?? this.plantInfo,
    );
  }
}