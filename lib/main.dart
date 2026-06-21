import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'services/notification_service.dart';
import 'widgets/app_drawer.dart';
import 'widgets/faq_sheet.dart';

import 'screens/plant_identification_screen.dart';
import 'config.dart';
import 'mock/mock_data.dart';
import 'models/plant_device.dart';
import 'services/plant_data_service.dart';
import 'theme.dart';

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


// Compact moisture ring used in DeviceCard
class MoistureRingPainter extends CustomPainter {
  final double value; // 0.0–1.0
  final Color color;

  const MoistureRingPainter({required this.value, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );

    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        2 * pi * value,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(MoistureRingPainter old) =>
      old.value != value || old.color != color;
}

// Large arc gauge used in DeviceDetailScreen hero card
class MoistureArcPainter extends CustomPainter {
  final double value; // 0.0–1.0
  final Color color;

  const MoistureArcPainter({required this.value, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 18;
    const startAngle = pi * 0.75;
    const totalSweep = pi * 1.5;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      totalSweep,
      false,
      Paint()
        ..color = const Color(0xFFEEEAE3)
        ..strokeWidth = 18
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        totalSweep * value,
        false,
        Paint()
          ..color = color
          ..strokeWidth = 18
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(MoistureArcPainter old) =>
      old.value != value || old.color != color;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: ".env");
  } catch (_) {}

  if (!kMockMode) {
    await Firebase.initializeApp();
    await NotificationService.init();
  }

  runApp(const SmartPlantMonitorApp());
}

class SmartPlantMonitorApp extends StatelessWidget {
  const SmartPlantMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PlantMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const HomeScreen(),
    );
  }
}


class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('PlantMate'),
        leading: Semantics(
          label: 'Open menu',
          button: true,
          child: Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.menu),
              tooltip: 'Menu',
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
        ),
        actions: [
          Semantics(
            label: 'Help and frequently asked questions',
            button: true,
            child: IconButton(
              icon: const Icon(Icons.help_outline),
              tooltip: 'Help & FAQ',
              onPressed: () => FAQSheet.show(context),
            ),
          ),
        ],
      ),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: PlantDataService.devicesStream(),
        initialData: kMockMode ? MockData.devices : null,
        builder: (context, AsyncSnapshot<Map<String, dynamic>?> snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text('Something went wrong',
                      style: TextStyle(
                          fontSize: 16, color: AppColors.darkText)),
                  const SizedBox(height: 4),
                  Text('${snapshot.error}',
                      style:
                          TextStyle(fontSize: 13, color: AppColors.muted)),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: AppColors.lightSage.withValues(alpha: 0.4),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.eco_outlined,
                          size: 48, color: AppColors.good),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'No plants yet',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkText),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap "Add Plant" to connect your first sensor.',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 14, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            );
          }

          final devicesMap = snapshot.data!;

          int totalSensors = 0;
          int criticalCount = 0;
          int warningCount = 0;
          final deviceCards = <Widget>[];
          devicesMap.forEach((key, value) {
            final device = PlantDevice.fromMap('$key', value as Map);
            totalSensors += device.totalSensors;
            criticalCount += device.criticalCount;
            warningCount += device.warningCount;
            deviceCards.add(DeviceCard(device: device));
          });

          String summaryText;
          Color summaryColor;
          if (criticalCount > 0) {
            summaryText =
                '$criticalCount need${criticalCount == 1 ? 's' : ''} water'
                '${warningCount > 0 ? ' · $warningCount getting dry' : ''}';
            summaryColor = AppColors.dry;
          } else if (warningCount > 0) {
            summaryText =
                '$warningCount getting dry — water soon';
            summaryColor = AppColors.warning;
          } else {
            summaryText = 'All looking healthy';
            summaryColor = AppColors.good;
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$totalSensors sensor${totalSensors == 1 ? '' : 's'}'
                      ' · ${deviceCards.length} device${deviceCards.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summaryText,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: summaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              ...deviceCards,
            ],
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
        label: const Text('Add Plant'),
      ),
    );
  }
}

// =============================================================================
// DEVICE CARD - One card per ESP32, lists all its sensor slots
// =============================================================================

class DeviceCard extends StatelessWidget {
  final PlantDevice device;

  const DeviceCard({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    final slots = device.allSlots;
    final isOffline = device.isOffline;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DeviceDetailScreen(device: device),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Device header row
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isOffline
                            ? Colors.grey[100]
                            : AppColors.lightSage.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.developer_board,
                        size: 18,
                        color: isOffline ? AppColors.muted : AppColors.forest,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        device.displayName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    if (isOffline)
                      _StatusBadge(label: 'Offline', color: AppColors.muted)
                    else ...[
                      if (device.criticalCount > 0)
                        _StatusBadge(
                          label: '${device.criticalCount} critical',
                          color: AppColors.dry,
                        ),
                      if (device.warningCount > 0) ...[
                        if (device.criticalCount > 0) const SizedBox(width: 4),
                        _StatusBadge(
                          label: '${device.warningCount} low',
                          color: AppColors.warning,
                        ),
                      ],
                    ],
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right,
                        color: Colors.grey[300], size: 20),
                  ],
                ),

                const SizedBox(height: 12),
                Divider(height: 1, color: Colors.grey[100]),
                const SizedBox(height: 8),
                ...slots.map((s) => _SensorRow(
                      sensor: s,
                      isOffline: isOffline,
                    )),
                const SizedBox(height: 8),
                Divider(height: 1, color: Colors.grey[100]),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.schedule, size: 12, color: Colors.grey[400]),
                    const SizedBox(width: 4),
                    Text(
                      isOffline
                          ? 'Offline'
                          : 'Updated ${device.lastSeenText}',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[400]),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SensorRow extends StatelessWidget {
  final SensorSlot sensor;
  final bool isOffline;

  const _SensorRow({required this.sensor, required this.isOffline});

  @override
  Widget build(BuildContext context) {
    // Empty slot — port wired but ESP hasn't reported yet
    if (!sensor.hasReading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey[200]!, width: 2),
              ),
              child: Icon(Icons.add, size: 18, color: Colors.grey[350]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sensor.portLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkText,
                    ),
                  ),
                  Text(
                    'No plant assigned',
                    style: TextStyle(fontSize: 11, color: Colors.grey[400]),
                  ),
                ],
              ),
            ),
            _StatusBadge(label: 'Empty', color: Colors.grey[400]!),
          ],
        ),
      );
    }

    final color = isOffline ? AppColors.muted : sensor.moistureColor;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  painter: MoistureRingPainter(
                    value: isOffline
                        ? 0.0
                        : (sensor.moisture / 100).clamp(0.0, 1.0),
                    color: color,
                  ),
                  size: const Size(48, 48),
                ),
                Text(
                  isOffline ? '—' : '${sensor.moisture}%',
                  style: TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w700, color: color),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sensor.displayName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (sensor.plantInfo?.species != null)
                  Text(
                    sensor.plantInfo!.species,
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                        fontStyle: FontStyle.italic),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                else
                  Text(
                    sensor.portLabel,
                    style:
                        TextStyle(fontSize: 11, color: Colors.grey[400]),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _StatusBadge(
                label: isOffline ? 'Offline' : sensor.moistureLabel,
                color: color,
              ),
              if (!isOffline && sensor.temperature > 0) ...[
                const SizedBox(height: 4),
                Text(
                  '${sensor.temperature}°C',
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.muted),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

// =============================================================================
// DEVICE DETAIL SCREEN - Lists sensor slots for one ESP32
// =============================================================================

class DeviceDetailScreen extends StatelessWidget {
  final PlantDevice device;

  const DeviceDetailScreen({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(device.displayName),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Rename device',
            onPressed: () => _showRenameDialog(context, device),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Request sensor update',
            onPressed: () async {
              if (kMockMode) {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Wake Request Sent'),
                    content: const Text(
                      'Your plants will be checked within the next 15 minutes.\n\n'
                      'If the device is resting, it will wake up on its next scheduled check.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
                return;
              }
              try {
                await FirebaseDatabase.instance
                    .ref('devices/${device.deviceId}/wakeRequest')
                    .set(true);
                if (context.mounted) {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Wake Request Sent'),
                      content: const Text(
                        'Your plants will be checked within the next 15 minutes.\n\n'
                        'If the device is resting, it will wake up on its next scheduled check.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Device',
            onPressed: () => _showDeleteConfirmation(context),
          ),
        ],
      ),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: PlantDataService.deviceStream(device.deviceId),
        initialData: kMockMode ? MockData.device(device.deviceId) : null,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Device not found'));
          }

          final liveDevice =
              PlantDevice.fromMap(device.deviceId, snapshot.data!);
          final slots = liveDevice.allSlots;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            children: [
              _DeviceStatusHeader(device: liveDevice),
              const SizedBox(height: 16),
              ...slots.map((s) => _SensorDetailCard(
                    deviceId: liveDevice.deviceId,
                    sensor: s,
                    isOffline: liveDevice.isOffline,
                    deviceLastSeen: liveDevice.lastSeen,
                  )),
            ],
          );
        },
      ),
    );
  }

  void _showRenameDialog(BuildContext context, PlantDevice d) {
    final controller = TextEditingController(text: d.name ?? d.deviceId);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Device'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Device name'),
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isEmpty) return;
              Navigator.of(ctx).pop();
              await FirebaseDatabase.instance
                  .ref('devices/${d.deviceId}/name')
                  .set(newName);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Device'),
        content: Text('Delete "${device.displayName}" and all its sensor data?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              Navigator.of(ctx).pop();
              if (kMockMode) {
                MockData.remove(device.deviceId);
                if (context.mounted) Navigator.of(context).pop();
                return;
              }
              try {
                await FirebaseDatabase.instance
                    .ref('devices/${device.deviceId}')
                    .remove();
                if (context.mounted) Navigator.of(context).pop();
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('Error: $e'),
                        backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _DeviceStatusHeader extends StatelessWidget {
  final PlantDevice device;
  const _DeviceStatusHeader({required this.device});

  @override
  Widget build(BuildContext context) {
    final lastSeenDiff = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(device.lastSeen));
    String lastSeenText;
    if (device.lastSeen == 0) {
      lastSeenText = 'Never';
    } else if (lastSeenDiff.inMinutes < 1) {
      lastSeenText = 'Just now';
    } else if (lastSeenDiff.inHours < 1) {
      lastSeenText = '${lastSeenDiff.inMinutes}m ago';
    } else if (lastSeenDiff.inDays < 1) {
      lastSeenText = '${lastSeenDiff.inHours}h ago';
    } else {
      lastSeenText = '${lastSeenDiff.inDays}d ago';
    }

    final statusColor = device.isOffline ? AppColors.muted : AppColors.good;
    final statusLabel = device.isOffline ? 'Offline' : 'Sleeping · $lastSeenText';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: device.isOffline ? Colors.grey[400] : AppColors.good,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
                Text(
                  'Last updated: $lastSeenText',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SensorDetailCard extends StatelessWidget {
  final String deviceId;
  final SensorSlot sensor;
  final bool isOffline;
  final int deviceLastSeen;

  const _SensorDetailCard({
    required this.deviceId,
    required this.sensor,
    required this.isOffline,
    required this.deviceLastSeen,
  });

  void _confirmRemovePlant(BuildContext context) {
    final plantName = sensor.plantInfo?.commonName ?? sensor.portLabel;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove plant?'),
        content: Text(
          'This will remove "$plantName" from ${sensor.portLabel} and free the slot. '
          'Sensor readings will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await FirebaseDatabase.instance
                  .ref('devices/$deviceId/sensors/${sensor.sensorId}/plantInfo')
                  .remove();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _navigateToDetail(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SensorDetailScreen(
          deviceId: deviceId,
          sensorId: sensor.sensorId,
          sensorName: sensor.hasReading ? sensor.displayName : sensor.portLabel,
          deviceLastSeen: deviceLastSeen,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Empty slot — ESP hasn't reported for this port yet
    if (!sensor.hasReading) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _navigateToDetail(context),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: Colors.grey[200]!, width: 2),
                      color: Colors.grey[50],
                    ),
                    child: Icon(Icons.add, size: 22, color: Colors.grey[350]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sensor.portLabel,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Plug in a sensor to get started',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[400]),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Set up',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.good,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(Icons.chevron_right,
                      color: Colors.grey[300], size: 18),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final color = isOffline ? AppColors.muted : sensor.moistureColor;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _navigateToDetail(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        painter: MoistureRingPainter(
                          value: isOffline
                              ? 0.0
                              : (sensor.moisture / 100).clamp(0.0, 1.0),
                          color: color,
                        ),
                        size: const Size(56, 56),
                      ),
                      Text(
                        isOffline ? '—' : '${sensor.moisture}%',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: color),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sensor.displayName,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.darkText)),
                      Text(
                        sensor.portLabel,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.muted),
                      ),
                      if (sensor.plantInfo?.species != null)
                        Text(sensor.plantInfo!.species,
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                                fontStyle: FontStyle.italic)),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isOffline ? 'Offline' : sensor.moistureLabel,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: color),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${sensor.temperature}°C',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted)),
                    const SizedBox(height: 4),
                    if (sensor.plantInfo != null)
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert,
                            color: Colors.grey[400], size: 18),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onSelected: (val) {
                          if (val == 'remove') _confirmRemovePlant(context);
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'remove',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline,
                                    size: 18, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Remove plant',
                                    style: TextStyle(color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      Icon(Icons.chevron_right,
                          color: Colors.grey[300], size: 18),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// SENSOR DETAIL SCREEN - Full detail view for one sensor/plant
// =============================================================================

class SensorDetailScreen extends StatefulWidget {
  final String deviceId;
  final String sensorId;
  final String sensorName;
  final int deviceLastSeen;

  const SensorDetailScreen({
    super.key,
    required this.deviceId,
    required this.sensorId,
    required this.sensorName,
    this.deviceLastSeen = 0,
  });

  @override
  State<SensorDetailScreen> createState() => _SensorDetailScreenState();
}

class _SensorDetailScreenState extends State<SensorDetailScreen> {
  StreamSubscription<DatabaseEvent>? _wateringSubscription;
  bool _isWatering = false;
  
  @override
  void initState() {
    super.initState();
    _setupWateringListener();
  }
  
  void _setupWateringListener() {
    if (kMockMode) return;
    try {
      _wateringSubscription = FirebaseDatabase.instance
          .ref('devices/${widget.deviceId}/sensors/${widget.sensorId}/watering')
          .onValue
          .listen(
            (DatabaseEvent event) {
              if (!mounted) return;
              bool isWateringNow = false;
              final v = event.snapshot.value;
              if (v is bool) isWateringNow = v;
              if (v is int) isWateringNow = v == 1;

              if (isWateringNow && !_isWatering) {
                _isWatering = true;
                _updateLastWateredTimestamp();
                _showWateringDialog();
              } else if (!isWateringNow && _isWatering) {
                _isWatering = false;
                if (mounted) {
                  try { Navigator.of(context).pop(); } catch (_) {}
                }
              }
            },
            onError: (error) {
              debugPrint('Watering listener error: $error');
            },
          );
    } catch (e) {
      debugPrint('Error setting up watering listener: $e');
    }
  }

  void _updateLastWateredTimestamp() async {
    if (kMockMode) {
      MockData.updateSensor(widget.deviceId, widget.sensorId, 'lastWatered',
          DateTime.now().millisecondsSinceEpoch);
      return;
    }
    try {
      await FirebaseDatabase.instance
          .ref('devices/${widget.deviceId}/sensors/${widget.sensorId}/lastWatered')
          .set(DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('Error updating lastWatered: $e');
    }
  }

  void _showWateringDialog() {
    if (!mounted) return;
    debugPrint('Showing watering dialog for: ${widget.sensorName}');
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WateringProgressDialog(
        plantName: widget.sensorName,
      ),
    ).then((_) {
      if (mounted) _isWatering = false;
    });
  }

  @override
  void dispose() {
    _wateringSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.sensorName),
      ),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: PlantDataService.sensorStream(widget.deviceId, widget.sensorId),
        initialData: kMockMode
            ? MockData.sensor(widget.deviceId, widget.sensorId)
            : null,
        builder: (context, AsyncSnapshot<Map<String, dynamic>?> snapshot) {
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

          if (!snapshot.hasData || snapshot.data == null) {
            final portNum =
                (int.tryParse(widget.sensorId.replaceFirst('s', '')) ?? 0) +
                    1;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
              child: Column(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey[200]!, width: 3),
                      color: Colors.grey[50],
                    ),
                    child: Icon(Icons.sensors_off,
                        size: 42, color: Colors.grey[350]),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Port $portNum — No readings yet',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkText,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'The sensor on this port hasn\'t reported yet.\n'
                    'The device checks in automatically (up to 30 min).\n\n'
                    'You can identify the plant now — the ESP will pick up\n'
                    'the thresholds on its next wake.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[500],
                        height: 1.5),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PlantIdentificationScreen(
                            deviceId: widget.deviceId,
                            sensorId: widget.sensorId,
                            currentDeviceName: 'Port $portNum',
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Identify Plant'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            );
          }

          final sensor =
              SensorSlot.fromMap(widget.sensorId, snapshot.data!);

          final moisture = sensor.moisture;
          final temperature = sensor.temperature;
          final plantInfo = sensor.plantInfo;
          final hasPlantInfo = plantInfo?.identified ?? false;
          final moistureColor = sensor.moistureColor;
          final moistureLabel = sensor.moistureLabel;

          String lastWateredText = 'Never';
          if (sensor.lastWatered != null && sensor.lastWatered! > 0) {
            final diff = DateTime.now().difference(
                DateTime.fromMillisecondsSinceEpoch(sensor.lastWatered!));
            if (diff.inMinutes < 1) {
              lastWateredText = 'Just now';
            } else if (diff.inHours < 1) {
              lastWateredText = '${diff.inMinutes}m ago';
            } else if (diff.inDays < 1) {
              lastWateredText = '${diff.inHours}h ago';
            } else if (diff.inDays < 7) {
              lastWateredText = '${diff.inDays}d ago';
            } else {
              final dt = DateTime.fromMillisecondsSinceEpoch(sensor.lastWatered!);
              lastWateredText = '${dt.month}/${dt.day}';
            }
          }

          // Build "last updated" text from device lastSeen
          final isOffline = widget.deviceLastSeen == 0 ||
              (DateTime.now().millisecondsSinceEpoch - widget.deviceLastSeen) >
                  25 * 60 * 1000;
          String lastUpdatedText = 'Unknown';
          if (widget.deviceLastSeen > 0) {
            final diff = DateTime.now().difference(
                DateTime.fromMillisecondsSinceEpoch(widget.deviceLastSeen));
            if (diff.inMinutes < 1) {
              lastUpdatedText = 'Just now';
            } else if (diff.inHours < 1) {
              lastUpdatedText = '${diff.inMinutes}m ago';
            } else {
              lastUpdatedText = '${diff.inHours}h ago';
            }
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Warning banner
                if (sensor.moistureState == MoistureState.warning) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.water_drop_outlined,
                            size: 16, color: AppColors.warning),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Getting dry — will need water soon',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Last updated row
                if (widget.deviceLastSeen > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Icon(Icons.schedule, size: 13, color: Colors.grey[400]),
                        const SizedBox(width: 4),
                        Text(
                          isOffline ? 'Last seen $lastUpdatedText' : 'Data from $lastUpdatedText · device sleeping',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[400]),
                        ),
                      ],
                    ),
                  ),

                // Hero moisture arc card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      vertical: 28, horizontal: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 180,
                        height: 180,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              painter: MoistureArcPainter(
                                value:
                                    (moisture / 100).clamp(0.0, 1.0),
                                color: moistureColor,
                              ),
                              size: const Size(180, 180),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$moisture%',
                                  style: TextStyle(
                                    fontSize: 44,
                                    fontWeight: FontWeight.w800,
                                    color: moistureColor,
                                  ),
                                ),
                                const Text(
                                  'Moisture',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color:
                              moistureColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          moistureLabel,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: moistureColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Stats row
                Row(
                  children: [
                    Expanded(
                      child: _buildStatTile(
                        icon: Icons.thermostat_outlined,
                        label: 'Temperature',
                        value: '$temperature°C',
                        iconColor: Colors.orange[400]!,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatTile(
                        icon: Icons.water_drop_outlined,
                        label: 'Last Watered',
                        value: lastWateredText,
                        iconColor: Colors.blue[400]!,
                      ),
                    ),
                  ],
                ),

                // Plant Care section
                if (hasPlantInfo) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Plant Care',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    plantInfo!.commonName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.darkText,
                                    ),
                                  ),
                                  if (plantInfo.species.isNotEmpty)
                                    Text(
                                      plantInfo.species,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      PlantIdentificationScreen(
                                    deviceId: widget.deviceId,
                                    sensorId: widget.sensorId,
                                    currentDeviceName: widget.sensorName,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 14),
                              label: const Text('Edit'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.forest,
                                textStyle: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.lightSage.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.water_drop_outlined,
                                  size: 15, color: AppColors.good),
                              const SizedBox(width: 8),
                              Text(
                                'Optimal: ${plantInfo.minMoistureThreshold}% – ${plantInfo.maxMoistureThreshold}%',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.forest,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (plantInfo.watering.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _buildCareRow(Icons.water_drop_outlined,
                              'Watering', plantInfo.watering),
                        ],
                        if (plantInfo.light.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _buildCareRow(Icons.wb_sunny_outlined, 'Light',
                              plantInfo.light),
                        ],
                        if (plantInfo.soil.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _buildCareRow(
                              Icons.grass_outlined, 'Soil', plantInfo.soil),
                        ],
                      ],
                    ),
                  ),
                ],

                // Auto-watering
                if (hasPlantInfo) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Automation',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.lightSage
                                .withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.water_outlined,
                              color: AppColors.good, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Auto-watering',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkText,
                                ),
                              ),
                              const Text(
                                'Device waters automatically when moisture is low',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: plantInfo?.autoWateringEnabled ?? false,
                          onChanged: (value) async {
                            if (kMockMode) {
                              MockData.updateNested(
                                  widget.deviceId,
                                  ['sensors', widget.sensorId, 'plantInfo', 'autoWateringEnabled'],
                                  value);
                              return;
                            }
                            try {
                              final plantInfoRef = FirebaseDatabase.instance
                                  .ref('devices/${widget.deviceId}/sensors/${widget.sensorId}/plantInfo');
                              await plantInfoRef.update({
                                'autoWateringEnabled': value,
                                'thresholdsVersion': DateTime.now().millisecondsSinceEpoch,
                              });
                              if (context.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(
                                  content: Text(value
                                      ? 'Auto-watering enabled'
                                      : 'Auto-watering disabled'),
                                  backgroundColor: value
                                      ? Colors.green
                                      : Colors.orange,
                                  duration:
                                      const Duration(seconds: 2),
                                ));
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: Colors.red,
                                ));
                              }
                            }
                          },
                          activeThumbColor: AppColors.good,
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 28),

                // Mark as watered button
                if (!hasPlantInfo ||
                    !(plantInfo?.autoWateringEnabled ?? false))
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        if (kMockMode) {
                          MockData.updateSensor(
                              widget.deviceId,
                              widget.sensorId,
                              'lastWatered',
                              DateTime.now().millisecondsSinceEpoch);
                        } else {
                          try {
                            await FirebaseDatabase.instance
                                .ref('devices/${widget.deviceId}/sensors/${widget.sensorId}/lastWatered')
                                .set(DateTime.now().millisecondsSinceEpoch);
                          } catch (e) {
                            debugPrint('Error updating lastWatered: $e');
                          }
                        }
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Watered! 💧'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                        _showTearDropConfetti(context);
                      },
                      icon: const Icon(Icons.water_drop_outlined),
                      label: const Text('Mark as Watered'),
                    ),
                  ),

                if (!hasPlantInfo) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PlantIdentificationScreen(
                            deviceId: widget.deviceId,
                            sensorId: widget.sensorId,
                            currentDeviceName: widget.sensorName,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Identify Plant'),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatTile({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.darkText,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildCareRow(IconData icon, String label, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: AppColors.muted),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.darkText,
                ),
              ),
            ],
          ),
        ),
      ],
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

  // Delete confirmation dialog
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

  List<String> _scannedNetworks = [];
  String? _selectedNetwork;
  bool _isScanning = false;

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
  static const String CHAR_UUID_SCAN = '00002a27-0000-1000-8000-00805f9b34fb';

  @override
  void dispose() {
    _ssidController.dispose();
    _passwordController.dispose();
    _deviceNameController.dispose();
    super.dispose();
  }

  Future<void> _scanNetworks() async {
    setState(() { _isScanning = true; _statusMessage = 'Connecting to scan networks...'; });
    try {
      await widget.device.connect(timeout: const Duration(seconds: 15), autoConnect: false);
      final services = await widget.device.discoverServices();
      BluetoothService? plantService;
      for (var s in services) {
        if (_matchesUuid(s.uuid.toString(), SERVICE_UUID)) { plantService = s; break; }
      }
      if (plantService != null) {
        for (var char in plantService.characteristics) {
          if (_matchesUuid(char.uuid.toString(), CHAR_UUID_SCAN)) {
            final data = await char.read();
            final raw = String.fromCharCodes(data).trim();
            if (raw.isNotEmpty) {
              setState(() {
                _scannedNetworks = raw.split('\n').where((s) => s.trim().isNotEmpty).toList();
              });
              if (mounted) _showNetworkPicker();
            }
            break;
          }
        }
      }
      await widget.device.disconnect();
    } catch (e) {
      _showError('Scan failed: $e');
    } finally {
      setState(() { _isScanning = false; _statusMessage = 'Ready to connect'; });
    }
  }

  void _showNetworkPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Select Network', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _scannedNetworks.length,
              itemBuilder: (_, i) => ListTile(
                leading: const Icon(Icons.wifi),
                title: Text(_scannedNetworks[i]),
                onTap: () {
                  setState(() {
                    _selectedNetwork = _scannedNetworks[i];
                    _ssidController.text = _scannedNetworks[i];
                  });
                  Navigator.pop(ctx);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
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
              'Your device has been configured!',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
            Text('Device: ${_deviceNameController.text}'),
            Text('Network: ${_selectedNetwork ?? _ssidController.text}'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 18, color: Colors.green[700]),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'The device will appear on the home screen once it '
                      'connects to WiFi (usually within a minute). '
                      'Tap each sensor port there to identify your plants.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Back to scan screen
              Navigator.of(context).pop(); // Back to home screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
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

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('WiFi Network', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: (_isScanning || _isConnecting || _isProvisioning) ? null : _scanNetworks,
                  icon: _isScanning
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.wifi_find, size: 18),
                  label: Text(_isScanning ? 'Scanning...' : 'Scan'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _ssidController,
              decoration: InputDecoration(
                hintText: _selectedNetwork != null ? _selectedNetwork! : 'Tap Scan or type network name',
                prefixIcon: const Icon(Icons.wifi),
                border: const OutlineInputBorder(),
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