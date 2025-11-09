import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';

// ============================================================================
// BLE-ONLY VERSION - NO FIREBASE
// This version lets you test BLE provisioning without Firebase build issues
// Add Firebase back after BLE works!
// ============================================================================

void main() {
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
      home: const DeviceScanScreen(),
    );
  }
}

// =============================================================================
// DEVICE SCAN SCREEN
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
    // Request necessary permissions for iOS
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();
    
    debugPrint('Bluetooth permissions: $statuses');
  }

  Future<void> _startScan() async {
    setState(() {
      _scanResults = [];
      _isScanning = true;
    });

    try {
      debugPrint('🔍 Starting BLE scan...');
      
      // Start scanning (iOS-compatible)
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 15),
      );

      // Listen to scan results
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        debugPrint('📡 Found ${results.length} devices');
        
        setState(() {
          _scanResults = results
              .where((r) => r.device.platformName.startsWith('PlantSensor_'))
              .toList();
        });
        
        if (_scanResults.isNotEmpty) {
          debugPrint('✅ Found PlantSensor devices: ${_scanResults.length}');
        }
      });

      // Auto-stop after timeout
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
        title: const Text('🌱 Plant Sensors'),
        elevation: 2,
      ),
      body: Column(
        children: [
          // Info banner
          Container(
            color: Colors.blue[50],
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue[700]),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'BLE-only test version. Make sure ESP32 is in Setup Mode!',
                    style: TextStyle(color: Colors.blue[900]),
                  ),
                ),
              ],
            ),
          ),

          // Scan Button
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

          // Device List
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
                              ? 'Looking for plant sensors...'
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
                          const SizedBox(height: 4),
                          Text(
                            'and in Setup Mode (BLE advertising)',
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
// DEVICE TILE WIDGET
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

// =============================================================================
// PROVISIONING SCREEN
// =============================================================================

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

  // BLE Characteristic UUIDs (matching your ESP32 code)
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
      
      // Connect to device
      await widget.device.connect(
        timeout: const Duration(seconds: 20),
        autoConnect: false,
      );

      debugPrint('✅ Connected! Discovering services...');

      setState(() {
        _statusMessage = 'Discovering services...';
      });

      // Discover services
      List<BluetoothService> services = await widget.device.discoverServices();
      debugPrint('📋 Found ${services.length} services');

      // Find our service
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

      // Get characteristics
      BluetoothCharacteristic? ssidChar, passChar, nameChar, provChar;

      for (var char in plantService.characteristics) {
        final charUuid = char.uuid.toString().toLowerCase();
        debugPrint('   Characteristic: $charUuid');
        if (_matchesUuid(charUuid, CHAR_UUID_SSID)) ssidChar = char;
        if (_matchesUuid(charUuid, CHAR_UUID_PASS)) passChar = char;
        if (_matchesUuid(charUuid, CHAR_UUID_NAME)) nameChar = char;
        if (_matchesUuid(charUuid, CHAR_UUID_PROV)) provChar = char;
      }

      // Send SSID
      if (ssidChar != null) {
        debugPrint('📤 Sending SSID: ${_ssidController.text}');
        await ssidChar.write(_ssidController.text.codeUnits, withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 300));
      } else {
        throw Exception('SSID characteristic not found');
      }

      // Send Password
      if (passChar != null) {
        debugPrint('📤 Sending password (length: ${_passwordController.text.length})');
        await passChar.write(_passwordController.text.codeUnits, withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 300));
      } else {
        throw Exception('Password characteristic not found');
      }

      // Send Device Name
      if (nameChar != null) {
        debugPrint('📤 Sending device name: ${_deviceNameController.text}');
        await nameChar.write(_deviceNameController.text.codeUnits, withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 300));
      }

      setState(() {
        _statusMessage = 'Finalizing setup...';
      });

      // Send Provision Complete signal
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

      // Disconnect
      await widget.device.disconnect();

      // Show success dialog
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
            Text('Success!'),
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
              '💡 Check your ESP32 Serial Monitor to confirm WiFi connection.',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Done'),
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
            // Status Card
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

            // Device Name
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

            // WiFi Network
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

            // WiFi Password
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

            // Connect Button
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

            // Help text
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
                        'Testing Tips:',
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
                    '• After connecting, ESP32 will restart and connect to WiFi',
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