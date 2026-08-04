// services/notification_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
// Don't import Material here to keep it pure Dart

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Send notification to specific user - without Color parameter
  Future<void> sendNotificationToUser({
    required String userId,
    required String title,
    required String message,
    required String type,
    required String icon,
    String? iconColor, // Changed to String? to accept color as hex string
  }) async {
    try {
      await _firestore.collection('notifications').add({
        'title': title,
        'message': message,
        'type': type,
        'icon': icon,
        'iconColor': iconColor, // Store as hex string
        'userId': userId,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
        'targetAudience': 'Specific User'
      });
      print('Notification sent to user: $userId');
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  // Send notification to all users - without Color parameter
  Future<void> sendNotificationToAll({
    required String title,
    required String message,
    required String type,
    required String icon,
    String? iconColor, // Changed to String? to accept color as hex string
  }) async {
    try {
      await _firestore.collection('notifications').add({
        'title': title,
        'message': message,
        'type': type,
        'icon': icon,
        'iconColor': iconColor, // Store as hex string
        'userId': 'all',
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
        'targetAudience': 'Everyone'
      });
      print('Broadcast notification sent to all users');
    } catch (e) {
      print('Error sending broadcast notification: $e');
    }
  }

  // Overloaded method for convenience (if you're calling from Flutter with Color)
  // This method should be in a separate file or use conditional import
  // For now, we'll keep it commented out
  /*
  Future<void> sendNotificationToUserWithColor({
    required String userId,
    required String title,
    required String message,
    required String type,
    required String icon,
    required Color iconColor,
  }) async {
    return sendNotificationToUser(
      userId: userId,
      title: title,
      message: message,
      type: type,
      icon: icon,
      iconColor: iconColor.value.toRadixString(16), // Convert Color to hex string
    );
  }
  */

  // Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
      });
      print('Notification marked as read: $notificationId');
    } catch (e) {
      print('Error marking notification as read: $e');
    }
  }

  // Get unread count for current user
  Future<int> getUnreadCount() async {
    try {
      String? userId = _auth.currentUser?.uid;
      if (userId == null) return 0;

      QuerySnapshot snapshot = await _firestore
          .collection('notifications')
          .where('userId', whereIn: [userId, 'all'])
          .where('isRead', isEqualTo: false)
          .get();

      return snapshot.size;
    } catch (e) {
      print('Error getting unread count: $e');
      return 0;
    }
  }

  // Get all notifications for current user
  Stream<QuerySnapshot> getNotificationsStream() {
    String? userId = _auth.currentUser?.uid;
    
    return _firestore
        .collection('notifications')
        .where('userId', whereIn: [userId ?? '', 'all'])
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Delete a specific notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();
      print('Notification deleted: $notificationId');
    } catch (e) {
      print('Error deleting notification: $e');
    }
  }

  // Mark all notifications as read for current user
  Future<void> markAllAsRead() async {
    try {
      String? userId = _auth.currentUser?.uid;
      
      QuerySnapshot unreadNotifications = await _firestore
          .collection('notifications')
          .where('userId', whereIn: [userId ?? '', 'all'])
          .where('isRead', isEqualTo: false)
          .get();

      WriteBatch batch = _firestore.batch();
      for (var doc in unreadNotifications.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
      
      print('Marked ${unreadNotifications.size} notifications as read');
    } catch (e) {
      print('Error marking all as read: $e');
    }
  }

  // Delete old notifications (older than 30 days)
  Future<void> deleteOldNotifications() async {
    try {
      DateTime thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      
      QuerySnapshot oldNotifications = await _firestore
          .collection('notifications')
          .where('createdAt', isLessThan: thirtyDaysAgo)
          .get();

      WriteBatch batch = _firestore.batch();
      for (var doc in oldNotifications.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      
      print('Deleted ${oldNotifications.size} old notifications');
    } catch (e) {
      print('Error deleting old notifications: $e');
    }
  }

  // Get notification statistics for admin
  Future<Map<String, dynamic>> getNotificationStats() async {
    try {
      QuerySnapshot allNotifications = await _firestore
          .collection('notifications')
          .get();

      int total = allNotifications.size;
      int unread = allNotifications.docs.where((doc) => doc['isRead'] == false).length;
      
      // Count by type
      int emergency = allNotifications.docs.where((doc) => doc['type'] == 'emergency').length;
      int success = allNotifications.docs.where((doc) => doc['type'] == 'success').length;
      int warning = allNotifications.docs.where((doc) => doc['type'] == 'warning').length;
      int info = allNotifications.docs.where((doc) => doc['type'] == 'info').length;

      return {
        'total': total,
        'unread': unread,
        'byType': {
          'emergency': emergency,
          'success': success,
          'warning': warning,
          'info': info,
        }
      };
    } catch (e) {
      print('Error getting notification stats: $e');
      return {};
    }
  }
}