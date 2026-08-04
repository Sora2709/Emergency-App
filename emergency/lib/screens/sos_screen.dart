// screens/sos_screen.dart
import 'package:flutter/material.dart';
import 'package:emergency_app/services/sos_service.dart';
import 'package:emergency_app/utils/haptics.dart';
import 'package:emergency_app/widgets/nav.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';

class SOSScreen extends StatefulWidget {
  const SOSScreen({super.key});

  @override
  State<SOSScreen> createState() => _SOSScreenState();
}

class _SOSScreenState extends State<SOSScreen> with SingleTickerProviderStateMixin {
  final SOSService _sosService = SOSService();
  bool _isSending = false;
  bool _isSent = false;
  bool _hasAttemptedSend = false;
  bool _isCancelled = false;
  String? _alertId;
  String? _errorMessage;
  
  // Animation controllers
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Timer for auto-navigation
  Timer? _autoCloseTimer;
  
  // Timer for countdown before sending
  Timer? _countdownTimer;
  int _countdown = 3;

  // Cancel token to abort the operation
  bool _cancelRequested = false;

  bool _sendStarted = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );
    
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_cancelRequested || _isCancelled) {
        timer.cancel();
        return;
      }
      
      setState(() {
        if (_countdown > 1) {
          _countdown--;
        } else {
          timer.cancel();
          _sendStarted = true;
          _sendSOS();
        }
      });
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _autoCloseTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _cancelSOS() {
    _cancelRequested = true;
    _countdownTimer?.cancel();
    _autoCloseTimer?.cancel();
    
    setState(() {
      _isCancelled = true;
      _isSending = false;
    });
    
    Haptics.light();
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('SOS cancelled'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 1),
      ),
    );
    
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  Future<void> _sendSOS() async {
    if (_isSending || _isSent || _isCancelled || _cancelRequested) {
      return;
    }

    setState(() {
      _isSending = true;
      _errorMessage = null;
    });

    Haptics.heavy();

    try {
      if (_cancelRequested) return;

      await Future.delayed(const Duration(milliseconds: 500));
      
      if (_cancelRequested) return;

      final result = await _sosService.sendSOSAlert();
      
      if (_cancelRequested || !mounted) return;
      
      if (result['success']) {
        setState(() {
          _isSent = true;
          _alertId = result['alertId'];
          _isSending = false;
        });
        
        Haptics.success();
        
        _autoCloseTimer = Timer(const Duration(seconds: 5), () {
          if (mounted && !_cancelRequested) {
            Navigator.pop(context);
          }
        });
      } else {
        setState(() {
          _errorMessage = result['message'];
          _isSending = false;
        });
      }
    } catch (e) {
      if (_cancelRequested || !mounted) return;
      
      setState(() {
        _errorMessage = e.toString();
        _isSending = false;
      });
    }
  }

  void _callEmergency() async {
    final Uri phoneUri = Uri(scheme: 'tel', path: '117');
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    }
  }

  void _retrySOS() {
    if (_isCancelled) {
      setState(() {
        _isCancelled = false;
        _hasAttemptedSend = false;
        _cancelRequested = false;
        _errorMessage = null;
        _countdown = 3;
        _sendStarted = false;
      });
      _startCountdown();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFF5F5F5),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: _cancelSOS,
                      icon: const Icon(Icons.arrow_back),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'SOS Emergency',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E2A38),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _isSent
                  ? _buildSuccessView()
                  : _isSending
                      ? _buildSendingView()
                      : _errorMessage != null
                          ? _buildErrorView()
                          : _buildCountdownView(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppNavigationBar(
        currentIndex: 0,
        onTap: null,
      ),
    );
  }

  Widget _buildCountdownView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ScaleTransition(
            scale: _pulseAnimation,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE53935).withOpacity(0.5),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  '$_countdown',
                  style: const TextStyle(
                    fontSize: 80,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 30),
          
          const Text(
            'SOS will be sent in...',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2A38),
            ),
          ),
          
          const SizedBox(height: 10),
          
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$_countdown seconds remaining',
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
          ),
          
          const SizedBox(height: 40),
          
          SizedBox(
            width: 240,
            height: 56,
            child: ElevatedButton(
              onPressed: _cancelSOS,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFFE53935),
                side: const BorderSide(color: Color(0xFFE53935), width: 3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                elevation: 5,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cancel, size: 28),
                  SizedBox(width: 10),
                  Text(
                    'CANCEL SOS',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSendingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder(
            tween: Tween<double>(begin: 0.8, end: 1.2),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeInOut,
            builder: (context, double value, child) {
              return Transform.scale(
                scale: value,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFE53935).withOpacity(0.3),
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 60,
                      height: 60,
                      child: CircularProgressIndicator(
                        color: Color(0xFFE53935),
                        strokeWidth: 6,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          
          const SizedBox(height: 40),
          
          const Text(
            'Sending SOS Alert...',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2A38),
            ),
          ),
          
          const SizedBox(height: 16),
          
          const Text(
            'Please wait while we send your location to emergency responders.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
          
          const SizedBox(height: 40),
          
          SizedBox(
            width: 240,
            height: 56,
            child: ElevatedButton(
              onPressed: _cancelSOS,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFFE53935),
                side: const BorderSide(color: Color(0xFFE53935), width: 3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                elevation: 5,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cancel, size: 28),
                  SizedBox(width: 10),
                  Text(
                    'CANCEL SOS',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline,
                color: Colors.white,
                size: 60,
              ),
            ),
            
            const SizedBox(height: 30),
            
            const Text(
              'Failed to Send SOS',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E2A38),
              ),
            ),
            
            const SizedBox(height: 16),
            
            Text(
              _errorMessage ?? 'An unknown error occurred',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            
            const SizedBox(height: 30),
            
            SizedBox(
              width: 240,
              height: 48,
              child: ElevatedButton(
                onPressed: _retrySOS,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE53935),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'Try Again',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
            
            const SizedBox(height: 12),
            
            SizedBox(
              width: 240,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _callEmergency,
                icon: const Icon(Icons.phone, color: Color(0xFFE53935)),
                label: const Text(
                  'Call 117',
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFFE53935),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE53935)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 12),
            
            SizedBox(
              width: 240,
              height: 48,
              child: ElevatedButton(
                onPressed: _cancelSOS,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFFE53935),
                  side: const BorderSide(color: Color(0xFFE53935), width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cancel, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'CANCEL SOS',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 800),
            curve: Curves.elasticOut,
            builder: (context, double value, child) {
              return Transform.scale(
                scale: value,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 80,
                  ),
                ),
              );
            },
          ),
          
          const SizedBox(height: 40),
          
          const Text(
            'SOS Alert Sent!',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2A38),
            ),
          ),
          
          const SizedBox(height: 16),
          
          const Text(
            'Emergency responders have been notified of your location. Help is on the way.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
          
          const SizedBox(height: 24),
          
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const Text(
                  'Alert ID:',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _alertId ?? '',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 40),
          
          const Text(
            'This screen will close automatically in 5 seconds...',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}