import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import 'screens/plant_identification_screen.dart';

// Watering animation controller for custom dialog
class WateringProgressController {
  late AnimationController _animationController;
  late Animation<double> _progressAnimation;
  
  void init(TickerProvider vsync) {
    _animationController = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: vsync,
    );
    _progressAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.linear),
    );
    _animationController.forward();
  }
  
  Animation<double> get progress => _progressAnimation;
  AnimationController get controller => _animationController;
  
  void dispose() {
    _animationController.dispose();
  }
}

// Custom Watering Dialog with animated water drop showing progress
class WateringProgressDialog extends StatefulWidget {
  final String plantName;
  
  const WateringProgressDialog({
    super.key,
    required this.plantName,
  });

  @override
  State<WateringProgressDialog> createState() => _WateringProgressDialogState();
}

class _WateringProgressDialogState extends State<WateringProgressDialog> with TickerProviderStateMixin {
  late WateringProgressController _controller;
  
  @override
  void initState() {
    super.initState();
    _controller = WateringProgressController();
    _controller.init(this);
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Center(
        child: AnimatedBuilder(
          animation: _controller.progress,
          builder: (context, child) {
            int percentage = ((_controller.progress.value) * 100).toInt();
            
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Water drop with percentage
                SizedBox(
                  width: 200,
                  height: 280,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Animated water drop background
                      CustomPaint(
                        painter: WaterDropPainter(
                          fillPercentage: _controller.progress.value,
                        ),
                        size: const Size(200, 280),
                      ),
                      // Percentage text in center
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$percentage%',
                            style: const TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Watering',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white70,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Message
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'The plant is getting watered',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.green[700],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.plantName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Linear progress bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: _controller.progress.value,
                          minHeight: 6,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.blue[400]!,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // OK button
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue[500],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'OK',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// Custom painter for water drop shape with filling animation
class WaterDropPainter extends CustomPainter {
  final double fillPercentage;
  
  WaterDropPainter({required this.fillPercentage});
  
  @override
  void paint(Canvas canvas, Size size) {
    final borderPaint = Paint()
      ..color = Colors.blue[600]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    
    // Draw water drop outline (teardrop shape with rounded top)
    final path = Path();
    
    final topRadius = size.width * 0.28;  // Bigger top
    final topCenterY = centerY - size.height * 0.12;
    
    // Start from the top of the circle
    path.moveTo(centerX, topCenterY - topRadius);
    
    // Right arc of the circle
    path.arcToPoint(
      Offset(centerX + topRadius, topCenterY),
      radius: Radius.circular(topRadius),
      clockwise: true,
    );
    
    // Right curve down to point
    path.quadraticBezierTo(
      centerX + size.width * 0.4,
      centerY + size.height * 0.2,
      centerX,
      centerY + size.height * 0.5,
    );
    
    // Left curve back up
    path.quadraticBezierTo(
      centerX - size.width * 0.4,
      centerY + size.height * 0.2,
      centerX - topRadius,
      topCenterY,
    );
    
    // Left arc back to top
    path.arcToPoint(
      Offset(centerX, topCenterY - topRadius),
      radius: Radius.circular(topRadius),
      clockwise: true,
    );
    
    path.close();
    
    canvas.drawPath(path, borderPaint);
    
    // Draw the water fill
    final waterPath = Path();
    
    waterPath.moveTo(centerX, topCenterY - topRadius);
    
    waterPath.arcToPoint(
      Offset(centerX + topRadius, topCenterY),
      radius: Radius.circular(topRadius),
      clockwise: true,
    );
    
    waterPath.quadraticBezierTo(
      centerX + size.width * 0.4,
      centerY + size.height * 0.2,
      centerX,
      centerY + size.height * 0.5,
    );
    
    waterPath.quadraticBezierTo(
      centerX - size.width * 0.4,
      centerY + size.height * 0.2,
      centerX - topRadius,
      topCenterY,
    );
    
    waterPath.arcToPoint(
      Offset(centerX, topCenterY - topRadius),
      radius: Radius.circular(topRadius),
      clockwise: true,
    );
    
    waterPath.close();
    
    // Draw fill with gradient
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.blue[300]!,
        Colors.blue[600]!,
      ],
    );
    
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final gradientPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.fill;
    
    // Clip to fill percentage - stretch fill across full teardrop height
    canvas.save();
    final clipPath = Path();
    final dropTopY = topCenterY - topRadius;
    final dropBottomY = centerY + size.height * 0.5;
    final dropHeight = dropBottomY - dropTopY;
    final fillHeight = dropHeight * fillPercentage;
    clipPath.addRect(Rect.fromLTWH(
      0,
      dropBottomY - fillHeight,
      size.width,
      fillHeight,
    ));
    canvas.clipPath(clipPath);
    canvas.drawPath(waterPath, gradientPaint);
    canvas.restore();
  }
  
  @override
  bool shouldRepaint(WaterDropPainter oldDelegate) {
    return oldDelegate.fillPercentage != fillPercentage;
  }
}

// Floating teardrop confetti particle
class FloatingTeardrop extends StatefulWidget {
  final Offset startPosition;
  final Offset endPosition;
  final double size;
  final Duration duration;
  final int index;
  final VoidCallback onComplete;
  
  const FloatingTeardrop({
    super.key,
    required this.startPosition,
    required this.endPosition,
    required this.size,
    required this.duration,
    required this.index,
    required this.onComplete,
  });

  @override
  State<FloatingTeardrop> createState() => _FloatingTeardropState();
}

class _FloatingTeardropState extends State<FloatingTeardrop> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;
  late Animation<double> _opacityAnimation;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );
    
    _offsetAnimation = Tween<Offset>(
      begin: widget.startPosition,
      end: widget.endPosition,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    
    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.7, 1.0, curve: Curves.easeOut),
      ),
    );
    
    _controller.forward().then((_) {
      widget.onComplete();
    });
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Positioned(
          left: _offsetAnimation.value.dx,
          top: _offsetAnimation.value.dy,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: SizedBox(
              width: widget.size,
              height: widget.size * 1.4,
              child: CustomPaint(
                painter: MiniWaterDropPainter(fillPercentage: 1.0),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Mini water drop painter for confetti
class MiniWaterDropPainter extends CustomPainter {
  final double fillPercentage;
  
  MiniWaterDropPainter({required this.fillPercentage});
  
  @override
  void paint(Canvas canvas, Size size) {
    final borderPaint = Paint()
      ..color = Colors.blue[600]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    
    final path = Path();
    
    final topRadius = size.width * 0.28;
    final topCenterY = centerY - size.height * 0.12;
    
    path.moveTo(centerX, topCenterY - topRadius);
    
    path.arcToPoint(
      Offset(centerX + topRadius, topCenterY),
      radius: Radius.circular(topRadius),
      clockwise: true,
    );
    
    path.quadraticBezierTo(
      centerX + size.width * 0.4,
      centerY + size.height * 0.2,
      centerX,
      centerY + size.height * 0.5,
    );
    
    path.quadraticBezierTo(
      centerX - size.width * 0.4,
      centerY + size.height * 0.2,
      centerX - topRadius,
      topCenterY,
    );
    
    path.arcToPoint(
      Offset(centerX, topCenterY - topRadius),
      radius: Radius.circular(topRadius),
      clockwise: true,
    );
    
    path.close();
    
    canvas.drawPath(path, borderPaint);
    
    // Draw fill
    final waterPath = Path();
    
    waterPath.moveTo(centerX, topCenterY - topRadius);
    
    waterPath.arcToPoint(
      Offset(centerX + topRadius, topCenterY),
      radius: Radius.circular(topRadius),
      clockwise: true,
    );
    
    waterPath.quadraticBezierTo(
      centerX + size.width * 0.4,
      centerY + size.height * 0.2,
      centerX,
      centerY + size.height * 0.5,
    );
    
    waterPath.quadraticBezierTo(
      centerX - size.width * 0.4,
      centerY + size.height * 0.2,
      centerX - topRadius,
      topCenterY,
    );
    
    waterPath.arcToPoint(
      Offset(centerX, topCenterY - topRadius),
      radius: Radius.circular(topRadius),
      clockwise: true,
    );
    
    waterPath.close();
    
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.blue[300]!,
        Colors.blue[600]!,
      ],
    );
    
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final gradientPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.fill;
    
    canvas.save();
    final clipPath = Path();
    final dropTopY = topCenterY - topRadius;
    final dropBottomY = centerY + size.height * 0.5;
    final dropHeight = dropBottomY - dropTopY;
    final fillHeight = dropHeight * fillPercentage;
    clipPath.addRect(Rect.fromLTWH(
      0,
      dropBottomY - fillHeight,
      size.width,
      fillHeight,
    ));
    canvas.clipPath(clipPath);
    canvas.drawPath(waterPath, gradientPaint);
    canvas.restore();
  }
  
  @override
  bool shouldRepaint(MiniWaterDropPainter oldDelegate) {
    return oldDelegate.fillPercentage != fillPercentage;
  }
}


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await dotenv.load(fileName: ".env");
  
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
      home: const HomeScreen(), 
    );
  }
}


class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Plants'),
        elevation: 2,
      ),
      body: StreamBuilder(
        stream: FirebaseDatabase.instance.ref('devices').onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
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

class DeviceDetailScreen extends StatefulWidget {
  final String deviceId;
  final String deviceName;

  const DeviceDetailScreen({
    super.key,
    required this.deviceId,
    required this.deviceName,
  });

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen> {
  late StreamSubscription<DatabaseEvent> _wateringSubscription;
  bool _isWatering = false;
  
  @override
  void initState() {
    super.initState();
    _setupWateringListener();
    // _startPolling(); // Disabled - listener is reliable enough
  }
  
  void _setupWateringListener() {
    try {
      debugPrint('Setting up watering listener for device: ${widget.deviceId}');
      
      // Listen to the entire device and extract watering field
      _wateringSubscription = FirebaseDatabase.instance
          .ref('devices/${widget.deviceId}')
          .onValue
          .listen(
            (DatabaseEvent event) {
              if (!mounted) return;
              
              // Extract the watering value from the device data
              bool isWateringNow = false;
              final snapshot = event.snapshot;
              
              if (snapshot.value != null) {
                try {
                  if (snapshot.value is Map) {
                    final deviceData = Map<String, dynamic>.from(snapshot.value as Map);
                    
                    // Try to get watering directly
                    var wateringValue = deviceData['watering'];
                    
                    // If watering is a map like {watering: true}, extract it
                    if (wateringValue is Map) {
                      final wateringMap = Map<String, dynamic>.from(wateringValue);
                      wateringValue = wateringMap['watering'];
                    }
                    
                    if (wateringValue is bool) {
                      isWateringNow = wateringValue;
                    } else if (wateringValue is int) {
                      isWateringNow = wateringValue == 1;
                    } else if (wateringValue == null) {
                      isWateringNow = false;
                    } else {
                      debugPrint('Unexpected watering value type: ${wateringValue.runtimeType}, value: $wateringValue');
                      isWateringNow = false;
                    }
                  }
                } catch (e) {
                  debugPrint('Error parsing watering data: $e');
                  isWateringNow = false;
                }
              }
              
              debugPrint('Listener: Watering status changed: isWateringNow=$isWateringNow, _isWatering=$_isWatering');
              
              // Only show dialog if currently not watering AND watering just started
              if (isWateringNow && !_isWatering) {
                debugPrint('Listener: Watering STARTED! Showing dialog...');
                _isWatering = true;
                
                // Update lastWatered timestamp when watering starts
                _updateLastWateredTimestamp();
                
                _showWateringDialog();
              } 
              // Only close dialog if was watering AND watering just stopped
              else if (!isWateringNow && _isWatering) {
                debugPrint('Watering stopped! Closing dialog...');
                _isWatering = false;
                // Try to pop only if a dialog is actually shown
                if (mounted) {
                  try {
                    Navigator.of(context).pop();
                  } catch (e) {
                    debugPrint('Error closing watering dialog: $e');
                  }
                }
              }
            },
            onError: (error) {
              debugPrint('Error listening to watering status: $error');
            },
          );
    } catch (e) {
      debugPrint('Error setting up watering listener: $e');
    }
  }
  
  void _updateLastWateredTimestamp() async {
    try {
      await FirebaseDatabase.instance
          .ref('devices/${widget.deviceId}/lastWatered')
          .set(DateTime.now().millisecondsSinceEpoch);
      debugPrint('Updated lastWatered timestamp');
    } catch (e) {
      debugPrint('Error updating lastWatered timestamp: $e');
    }
  }
  
  void _showWateringDialog() {
    if (!mounted) return;
    
    debugPrint('Showing watering dialog for: ${widget.deviceName}');
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WateringProgressDialog(
        plantName: widget.deviceName,
      ),
    ).then((_) {
      debugPrint('Watering dialog closed');
      if (mounted) {
        _isWatering = false;
      }
    });
  }
  
  @override
  void dispose() {
    _wateringSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.deviceName),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Device',
            onPressed: () => _showDeleteConfirmation(context, widget.deviceId, widget.deviceName),
          ),
        ],
      ),
      body: StreamBuilder(
        stream: FirebaseDatabase.instance.ref('devices/${widget.deviceId}').onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          // Handle connection state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading device data...'),
                ],
              ),
            );
          }
          
          // Handle errors
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 80, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error loading device: ${snapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            );
          }
          
          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, size: 80, color: Colors.blue),
                  const SizedBox(height: 16),
                  const Text('Device data not found'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            );
          }

          Map<String, dynamic> data =
              Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);

          int moisture = data['moisture'] ?? 0;
          int temperature = data['temperature'] ?? 0;
          
          // Get last watered timestamp
          dynamic lastWateredRaw = data['lastWatered'];
          String lastWateredText = 'Never';
          if (lastWateredRaw != null) {
            try {
              int timestamp = 0;
              if (lastWateredRaw is int) {
                timestamp = lastWateredRaw;
              } else if (lastWateredRaw is String) {
                timestamp = int.parse(lastWateredRaw);
              }
              
              if (timestamp > 0) {
                final dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
                final now = DateTime.now();
                final difference = now.difference(dateTime);
                
                if (difference.inMinutes < 1) {
                  lastWateredText = 'Just now';
                } else if (difference.inHours < 1) {
                  lastWateredText = '${difference.inMinutes}m ago';
                } else if (difference.inDays < 1) {
                  lastWateredText = '${difference.inHours}h ago';
                } else if (difference.inDays < 7) {
                  lastWateredText = '${difference.inDays}d ago';
                } else {
                  lastWateredText = '${dateTime.month}/${dateTime.day} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
                }
              }
            } catch (e) {
              debugPrint('Error parsing lastWatered timestamp: $e');
            }
          }
          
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

                // Last Watered Card
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.water_drop, color: Colors.blue),
                    title: const Text('Last Watered'),
                    trailing: Text(
                      lastWateredText,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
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
                                'Plant Care',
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
                                        deviceId: widget.deviceId,
                                        currentDeviceName: widget.deviceName,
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
                              'Watering',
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
                              'Light Requirements',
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
                              'Soil Type',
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

                const SizedBox(height: 16),

                // Auto-Watering Control (if plant info exists)
                if (hasPlantInfo)
                  Card(
                    color: Colors.blue[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Automatic Watering',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'ESP32 waters automatically when needed',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                              Switch(
                                value: plantInfo['autoWateringEnabled'] as bool? ?? false,
                                onChanged: (value) async {
                                  try {
                                    await FirebaseDatabase.instance
                                        .ref('devices/${widget.deviceId}/plantInfo/autoWateringEnabled')
                                        .set(value);
                                    
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            value ? 'Auto-watering enabled' : 'Auto-watering disabled',
                                          ),
                                          backgroundColor: value ? Colors.green : Colors.orange,
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Error updating setting: $e'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Tip: Turn off when first adding the plant to soil. Enable once the sensor is properly buried in the soil.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[700],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 24),

                // Action Button - Only show when auto-watering is disabled
                if (!hasPlantInfo || !(plantInfo['autoWateringEnabled'] as bool? ?? false))
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        // Update lastWatered timestamp in Firebase
                        try {
                          await FirebaseDatabase.instance
                              .ref('devices/${widget.deviceId}/lastWatered')
                              .set(DateTime.now().millisecondsSinceEpoch);
                        } catch (e) {
                          debugPrint('Error updating lastWatered: $e');
                        }
                        
                        // Show snackbar
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Watered!'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                        
                        // Show confetti teardrops
                        _showTearDropConfetti(context);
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

  void _showTearDropConfetti(BuildContext context) {
    // Get screen size to calculate approximate button position
    final screenSize = MediaQuery.of(context).size;
    
    // Button is roughly centered horizontally and near the bottom
    final centerX = screenSize.width / 2;
    final centerY = screenSize.height - 100; // Approximate button position
    
    // Get the overlay
    final overlay = Overlay.of(context);
    
    // Create 8 teardrops radiating outward from button (confetti style)
    for (int i = 0; i < 8; i++) {
      // Angle around the circle (0 to 360 degrees, in radians)
      final angle = (i / 8) * 2 * pi;
      final distance = 100.0; // How far from button they travel
      
      // Calculate end position using trigonometry (spreads outward in all directions)
      final endX = centerX + (distance * cos(angle));
      final endY = centerY + (distance * sin(angle)) - 80; // Move up more
      
      late OverlayEntry tearDropEntry;
      
      tearDropEntry = OverlayEntry(
        builder: (context) => FloatingTeardrop(
          startPosition: Offset(centerX, centerY),
          endPosition: Offset(endX, endY),
          size: 20,
          duration: const Duration(milliseconds: 1200),
          index: i,
          onComplete: () {
            tearDropEntry.remove();
          },
        ),
      );
      
      overlay.insert(tearDropEntry);
    }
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
      debugPrint('Checking Bluetooth state...');
      
      int waitAttempts = 0;
      while (waitAttempts < 10) {
        final bluetoothState = FlutterBluePlus.adapterStateNow;
        debugPrint('Bluetooth state: $bluetoothState');
        
        if (bluetoothState == BluetoothAdapterState.on) {
          debugPrint('Bluetooth is powered on, starting scan...');
          break;
        }
        
        if (bluetoothState == BluetoothAdapterState.unavailable || 
            bluetoothState == BluetoothAdapterState.off) {
          throw Exception('Bluetooth is ${bluetoothState.toString().split('.').last}. Please turn on Bluetooth.');
        }
        
        debugPrint('Bluetooth state is unknown, waiting...');
        await Future.delayed(const Duration(milliseconds: 500));
        waitAttempts++;
      }
      
      debugPrint('Starting BLE scan...');
      
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 15),
      );

      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        debugPrint('Found ${results.length} devices');
        
        for (var r in results) {
          if (r.device.platformName.isNotEmpty) {
            debugPrint('Device: ${r.device.platformName} (${r.device.remoteId})');
          }
        }
        
        setState(() {
          _scanResults = results
              .where((r) => r.device.platformName.startsWith('PlantSensor_'))
              .toList();
        });
        
        if (_scanResults.isNotEmpty) {
          debugPrint('Found PlantSensor devices: ${_scanResults.length}');
        }
      });

      await Future.delayed(const Duration(seconds: 15));
      await FlutterBluePlus.stopScan();
      
      debugPrint('Scan complete. Found ${_scanResults.length} plant sensors');
    } catch (e) {
      debugPrint('Error scanning: $e');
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
        title: const Text('Add New Sensor'),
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
      debugPrint('Connecting to ${widget.device.platformName}...');
      
      await widget.device.connect(
        timeout: const Duration(seconds: 20),
        autoConnect: false,
      );

      debugPrint('Connected! Discovering services...');

      setState(() {
        _statusMessage = 'Discovering services...';
      });

      List<BluetoothService> services = await widget.device.discoverServices();
      debugPrint('Found ${services.length} services');

      BluetoothService? plantService;
      for (var service in services) {
        debugPrint('Service: ${service.uuid}');
        if (_matchesUuid(service.uuid.toString(), SERVICE_UUID)) {
          plantService = service;
          debugPrint('Found plant sensor service!');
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
        debugPrint('Characteristic: $charUuid');
        if (_matchesUuid(charUuid, CHAR_UUID_SSID)) ssidChar = char;
        if (_matchesUuid(charUuid, CHAR_UUID_PASS)) passChar = char;
        if (_matchesUuid(charUuid, CHAR_UUID_NAME)) nameChar = char;
        if (_matchesUuid(charUuid, CHAR_UUID_PROV)) provChar = char;
      }

      if (ssidChar != null) {
        debugPrint('Sending SSID: ${_ssidController.text}');
        await ssidChar.write(_ssidController.text.codeUnits, withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 300));
      } else {
        throw Exception('SSID characteristic not found');
      }

      if (passChar != null) {
        debugPrint('Sending password (length: ${_passwordController.text.length})');
        await passChar.write(_passwordController.text.codeUnits, withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 300));
      } else {
        throw Exception('Password characteristic not found');
      }

      if (nameChar != null) {
        debugPrint('Sending device name: ${_deviceNameController.text}');
        await nameChar.write(_deviceNameController.text.codeUnits, withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 300));
      }

      setState(() {
        _statusMessage = 'Finalizing setup...';
      });

      if (provChar != null) {
        debugPrint('Sending provision complete signal');
        await provChar.write([0x01], withoutResponse: false);
        await Future.delayed(const Duration(milliseconds: 500));
      } else {
        throw Exception('Provision characteristic not found');
      }

      debugPrint('Provisioning complete!');

      setState(() {
        _statusMessage = 'Success! Sensor is connecting to WiFi...';
      });

      await widget.device.disconnect();

      if (mounted) {
        _showSuccessDialog();
      }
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
              'Next: Add plant information',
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