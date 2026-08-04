import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:math' as math;

class MapTrackingScreen extends StatefulWidget {
  const MapTrackingScreen({super.key});

  @override
  State<MapTrackingScreen> createState() => _MapTrackingScreenState();
}

class _MapTrackingScreenState extends State<MapTrackingScreen> {
  Position? _userPosition;
  Position? _responderPosition;

  @override
  void initState() {
    super.initState();
    _initLocation();
    _simulateResponderMovement();
  }

  Future<void> _initLocation() async {
    try {
      _userPosition = await Geolocator.getCurrentPosition();
      setState(() {});
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  void _simulateResponderMovement() {
    // Simulate responder moving towards user
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 2));
      if (mounted && _userPosition != null) {
        setState(() {
          if (_responderPosition == null) {
            _responderPosition = Position(
              latitude: _userPosition!.latitude - 0.01,
              longitude: _userPosition!.longitude - 0.01,
              timestamp: DateTime.now(),
              accuracy: 0,
              altitude: 0,
              heading: 0,
              speed: 0,
              speedAccuracy: 0,
              altitudeAccuracy: 0,
              headingAccuracy: 0,
            );
          } else {
            // Move responder closer to user
            _responderPosition = Position(
              latitude: _responderPosition!.latitude +
                  (_userPosition!.latitude - _responderPosition!.latitude) * 0.1,
              longitude: _responderPosition!.longitude +
                  (_userPosition!.longitude - _responderPosition!.longitude) * 0.1,
              timestamp: DateTime.now(),
              accuracy: 0,
              altitude: 0,
              heading: 0,
              speed: 0,
              speedAccuracy: 0,
              altitudeAccuracy: 0,
              headingAccuracy: 0,
            );
          }
        });
      }
      return mounted;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFF5F5F5),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Tracking',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2A38),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Real-time location',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Map (simulated)
            Expanded(
              child: Container(
                color: const Color(0xFFE3F2FD),
                child: Stack(
                  children: [
                    // Grid overlay
                    CustomPaint(
                      size: Size.infinite,
                      painter: GridPainter(),
                    ),

                    // User marker
                    if (_userPosition != null)
                      Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Pulse animation
                            TweenAnimationBuilder(
                              tween: Tween<double>(begin: 1.0, end: 1.5),
                              duration: const Duration(seconds: 1),
                              curve: Curves.easeOut,
                              onEnd: () {},
                              builder: (context, double value, child) {
                                return Container(
                                  width: 100 * value,
                                  height: 100 * value,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.blue.withOpacity(0.2 - (value - 1) * 0.4),
                                  ),
                                );
                              },
                            ),
                            // User dot
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.blue,
                                border: Border.all(color: Colors.white, width: 3),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.person,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                            // Label
                            const Positioned(
                              bottom: -25,
                              child: Material(
                                elevation: 2,
                                borderRadius: BorderRadius.all(Radius.circular(20)),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  child: Text(
                                    'You',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Responder marker
                    if (_responderPosition != null && _userPosition != null)
                      Positioned(
                        left: MediaQuery.of(context).size.width * 0.3,
                        top: MediaQuery.of(context).size.height * 0.2,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Pulse animation
                            TweenAnimationBuilder(
                              tween: Tween<double>(begin: 1.0, end: 1.5),
                              duration: const Duration(seconds: 1),
                              curve: Curves.easeOut,
                              onEnd: () {},
                              builder: (context, double value, child) {
                                return Container(
                                  width: 100 * value,
                                  height: 100 * value,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.red.withOpacity(0.2 - (value - 1) * 0.4),
                                  ),
                                );
                              },
                            ),
                            // Responder marker
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.red,
                                border: Border.all(color: Colors.white, width: 3),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.directions_car,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                            // Label
                            const Positioned(
                              bottom: -25,
                              child: Material(
                                elevation: 2,
                                borderRadius: BorderRadius.all(Radius.circular(20)),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  child: Text(
                                    'Responder',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Route line (simulated) - FIXED: Using CustomPaint with dashed line logic
                    CustomPaint(
                      size: Size.infinite,
                      painter: DashedLinePainter(
                        start: Offset(MediaQuery.of(context).size.width / 2, 
                                     MediaQuery.of(context).size.height * 0.5),
                        end: Offset(MediaQuery.of(context).size.width * 0.3, 
                                   MediaQuery.of(context).size.height * 0.2),
                      ),
                    ),

                    // Location info card
                    Positioned(
                      top: 20,
                      left: 20,
                      right: 20,
                      child: Material(
                        elevation: 4,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFFEBEE),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.location_on,
                                  color: Color(0xFFE53935),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Your Location',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _userPosition != null
                                          ? '${_userPosition!.latitude.toStringAsFixed(4)}, ${_userPosition!.longitude.toStringAsFixed(4)}'
                                          : 'Getting location...',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom info panel
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, -5),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFEBEE),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.directions_car,
                          color: Color(0xFFE53935),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ambulance Unit #247',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E2A38),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'On the way to your location',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.access_time, color: Color(0xFFE53935)),
                              SizedBox(height: 8),
                              Text(
                                '4 mins',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E2A38),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'ETA',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.location_on, color: Color(0xFFE53935)),
                              SizedBox(height: 8),
                              Text(
                                '2.1 km',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E2A38),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Distance',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        // Call responder
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE53935),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Call Responder'),
                    ),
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

// Custom painter for grid lines
class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.withOpacity(0.2)
      ..strokeWidth = 1;

    final cellWidth = size.width / 10;
    final cellHeight = size.height / 10;

    for (int i = 0; i <= 10; i++) {
      // Vertical lines
      canvas.drawLine(
        Offset(i * cellWidth, 0),
        Offset(i * cellWidth, size.height),
        paint,
      );
      
      // Horizontal lines
      canvas.drawLine(
        Offset(0, i * cellHeight),
        Offset(size.width, i * cellHeight),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// FIXED: Custom painter for dashed line without using PathEffect
class DashedLinePainter extends CustomPainter {
  final Offset start;
  final Offset end;

  DashedLinePainter({required this.start, required this.end});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE53935).withOpacity(0.5)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    // Draw dashed line manually
    const dashWidth = 8.0;
    const dashSpace = 4.0;
    double distance = (end - start).distance;
    double currentDistance = 0.0;

    while (currentDistance < distance) {
      final startX = start.dx + ((end.dx - start.dx) * (currentDistance / distance));
      final startY = start.dy + ((end.dy - start.dy) * (currentDistance / distance));
      
      final endDistance = currentDistance + dashWidth;
      if (endDistance > distance) {
        // Last dash
        final endX = start.dx + ((end.dx - start.dx) * (distance / distance));
        final endY = start.dy + ((end.dy - start.dy) * (distance / distance));
        canvas.drawLine(Offset(startX, startY), Offset(endX, endY), paint);
        break;
      } else {
        final endX = start.dx + ((end.dx - start.dx) * (endDistance / distance));
        final endY = start.dy + ((end.dy - start.dy) * (endDistance / distance));
        canvas.drawLine(Offset(startX, startY), Offset(endX, endY), paint);
      }
      
      currentDistance += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant DashedLinePainter oldDelegate) {
    return oldDelegate.start != start || oldDelegate.end != end;
  }
}