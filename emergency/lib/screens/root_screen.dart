// screens/root_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:emergency_app/widgets/floating_sos_button.dart';
import 'package:emergency_app/screens/home_screen.dart';
import 'package:emergency_app/screens/nearby_services_screen.dart';
import 'package:emergency_app/screens/notification_screen.dart';
import 'package:emergency_app/screens/profile_screen.dart';
import 'package:emergency_app/providers/auth_provider.dart';
import 'package:emergency_app/utils/haptics.dart';

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  late PageController _pageController;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Updated screens list - replaced HistoryScreen with NotificationScreen
  final List<Widget> _screens = const [
    HomeScreen(),
    NearbyServicesScreen(),
    NotificationScreen(), // Changed from HistoryScreen to NotificationScreen
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // Navigation methods that can be called from anywhere
  void navigateToHome() {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      _pageController.jumpToPage(0);
    }
  }

  void navigateToNearby() {
    if (_currentIndex != 1) {
      setState(() => _currentIndex = 1);
      _pageController.jumpToPage(1);
    }
  }

  void navigateToNotifications() { // Renamed from navigateToHistory
    if (_currentIndex != 2) {
      setState(() => _currentIndex = 2);
      _pageController.jumpToPage(2);
    }
  }

  void navigateToProfile() {
    if (_currentIndex != 3) {
      setState(() => _currentIndex = 3);
      _pageController.jumpToPage(3);
    }
  }

  // Optional: Keep the old method name for backward compatibility
  void navigateToHistory() {
    navigateToNotifications();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        return Scaffold(
          body: Stack(
            children: [
              // Page View for smooth transitions
              PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                physics: const NeverScrollableScrollPhysics(),
                children: _screens,
              ),
              
              // SOS Button with animation
              Positioned(
                bottom: 24,
                right: 20,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: ScaleTransition(
                    scale: _fadeAnimation,
                    child: FloatingSOSButton(
                      onPressed: () {
                        Haptics.heavy();
                        Navigator.pushNamed(context, '/app/sos');
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          // No bottomNavigationBar
        );
      },
    );
  }

  // Expose navigation methods to child screens
  static _RootScreenState? of(BuildContext context) {
    return context.findAncestorStateOfType<_RootScreenState>();
  }
}