import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';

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
    // Request necessary permissions
    if (await Permission.bluetoothScan.isDenied) {
      await Permission.bluetoothScan.request();
    }
    if (await Permission.bluetoothConnect.isDenied) {
      await Permission.bluetoothConnect.request();
    }
    if (await Permission.location.isDenied) {
      await Permission.location.request();
    }
  }

  Future<void> _startScan() async {
    setState(() {
      _scanResults = [];
      _isScanning = true;
    });

    try {
      // Start scanning
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 10),
      );

      // Listen to scan results
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        setState(() {
          _scanResults = results
              .where((r) => r.device.platformName.startsWith('PlantSensor_'))
              .toList();
        });
      });

      // Auto-stop after timeout
      await Future.delayed(const Duration(seconds: 10));
      await FlutterBluePlus.stopScan();
    } catch (e) {
      debugPrint('Error scanning: $e');
    }

    setState(() {
      _isScanning = false;
    });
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
                            'Make sure your sensor is powered on',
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
            Icon(signalIcon, color: Colors.grey[600]),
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
      // Connect to device
      await widget.device.connect(timeout: const Duration(seconds: 15));

      setState(() {
        _statusMessage = 'Discovering services...';
      });

      // Discover services
      List<BluetoothService> services = await widget.device.discoverServices();

      // Find our service
      BluetoothService? plantService;
      for (var service in services) {
        if (service.uuid.toString().toLowerCase() ==
            SERVICE_UUID.toLowerCase()) {
          plantService = service;
          break;
        }
      }

      if (plantService == null) {
        throw Exception('Plant sensor service not found');
      }

      setState(() {
        _isProvisioning = true;
        _statusMessage = 'Sending WiFi credentials...';
      });

      // Get characteristics
      BluetoothCharacteristic? ssidChar, passChar, nameChar, provChar;

      for (var char in plantService.characteristics) {
        final uuid = char.uuid.toString().toLowerCase();
        if (uuid == CHAR_UUID_SSID.toLowerCase()) ssidChar = char;
        if (uuid == CHAR_UUID_PASS.toLowerCase()) passChar = char;
        if (uuid == CHAR_UUID_NAME.toLowerCase()) nameChar = char;
        if (uuid == CHAR_UUID_PROV.toLowerCase()) provChar = char;
      }

      // Send SSID
      if (ssidChar != null) {
        await ssidChar.write(_ssidController.text.codeUnits);
        await Future.delayed(const Duration(milliseconds: 200));
      }

      // Send Password
      if (passChar != null) {
        await passChar.write(_passwordController.text.codeUnits);
        await Future.delayed(const Duration(milliseconds: 200));
      }

      // Send Device Name
      if (nameChar != null) {
        await nameChar.write(_deviceNameController.text.codeUnits);
        await Future.delayed(const Duration(milliseconds: 200));
      }

      setState(() {
        _statusMessage = 'Finalizing setup...';
      });

      // Send Provision Complete signal
      if (provChar != null) {
        await provChar.write([0x01]); // Send "1"
        await Future.delayed(const Duration(milliseconds: 500));
      }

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
      debugPrint('Provisioning error: $e');
      _showError('Failed to provision device: $e');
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
              'Your sensor has been configured and is connecting to WiFi.',
            ),
            const SizedBox(height: 16),
            Text(
              'Device: ${_deviceNameController.text}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Network: ${_ssidController.text}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Return to scan screen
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
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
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

            // WiFi Credentials
            const Text(
              'WiFi Network',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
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

            // Provision Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: (_isConnecting || _isProvisioning)
                    ? null
                    : _provisionDevice,
                child: Text(
                  _isConnecting || _isProvisioning
                      ? 'Connecting...'
                      : 'Connect Sensor',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Help Text
            Text(
              '💡 Make sure your phone is connected to the WiFi network you want to use.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}