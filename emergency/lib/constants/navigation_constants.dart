// constants/navigation_constants.dart
import 'package:flutter/material.dart';
import 'package:emergency_app/screens/home_screen.dart';
import 'package:emergency_app/screens/nearby_services_screen.dart';
import 'package:emergency_app/screens/notification_screen.dart';
import 'package:emergency_app/screens/profile_screen.dart';

class NavigationConstants {
  // Updated screens list - replaced HistoryScreen with NotificationScreen
  static const List<Widget> screens = [
    HomeScreen(),
    NearbyServicesScreen(),
    NotificationScreen(), // Changed from HistoryScreen to NotificationScreen
    ProfileScreen(),
  ];

  // Updated titles
  static const List<String> screenTitles = [
    'Home',
    'Nearby Services',
    'Notifications', // Changed from 'History' to 'Notifications'
    'Profile',
  ];

  // Updated icons for notifications
  static const List<IconData> screenIcons = [
    Icons.home_outlined,
    Icons.place_outlined,
    Icons.notifications_outlined, // Changed from history to notifications
    Icons.person_outlined,
  ];

  // Updated selected icons for notifications
  static const List<IconData> screenSelectedIcons = [
    Icons.home,
    Icons.place,
    Icons.notifications, // Changed from history to notifications
    Icons.person,
  ];

  // Optional: Add helper methods
  static String getTitle(int index) {
    if (index >= 0 && index < screenTitles.length) {
      return screenTitles[index];
    }
    return '';
  }

  static IconData getIcon(int index, {bool isSelected = false}) {
    if (index >= 0 && index < screenIcons.length) {
      return isSelected ? screenSelectedIcons[index] : screenIcons[index];
    }
    return Icons.error;
  }
}