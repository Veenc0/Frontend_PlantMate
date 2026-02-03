import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Firebase imports
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

// Screens
import 'screens/plant_identification_screen.dart';

// ============================================================================
// MAIN APP WITH FIREBASE
// ============================================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await dotenv.load(fileName: ".env");
  
  // Initialize Firebase (uses GoogleService-Info.plist automatically)
  await Firebase.initializeApp();
  
  runApp(const SmartPlantMonitorApp());
}

class SmartPlantMonitorApp extends StatelessWidget {
  const SmartPlantMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Plant Monitor',
      theme: ThemeData(
        primarySwatch: Colors.green,
        useMaterial3: true,
      ),
      home: const HomeScreen(), // ⭐ Changed to HomeScreen
    );
  }
}

// =============================================================================
// HOME SCREEN - Shows list of devices from Firebase
// =============================================================================

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🌱 My Plants'),
        elevation: 2,
      ),
      body: StreamBuilder(
        stream: FirebaseDatabase.instance.ref('devices').onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          // Debug logging
          print('🔍 Firebase Stream State: ${snapshot.connectionState}');
          print('🔍 Has Data: ${snapshot.hasData}');
          print('🔍 Has Error: ${snapshot.hasError}');
          if (snapshot.hasData) {
            print('🔍 Data: ${snapshot.data!.snapshot.value}');
          }
          if (snapshot.hasError) {
            print('🔍 Error: ${snapshot.error}');
          }
          
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 80, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                  const SizedBox(height: 8),
                  Text(
                    'Check Firebase console',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                  ),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  const Text('Connecting to Firebase...'),
                ],
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.grass, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text(
                    'No plants yet!',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Waiting for ESP32 data...',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Make sure your ESP32 is:\n• Connected to WiFi\n• Sending data every 30 seconds',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          // Parse devices from Firebase
          Map<dynamic, dynamic> devicesMap =
              snapshot.data!.snapshot.value as Map<dynamic, dynamic>;

          List<Widget> deviceCards = [];
          devicesMap.forEach((key, value) {
            deviceCards.add(
              DeviceCard(
                deviceId: key,
                deviceData: Map<String, dynamic>.from(value),
              ),
            );
          });

          return ListView(
            padding: const EdgeInsets.all(16),
            children: deviceCards,
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const DeviceScanScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Sensor'),
      ),
    );
  }
}

// =============================================================================
// DEVICE CARD - Shows device info
// =============================================================================

class DeviceCard extends StatelessWidget {
  final String deviceId;
  final Map<String, dynamic> deviceData;

  const DeviceCard({
    super.key,
    required this.deviceId,
    required this.deviceData,
  });

  @override
  Widget build(BuildContext context) {
    // Check if plant info exists - safely convert from Firebase format
    final plantInfoRaw = deviceData['plantInfo'];
    final plantInfo = plantInfoRaw != null 
        ? Map<String, dynamic>.from(plantInfoRaw as Map) 
        : null;
    final hasPlantInfo = plantInfo != null && plantInfo['identified'] == true;
    
    // Use common name if available, otherwise use device name
    String name = hasPlantInfo 
        ? (plantInfo['commonName'] ?? deviceData['deviceName'] ?? 'Unknown Plant')
        : (deviceData['deviceName'] ?? 'Unknown Plant');
    
    int moisture = deviceData['moisture'] ?? 0;
    int timestamp = deviceData['timestamp'] ?? 0;
    String status = deviceData['status'] ?? 'unknown';
    
    // Check if device is offline
    // Priority 1: Check status field (if ESP32 sends it)
    // Priority 2: Fallback to timestamp check (5 minutes = 300,000 ms)
    bool isOffline;
    if (status == 'offline') {
      isOffline = true;
    } else if (status == 'online') {
      isOffline = false;
    } else {
      // Fallback: check timestamp if status not available
      final currentTime = DateTime.now().millisecondsSinceEpoch;
      final lastUpdateTime = timestamp;
      isOffline = (currentTime - lastUpdateTime) > 300000;
    }

    // Get moisture thresholds from plantInfo, or use defaults if not identified
    final maxThreshold = plantInfo?['maxMoistureThreshold'] as int? ?? 70;
    final minThreshold = plantInfo?['minMoistureThreshold'] as int? ?? 30;

    // Moisture status
    Color moistureColor;
    String moistureStatus;
    IconData moistureIcon;

    if (isOffline) {
      moistureColor = Colors.grey;
      moistureStatus = 'Offline';
      moistureIcon = Icons.cloud_off;
    } else if (moisture > maxThreshold) {
      moistureColor = Colors.blue;
      moistureStatus = 'Wet';
      moistureIcon = Icons.water_drop;
    } else if (moisture > minThreshold) {
      moistureColor = Colors.green;
      moistureStatus = 'Good';
      moistureIcon = Icons.check_circle;
    } else {
      moistureColor = Colors.red;
      moistureStatus = 'Needs Water!';
      moistureIcon = Icons.warning;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      color: isOffline ? Colors.grey[100] : null,
      child: Opacity(
        opacity: isOffline ? 0.6 : 1.0,
        child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DeviceDetailScreen(
                deviceId: deviceId,
                deviceName: name,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Offline banner (if offline)
              if (isOffline)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.cloud_off, size: 14, color: Colors.grey[700]),
                      const SizedBox(width: 6),
                      Text(
                        'Device Offline',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              // Header
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: const Icon(
                      Icons.grass,
                      color: Colors.green,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (hasPlantInfo && plantInfo['species'] != null)
                          Text(
                            plantInfo['species'],
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Icon(moistureIcon, color: moistureColor, size: 32),
                ],
              ),

              const Divider(height: 24),

              // Moisture
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Moisture',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$moisture%',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: moistureColor,
                          ),
                        ),
                        Text(
                          moistureStatus,
                          style: TextStyle(
                            fontSize: 12,
                            color: moistureColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const Divider(height: 24),

              // Add/Edit Plant Info Button
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PlantIdentificationScreen(
                          deviceId: deviceId,
                          currentDeviceName: name,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit, size: 16),
                  label: Text(
                    hasPlantInfo ? 'Edit Plant Info' : 'Add Plant Info',
                    style: const TextStyle(fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.green,
                    side: const BorderSide(color: Colors.green),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ],
          ), // Close Column
        ), // Close Padding
      ), // Close InkWell
      ), // Close Opacity
    ); // Close Card
  }
}

// =============================================================================
// DEVICE DETAIL SCREEN - Shows detailed info and history
// =============================================================================

class DeviceDetailScreen extends StatelessWidget {
  final String deviceId;
  final String deviceName;

  const DeviceDetailScreen({
    super.key,
    required this.deviceId,
    required this.deviceName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(deviceName),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Device',
            onPressed: () => _showDeleteConfirmation(context, deviceId, deviceName),
          ),
        ],
      ),
      body: StreamBuilder(
        stream: FirebaseDatabase.instance.ref('devices/$deviceId').onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(child: CircularProgressIndicator());
          }

          Map<String, dynamic> data =
              Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);

          int moisture = data['moisture'] ?? 0;
          int temperature = data['temperature'] ?? 0;
          
          // Check for plant info
          final plantInfoRaw = data['plantInfo'];
          final plantInfo = plantInfoRaw != null 
              ? Map<String, dynamic>.from(plantInfoRaw as Map) 
              : null;
          final hasPlantInfo = plantInfo != null && plantInfo['identified'] == true;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Current Status Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text(
                          'Current Moisture',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$moisture%',
                          style: const TextStyle(
                            fontSize: 64,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(height: 16),
                        LinearProgressIndicator(
                          value: moisture / 100,
                          minHeight: 10,
                          backgroundColor: Colors.grey[200],
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(Colors.green),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Temperature
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.thermostat, color: Colors.orange),
                    title: const Text('Temperature'),
                    trailing: Text(
                      '$temperature°C',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // Plant Care Information (if available)
                if (hasPlantInfo) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                '🌱 Plant Care',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PlantIdentificationScreen(
                                        deviceId: deviceId,
                                        currentDeviceName: deviceName,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.edit, size: 16),
                                label: const Text('Edit'),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.green,
                                ),
                              ),
                            ],
                          ),
                          const Divider(),
                          if (plantInfo['commonName'] != null)
                            _buildInfoRow('Common Name', plantInfo['commonName'] ?? 'Unknown'),
                          if (plantInfo['species'] != null)
                            _buildInfoRow('Species', plantInfo['species'] ?? 'Unknown'),
                          if (plantInfo['watering'] != null) ...[
                            const SizedBox(height: 8),
                            const Text(
                              '💧 Watering',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              plantInfo['watering'] ?? '',
                              style: TextStyle(color: Colors.grey[700], fontSize: 14),
                            ),
                          ],
                          if (plantInfo['light'] != null) ...[
                            const SizedBox(height: 12),
                            const Text(
                              '☀️ Light Requirements',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              plantInfo['light'] ?? '',
                              style: TextStyle(color: Colors.grey[700], fontSize: 14),
                            ),
                          ],
                          if (plantInfo['soil'] != null) ...[
                            const SizedBox(height: 12),
                            const Text(
                              '🌿 Soil Type',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              plantInfo['soil'] ?? '',
                              style: TextStyle(color: Colors.grey[700], fontSize: 14),
                            ),
                          ],
                          if (plantInfo['minMoistureThreshold'] != null && plantInfo['maxMoistureThreshold'] != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.blue[200]!),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.water_drop, size: 20, color: Colors.blue),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Optimal Moisture Range',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          '${plantInfo['minMoistureThreshold']}% - ${plantInfo['maxMoistureThreshold']}%',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                const SizedBox(height: 24),

                // Action Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // TODO: Add watering log functionality
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('💧 Watered! (Feature coming soon)'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.water_drop),
                    label: const Text('Mark as Watered'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // Delete confirmation dialog
  void _showDeleteConfirmation(BuildContext context, String deviceId, String displayName) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Delete Device'),
          content: Text(
            'Are you sure you want to delete "$displayName"?\n\n'
            'This will permanently remove all data for this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop(); // Close dialog
                await _deleteDevice(context, deviceId);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  // Delete device from Firebase
  Future<void> _deleteDevice(BuildContext context, String deviceId) async {
    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              SizedBox(width: 16),
              Text('Deleting device...'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );

      // Delete from Firebase
      await FirebaseDatabase.instance
          .ref('devices/$deviceId')
          .remove();

      // Navigate back to home screen
      if (context.mounted) {
        Navigator.of(context).pop();
        
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Device deleted successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      // Show error message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting device: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }
}

// =============================================================================
// DEVICE SCAN SCREEN - Your existing BLE scan code
// =============================================================================

class DeviceScanScreen extends StatefulWidget {
  const DeviceScanScreen({super.key});

  @override
  State<DeviceScanScreen> createState() => _DeviceScanScreenState();
}

class _DeviceScanScreenState extends State<DeviceScanScreen> {
  List<ScanResult> _scanResults = [];
  bool _isScanning = false;
  StreamSubscription<List<ScanResult>>? _scanSubscription;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();
    
    debugPrint('Bluetooth permissions: $statuses');
    
    // Check if any permission is permanently denied
    bool anyPermanentlyDenied = statuses.values.any(
      (status) => status.isPermanentlyDenied
    );
    
    if (anyPermanentlyDenied && mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Bluetooth Permission Required'),
          content: const Text(
            'Bluetooth permissions are required to scan for plant sensors.\n\n'
            'Please enable Bluetooth permissions in Settings:\n'
            '1. Open iPhone Settings\n'
            '2. Scroll down to "PlantMate"\n'
            '3. Enable all Bluetooth permissions'
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _startScan() async {
    setState(() {
      _scanResults = [];
      _isScanning = true;
    });

    try {
      debugPrint('🔍 Checking Bluetooth state...');
      
      // Wait for Bluetooth to be in a known state (powered on)
      // This fixes the CBManagerStateUnknown error on first launch
      int waitAttempts = 0;
      while (waitAttempts < 10) {
        final bluetoothState = FlutterBluePlus.adapterStateNow;
        debugPrint('📱 Bluetooth state: $bluetoothState');
        
        if (bluetoothState == BluetoothAdapterState.on) {
          debugPrint('✅ Bluetooth is powered on, starting scan...');
          break;
        }
        
        if (bluetoothState == BluetoothAdapterState.unavailable || 
            bluetoothState == BluetoothAdapterState.off) {
          throw Exception('Bluetooth is ${bluetoothState.toString().split('.').last}. Please turn on Bluetooth.');
        }
        
        // State is unknown, wait a bit and retry
        debugPrint('⏳ Bluetooth state is unknown, waiting...');
        await Future.delayed(const Duration(milliseconds: 500));
        waitAttempts++;
      }
      
      debugPrint('🔍 Starting BLE scan...');
      
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 15),
      );

      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        debugPrint('📡 Found ${results.length} devices');
        
        // Debug: Print ALL device names to see what's being found
        for (var r in results) {
          if (r.device.platformName.isNotEmpty) {
            debugPrint('  📱 Device: ${r.device.platformName} (${r.device.remoteId})');
          }
        }
        
        setState(() {
          _scanResults = results
              .where((r) => r.device.platformName.startsWith('PlantSensor_'))
              .toList();
        });
        
        if (_scanResults.isNotEmpty) {
          debugPrint('✅ Found PlantSensor devices: ${_scanResults.length}');
        }
      });

      await Future.delayed(const Duration(seconds: 15));
      await FlutterBluePlus.stopScan();
      
      debugPrint('🛑 Scan complete. Found ${_scanResults.length} plant sensors');
    } catch (e) {
      debugPrint('❌ Error scanning: $e');
      _showError('Scanning failed: $e');
    }

    setState(() {
      _isScanning = false;
    });
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🔍 Add New Sensor'),
        elevation: 2,
      ),
      body: Column(
        children: [
          Container(
            color: Colors.blue[50],
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue[700]),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Make sure your ESP32 is in Setup Mode (LED blinking)!',
                    style: TextStyle(color: Colors.blue[900]),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isScanning ? null : _startScan,
                icon: _isScanning
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.search),
                label: Text(_isScanning ? 'Scanning...' : 'Scan for Sensors'),
              ),
            ),
          ),

          Expanded(
            child: _scanResults.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.grass,
                          size: 80,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _isScanning
                              ? 'Looking for sensors...'
                              : 'No sensors found',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                        if (!_isScanning) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Make sure your ESP32 is powered on',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _scanResults.length,
                    itemBuilder: (context, index) {
                      final result = _scanResults[index];
                      return DeviceTile(
                        device: result.device,
                        rssi: result.rssi,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  ProvisioningScreen(device: result.device),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// DEVICE TILE & PROVISIONING SCREEN - Your existing code
// =============================================================================

class DeviceTile extends StatelessWidget {
  final BluetoothDevice device;
  final int rssi;
  final VoidCallback onTap;

  const DeviceTile({
    super.key,
    required this.device,
    required this.rssi,
    required this.onTap,
  });

  String get deviceId {
    final name = device.platformName;
    return name.replaceFirst('PlantSensor_', '');
  }

  IconData get signalIcon {
    if (rssi > -60) return Icons.signal_cellular_4_bar;
    if (rssi > -70) return Icons.signal_cellular_alt_2_bar;
    return Icons.signal_cellular_alt_1_bar;
  }

  Color get signalColor {
    if (rssi > -60) return Colors.green;
    if (rssi > -70) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.green[100],
            borderRadius: BorderRadius.circular(25),
          ),
          child: const Icon(
            Icons.sensors,
            color: Colors.green,
            size: 28,
          ),
        ),
        title: Text(
          device.platformName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Text('ID: $deviceId'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(signalIcon, color: signalColor),
            Text(
              '$rssi dBm',
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

// Provisioning Screen - Keep your existing working code
class ProvisioningScreen extends StatefulWidget {
  final BluetoothDevice device;

  const ProvisioningScreen({super.key, required this.device});

  @override
  State<ProvisioningScreen> createState() => _ProvisioningScreenState();
}

class _ProvisioningScreenState extends State<ProvisioningScreen> {
  final _ssidController = TextEditingController();
  final _passwordController = TextEditingController();
  final _deviceNameController = TextEditingController(text: 'My Plant');

  bool _matchesUuid(String receivedUuid, String expectedFullUuid) {
    receivedUuid = receivedUuid.toLowerCase().replaceAll('-', '');
    expectedFullUuid = expectedFullUuid.toLowerCase().replaceAll('-', '');
    
    if (receivedUuid == expectedFullUuid) return true;
    
    if (receivedUuid.length == 4) {
      String shortFromFull = expectedFullUuid.substring(4, 8);
      return receivedUuid == shortFromFull;
    }
    return false;
  }

  bool _isConnecting = false;
  bool _isProvisioning = false;
  String _statusMessage = 'Ready to connect';

  static const String SERVICE_UUID = '0000180a-0000-1000-8000-00805f9b34fb';
  static const String CHAR_UUID_SSID = '00002a24-0000-1000-8000-00805f9b34fb';
  static const String CHAR_UUID_PASS = '00002a25-0000-1000-8000-00805f9b34fb';
  static const String CHAR_UUID_NAME = '00002a29-0000-1000-8000-00805f9b34fb';
  static const String CHAR_UUID_PROV = '00002a26-0000-1000-8000-00805f9b34fb';

  @override
  void dispose() {
    _ssidController.dispose();
    _passwordController.dispose();
    _deviceNameController.dispose();
    super.dispose();
  }

  Future<void> _provisionDevice() async {
    if (_ssidController.text.isEmpty || _passwordController.text.isEmpty) {
      _showError('Please enter WiFi credentials');
      return;
    }

    setState(() {
      _isConnecting = true;
      _statusMessage = 'Connecting to sensor...';
    });

    try {
      debugPrint('🔌 Connecting to ${widget.device.platformName}...');
      
      await widget.device.connect(
        timeout: const Duration(seconds: 20),
        autoConnect: false,
      );

      debugPrint('✅ Connected! Discovering services...');

      setState(() {
        _statusMessage = 'Discovering services...';
      });

      List<BluetoothService> services = await widget.device.discoverServices();
      debugPrint('📋 Found ${services.length} services');

      BluetoothService? plantService;
      for (var service in services) {
        debugPrint('   Service: ${service.uuid}');
        if (_matchesUuid(service.uuid.toString(), SERVICE_UUID)) {
          plantService = service;
          debugPrint('✅ Found plant sensor service!');
          break;
        }
      }

      if (plantService == null) {
        throw Exception('Plant sensor service not found. Is ESP32 in Setup Mode?');
      }

      setState(() {
        _isProvisioning = true;
        _statusMessage = 'Sending WiFi credentials...';
      });

      BluetoothCharacteristic? ssidChar, passChar, nameChar, provChar;

      for (var char in plantService.characteristics) {
        final charUuid = char.uuid.toString();
        debugPrint('   Characteristic: $charUuid');
        if (_matchesUuid(charUuid, CHAR_UUID_SSID)) ssidChar = char;
        if (_matchesUuid(charUuid, CHAR_UUID_PASS)) passChar = char;
        if (_matchesUuid(charUuid, CHAR_UUID_NAME)) nameChar = char;
        if (_matchesUuid(charUuid, CHAR_UUID_PROV)) provChar = char;
      }

      if (ssidChar != null) {
        debugPrint('📤 Sending SSID: ${_ssidController.text}');
        await ssidChar.write(_ssidController.text.codeUnits, withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 300));
      } else {
        throw Exception('SSID characteristic not found');
      }

      if (passChar != null) {
        debugPrint('📤 Sending password (length: ${_passwordController.text.length})');
        await passChar.write(_passwordController.text.codeUnits, withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 300));
      } else {
        throw Exception('Password characteristic not found');
      }

      if (nameChar != null) {
        debugPrint('📤 Sending device name: ${_deviceNameController.text}');
        await nameChar.write(_deviceNameController.text.codeUnits, withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 300));
      }

      setState(() {
        _statusMessage = 'Finalizing setup...';
      });

      if (provChar != null) {
        debugPrint('📤 Sending provision complete signal');
        await provChar.write([0x01], withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 500));
      } else {
        throw Exception('Provision characteristic not found');
      }

      debugPrint('✅ Provisioning complete!');

      setState(() {
        _statusMessage = 'Success! Sensor is connecting to WiFi...';
      });

      await widget.device.disconnect();

      if (mounted) {
        _showSuccessDialog();
      }
    } catch (e) {
      debugPrint('❌ Provisioning error: $e');
      _showError('Failed: $e');
      
      try {
        await widget.device.disconnect();
      } catch (_) {}
    } finally {
      setState(() {
        _isConnecting = false;
        _isProvisioning = false;
      });
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
      ),
    );
    setState(() {
      _statusMessage = 'Error: $message';
    });
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Text('Sensor Connected!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your sensor has been configured!',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
            Text('Device: ${_deviceNameController.text}'),
            Text('Network: ${_ssidController.text}'),
            const SizedBox(height: 16),
            const Text(
              '🌱 Next: Add plant information',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Take a photo or enter details manually to get personalized care tips.',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Back to scan screen
              Navigator.of(context).pop(); // Back to home screen
            },
            child: const Text('Skip for Now'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Back to scan screen
              Navigator.of(context).pop(); // Back to home screen
              
              // Extract device ID from BLE device name
              // BLE name format: "PlantSensor_PS_5720" -> deviceId: "PS_5720"
              String deviceId = widget.device.platformName;
              if (deviceId.contains('_')) {
                // Extract part after the last underscore (e.g., "PlantSensor_PS_5720" -> "PS_5720")
                final parts = deviceId.split('_');
                if (parts.length >= 2) {
                  deviceId = '${parts[parts.length - 2]}_${parts[parts.length - 1]}';
                }
              }
              
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PlantIdentificationScreen(
                    deviceId: deviceId,
                    currentDeviceName: _deviceNameController.text,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.camera_alt),
            label: const Text('Add Plant Info'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.platformName),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: _isProvisioning ? Colors.blue[50] : Colors.grey[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    if (_isConnecting || _isProvisioning)
                      const Padding(
                        padding: EdgeInsets.only(right: 12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        _statusMessage,
                        style: TextStyle(
                          color: Colors.grey[800],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Device Name',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _deviceNameController,
              decoration: const InputDecoration(
                hintText: 'e.g., Living Room Monstera',
                prefixIcon: Icon(Icons.grass),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'WiFi Network',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _ssidController,
              decoration: const InputDecoration(
                hintText: 'WiFi Network Name',
                prefixIcon: Icon(Icons.wifi),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'WiFi Password',
                prefixIcon: Icon(Icons.lock),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: (_isConnecting || _isProvisioning) ? null : _provisionDevice,
                child: Text(
                  _isConnecting || _isProvisioning ? 'Connecting...' : 'Connect Sensor',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, size: 20, color: Colors.blue[700]),
                      const SizedBox(width: 8),
                      Text(
                        'Setup Tips:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[900],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Make sure ESP32 shows "BLE advertising" in Serial Monitor\n'
                    '• Enter your 2.4GHz WiFi network (ESP32 doesn\'t support 5GHz)\n'
                    '• After connecting, ESP32 will restart and connect to WiFi\n'
                    '• Your device will appear on the home screen!',
                    style: TextStyle(fontSize: 12, color: Colors.blue[900]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}