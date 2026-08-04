// utils/notification_helper.dart
import 'package:flutter/material.dart';
import 'package:emergency_app/services/notification_service.dart';

class NotificationHelper {
  static final NotificationService _service = NotificationService();

  // Send notification with Color parameter (Flutter-specific)
  static Future<void> sendNotificationToUserWithColor({
    required String userId,
    required String title,
    required String message,
    required String type,
    required String icon,
    required Color iconColor,
  }) async {
    // Convert Color to hex string
    String colorHex = iconColor.value.toRadixString(16).padLeft(8, '0');
    
    await _service.sendNotificationToUser(
      userId: userId,
      title: title,
      message: message,
      type: type,
      icon: icon,
      iconColor: colorHex,
    );
  }

  // Send broadcast notification with Color parameter
  static Future<void> sendNotificationToAllWithColor({
    required String title,
    required String message,
    required String type,
    required String icon,
    required Color iconColor,
  }) async {
    String colorHex = iconColor.value.toRadixString(16).padLeft(8, '0');
    
    await _service.sendNotificationToAll(
      title: title,
      message: message,
      type: type,
      icon: icon,
      iconColor: colorHex,
    );
  }

  // Helper to parse color from hex string
  static Color parseColor(String? colorHex) {
    if (colorHex == null || colorHex.isEmpty) {
      return Colors.blue;
    }
    try {
      return Color(int.parse(colorHex, radix: 16));
    } catch (e) {
      return Colors.blue;
    }
  }
}