// models/notification_model.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Add this import

enum NotificationType {
  emergency,
  success,
  warning,
  info
}

class AppNotification {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final String? userId;
  final String? targetAudience;
  final String? iconName;
  final Color? iconColor;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    required this.isRead,
    this.userId,
    this.targetAudience,
    this.iconName,
    this.iconColor,
  });

  // Factory constructor to create from Firestore document
  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Parse notification type
    NotificationType notificationType = NotificationType.info;
    final typeStr = data['type'] as String?;
    if (typeStr != null) {
      switch (typeStr) {
        case 'emergency':
          notificationType = NotificationType.emergency;
          break;
        case 'success':
          notificationType = NotificationType.success;
          break;
        case 'warning':
          notificationType = NotificationType.warning;
          break;
        case 'info':
          notificationType = NotificationType.info;
          break;
      }
    }

    // Parse createdAt timestamp
    DateTime createdAt;
    if (data['createdAt'] is Timestamp) {
      createdAt = (data['createdAt'] as Timestamp).toDate();
    } else if (data['createdAt'] is DateTime) {
      createdAt = data['createdAt'] as DateTime;
    } else {
      createdAt = DateTime.now(); // Fallback
    }

    // Parse icon color from hex string
    Color? iconColor;
    if (data['iconColor'] != null) {
      try {
        final colorHex = data['iconColor'] as String;
        // Handle hex string with or without alpha
        if (colorHex.length == 6) {
          iconColor = Color(int.parse('FF$colorHex', radix: 16));
        } else if (colorHex.length == 8) {
          iconColor = Color(int.parse(colorHex, radix: 16));
        }
      } catch (e) {
        print('Error parsing icon color: $e');
      }
    }

    return AppNotification(
      id: doc.id,
      title: data['title'] as String? ?? 'Notification',
      message: data['message'] as String? ?? '',
      type: notificationType,
      createdAt: createdAt,
      isRead: data['isRead'] as bool? ?? false,
      userId: data['userId'] as String?,
      targetAudience: data['targetAudience'] as String?,
      iconName: data['icon'] as String?,
      iconColor: iconColor,
    );
  }

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'message': message,
      'type': type.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'isRead': isRead,
      'userId': userId,
      'targetAudience': targetAudience,
      'icon': iconName,
      'iconColor': iconColor?.value.toRadixString(16).padLeft(8, '0'),
    };
  }

  // Get time ago string
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours} hr ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    }
  }

  // Get icon based on notification type or iconName
  IconData get icon {
    if (iconName != null) {
      switch (iconName) {
        case 'emergency':
          return Icons.emergency;
        case 'check_circle':
          return Icons.check_circle;
        case 'warning':
          return Icons.warning;
        case 'info':
          return Icons.info;
        case 'contact_phone':
          return Icons.contact_phone;
        case 'build':
          return Icons.build;
        case 'new_releases':
          return Icons.new_releases;
      }
    }
    
    // Fallback to type-based icon
    switch (type) {
      case NotificationType.emergency:
        return Icons.emergency;
      case NotificationType.success:
        return Icons.check_circle;
      case NotificationType.warning:
        return Icons.warning;
      case NotificationType.info:
        return Icons.info;
    }
  }

  // Get color for the notification
  Color get notificationColor {
    if (iconColor != null) return iconColor!;
    
    switch (type) {
      case NotificationType.emergency:
        return Colors.red;
      case NotificationType.success:
        return Colors.green;
      case NotificationType.warning:
        return Colors.orange;
      case NotificationType.info:
        return Colors.blue;
    }
  }

  // Get background color (lighter version)
  Color get backgroundColor {
    return notificationColor.withOpacity(0.1);
  }

  // Get text color for the notification
  Color get textColor {
    switch (type) {
      case NotificationType.emergency:
        return Colors.red.shade700;
      case NotificationType.success:
        return Colors.green.shade700;
      case NotificationType.warning:
        return Colors.orange.shade700;
      case NotificationType.info:
        return Colors.blue.shade700;
    }
  }

  // Check if notification is for specific user (not broadcast)
  bool get isPersonal {
    return userId != null && userId != 'all';
  }

  // Get notification title with emoji (optional)
  String get titleWithEmoji {
    switch (type) {
      case NotificationType.emergency:
        return '🚨 $title';
      case NotificationType.success:
        return '✅ $title';
      case NotificationType.warning:
        return '⚠️ $title';
      case NotificationType.info:
        return 'ℹ️ $title';
    }
  }

  @override
  String toString() {
    return 'AppNotification(id: $id, title: $title, type: $type, isRead: $isRead)';
  }
}

// Extension methods for List<AppNotification>
extension NotificationListExtension on List<AppNotification> {
  // Get unread notifications
  List<AppNotification> get unread => where((n) => !n.isRead).toList();
  
  // Get read notifications
  List<AppNotification> get read => where((n) => n.isRead).toList();
  
  // Get notifications by type
  List<AppNotification> byType(NotificationType type) {
    return where((n) => n.type == type).toList();
  }
  
  // Get personal notifications (not broadcast)
  List<AppNotification> get personal => where((n) => n.isPersonal).toList();
  
  // Get broadcast notifications
  List<AppNotification> get broadcast => where((n) => !n.isPersonal).toList();
  
  // Sort by date (newest first)
  List<AppNotification> get sortedByDate {
    return List.from(this)..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
  
  // Group notifications by date
  Map<String, List<AppNotification>> groupByDate() {
    final map = <String, List<AppNotification>>{};
    for (var notification in this) {
      final dateKey = '${notification.createdAt.year}-${notification.createdAt.month}-${notification.createdAt.day}';
      if (!map.containsKey(dateKey)) {
        map[dateKey] = [];
      }
      map[dateKey]!.add(notification);
    }
    return map;
  }
}

// Helper class for creating test notifications
class NotificationHelper {
  static AppNotification createTestNotification({
    String? id,
    String? title,
    String? message,
    NotificationType? type,
    bool isRead = false,
  }) {
    return AppNotification(
      id: id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: title ?? 'Test Notification',
      message: message ?? 'This is a test notification',
      type: type ?? NotificationType.info,
      createdAt: DateTime.now(),
      isRead: isRead,
    );
  }

  static List<AppNotification> createTestNotifications(int count) {
    final types = NotificationType.values;
    return List.generate(count, (index) {
      return createTestNotification(
        id: 'test_$index',
        title: 'Notification $index',
        message: 'This is test notification number $index',
        type: types[index % types.length],
        isRead: index % 3 == 0, // Every 3rd notification is read
      );
    });
  }
}