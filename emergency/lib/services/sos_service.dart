// services/sos_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class SOSService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Send SOS alert with current location
  Future<Map<String, dynamic>> sendSOSAlert() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return {
          'success': false,
          'message': 'User not logged in',
        };
      }

      // Get current location
      final locationResult = await _getCurrentLocation();
      
      if (!locationResult['success']) {
        return locationResult;
      }

      // Get user data
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data() ?? {};

      // Create SOS alert with all necessary data
      final sosData = {
        'userId': user.uid,
        'userName': userData['name'] ?? user.displayName ?? 'Unknown User',
        'userEmail': user.email ?? 'No email',
        'userPhone': userData['phone'] ?? user.phoneNumber ?? 'No phone',
        'timestamp': FieldValue.serverTimestamp(),
        'createdAt': DateTime.now().toIso8601String(), // For debugging
        'location': {
          'latitude': locationResult['latitude'],
          'longitude': locationResult['longitude'],
          'address': locationResult['address'],
        },
        'status': 'active', // active, responding, resolved
        'responders': [],
        'notes': '',
        'priority': 'high',
        'isRead': false, // For admin notification
      };

      print('Sending SOS data: $sosData'); // Debug log

      // Save to Firestore
      final docRef = await _firestore.collection('sos_alerts').add(sosData);
      
      // Create emergency notification for admins
      await _createAdminNotification(docRef.id, userData, locationResult['address']);

      return {
        'success': true,
        'alertId': docRef.id,
        'message': 'SOS alert sent successfully',
      };
    } catch (e) {
      print('Error sending SOS: $e');
      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  // Create notification for admins
  Future<void> _createAdminNotification(String alertId, Map<String, dynamic> userData, String address) async {
    try {
      final notificationData = {
        'title': '🚨 SOS EMERGENCY ALERT',
        'message': '${userData['name'] ?? 'A user'} needs immediate help at: $address',
        'type': 'emergency',
        'icon': 'emergency',
        'iconColor': '#E53935',
        'userId': 'all', // Broadcast to all admins
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
        'targetAudience': 'Everyone',
        'sosAlertId': alertId,
        'priority': 'high',
        'sound': 'emergency_siren', // For mobile notification
        'vibrate': true,
      };

      await _firestore.collection('notifications').add(notificationData);
      print('Admin notification created for SOS alert: $alertId'); // Debug log
    } catch (e) {
      print('Error creating admin notification: $e');
    }
  }

  // Get current location
  Future<Map<String, dynamic>> _getCurrentLocation() async {
    try {
      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return {
            'success': false,
            'message': 'Location permission denied',
          };
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return {
          'success': false,
          'message': 'Location permissions permanently denied',
        };
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 30),
      );

      // Get address from coordinates
      String address = await _getAddressFromLatLng(position);

      return {
        'success': true,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'address': address,
      };
    } catch (e) {
      print('Error getting location: $e');
      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  // Get address from coordinates
  Future<String> _getAddressFromLatLng(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        List<String> addressParts = [];
        
        if (place.street?.isNotEmpty ?? false) addressParts.add(place.street!);
        if (place.locality?.isNotEmpty ?? false) addressParts.add(place.locality!);
        if (place.administrativeArea?.isNotEmpty ?? false) addressParts.add(place.administrativeArea!);
        if (place.country?.isNotEmpty ?? false) addressParts.add(place.country!);
        
        return addressParts.isNotEmpty ? addressParts.join(', ') : 'Unknown location';
      }
      return 'Unknown location';
    } catch (e) {
      return '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
    }
  }

  // Stream for real-time SOS alerts
  static Stream<QuerySnapshot> getSOSAlertsStream() {
    return FirebaseFirestore.instance
        .collection('sos_alerts')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Get unread SOS alerts count
  static Future<int> getUnreadSOSCount() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('sos_alerts')
          .where('isRead', isEqualTo: false)
          .where('status', isEqualTo: 'active')
          .get();
      return snapshot.size;
    } catch (e) {
      print('Error getting unread SOS count: $e');
      return 0;
    }
  }

  // Mark SOS alert as read
  static Future<void> markAsRead(String alertId) async {
    try {
      await FirebaseFirestore.instance
          .collection('sos_alerts')
          .doc(alertId)
          .update({'isRead': true});
    } catch (e) {
      print('Error marking SOS as read: $e');
    }
  }

  // Update SOS alert status
  static Future<void> updateStatus(String alertId, String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('sos_alerts')
          .doc(alertId)
          .update({
            'status': status,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      print('Error updating SOS status: $e');
    }
  }

  // Assign responder
  static Future<void> assignResponder(String alertId, String responderId, String responderName) async {
    try {
      await FirebaseFirestore.instance
          .collection('sos_alerts')
          .doc(alertId)
          .update({
            'responders': FieldValue.arrayUnion([{
              'id': responderId,
              'name': responderName,
              'assignedAt': FieldValue.serverTimestamp(),
            }]),
            'status': 'responding',
          });
    } catch (e) {
      print('Error assigning responder: $e');
    }
  }
}