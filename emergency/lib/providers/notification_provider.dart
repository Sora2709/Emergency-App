// providers/notification_provider.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:emergency_app/models/notification_model.dart';

class NotificationProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  List<AppNotification> _notifications = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription<QuerySnapshot>? _notificationSubscription;

  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get error => _error;

  int get unreadCount {
    return _notifications.where((n) => !n.isRead).length;
  }

  NotificationProvider() {
    _initNotificationListener();
    
    // ស្តាប់ការផ្លាស់ប្តូររបស់ User
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        _initNotificationListener();
      } else {
        _notifications.clear();
        _notificationSubscription?.cancel();
        notifyListeners();
      }
    });
  }

  void _initNotificationListener() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    // Cancel existing subscription
    _notificationSubscription?.cancel();

    // Set up real-time listener
    _notificationSubscription = _firestore
        .collection('notifications')
        .where('userId', whereIn: [userId, 'all'])
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
          final notifications = snapshot.docs.map((doc) {
            return AppNotification.fromFirestore(doc);
          }).toList();
          
          _notifications = notifications;
          notifyListeners(); // នេះនឹងធ្វើឲ្យ Consumer ទាំងអស់ Update
        }, onError: (error) {
          print('Error listening to notifications: $error');
          _error = error.toString();
          notifyListeners();
        });
  }

  // Refresh when user changes
  void refreshForUser(String? userId) {
    _initNotificationListener();
  }

  // Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
      });
      // Listener will update automatically
    } catch (e) {
      print('Error marking as read: $e');
    }
  }

  // Mark all as read
  Future<void> markAllAsRead() async {
    try {
      final batch = _firestore.batch();
      final unread = _notifications.where((n) => !n.isRead);
      
      for (var notification in unread) {
        batch.update(
          _firestore.collection('notifications').doc(notification.id),
          {'isRead': true}
        );
      }
      
      await batch.commit();
      // Listener will update automatically
    } catch (e) {
      print('Error marking all as read: $e');
    }
  }

  // Delete notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();
      // Listener will update automatically
    } catch (e) {
      print('Error deleting notification: $e');
    }
  }

  // Clear all notifications
  Future<void> clearAll() async {
    try {
      final batch = _firestore.batch();
      
      for (var notification in _notifications) {
        batch.delete(_firestore.collection('notifications').doc(notification.id));
      }
      
      await batch.commit();
      // Listener will update automatically
    } catch (e) {
      print('Error clearing notifications: $e');
    }
  }

  // Load notifications manually (optional)
  Future<void> loadNotifications() async {
    _isLoading = true;
    notifyListeners();

    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final snapshot = await _firestore
          .collection('notifications')
          .where('userId', whereIn: [userId, 'all'])
          .orderBy('createdAt', descending: true)
          .get();

      _notifications = snapshot.docs.map((doc) {
        return AppNotification.fromFirestore(doc);
      }).toList();

      _isLoading = false;
      _error = null;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    super.dispose();
  }
}