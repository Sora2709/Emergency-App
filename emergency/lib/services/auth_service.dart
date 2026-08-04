// services/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emergency_app/models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Auth state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign in with email and password
  Future<UserModel?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      
      if (result.user != null) {
        // Get user data from Firestore
        return await _getUserData(result.user!.uid);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw e.toString();
    }
  }

  // Sign up with email and password
  Future<UserModel?> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      
      if (result.user != null) {
        // Create user profile in Firestore
        final userModel = UserModel(
          id: result.user!.uid,
          name: name,
          email: email.trim(),
          phone: phone.trim(),
          memberSince: _getCurrentMonth(),
          emergencyContacts: [],
        );

        // Save to Firestore
        await _firestore
            .collection('users')
            .doc(result.user!.uid)
            .set(userModel.toJson());

        // Update display name in Firebase Auth
        await result.user!.updateDisplayName(name);
        await result.user!.reload();
        
        return userModel;
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw e.toString();
    }
  }

  // Get user data from Firestore
  Future<UserModel?> _getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists) {
        return UserModel.fromJson(doc.data() as Map<String, dynamic>);
      } else {
        // If user document doesn't exist, create it from Firebase Auth data
        final user = _auth.currentUser;
        if (user != null && user.uid == uid) {
          final userModel = UserModel(
            id: uid,
            name: user.displayName ?? 'User',
            email: user.email ?? '',
            phone: user.phoneNumber ?? '',
            memberSince: _getCurrentMonth(),
            emergencyContacts: [],
          );
          
          await _firestore
              .collection('users')
              .doc(uid)
              .set(userModel.toJson());
              
          return userModel;
        }
      }
      return null;
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  // Update user profile
  Future<UserModel?> updateUserProfile({
    required String uid,
    String? name,
    String? email,
    String? phone,
    Map<String, dynamic>? healthInfo,
    List<Map<String, dynamic>>? emergencyContacts,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      
      if (name != null) updateData['name'] = name;
      if (email != null) updateData['email'] = email;
      if (phone != null) updateData['phone'] = phone;
      if (healthInfo != null) updateData['healthInfo'] = healthInfo;
      if (emergencyContacts != null) updateData['emergencyContacts'] = emergencyContacts;

      if (updateData.isNotEmpty) {
        await _firestore
            .collection('users')
            .doc(uid)
            .update(updateData);
        
        // Update Firebase Auth display name if name changed
        if (name != null) {
          final user = _auth.currentUser;
          await user?.updateDisplayName(name);
          await user?.reload();
        }
      }

      return await _getUserData(uid);
    } catch (e) {
      print('Update user error: $e');
      return null;
    }
  }

  // Add emergency contact
  Future<UserModel?> addEmergencyContact(String uid, Map<String, dynamic> contact) async {
    try {
      final userDoc = _firestore.collection('users').doc(uid);
      await userDoc.update({
        'emergencyContacts': FieldValue.arrayUnion([contact])
      });
      return await _getUserData(uid);
    } catch (e) {
      print('Add emergency contact error: $e');
      return null;
    }
  }

  // Update emergency contact
  Future<UserModel?> updateEmergencyContact(
    String uid, 
    int index, 
    Map<String, dynamic> contact
  ) async {
    try {
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        final contacts = List<Map<String, dynamic>>.from(data['emergencyContacts'] ?? []);
        
        if (index < contacts.length) {
          contacts[index] = contact;
          await _firestore.collection('users').doc(uid).update({
            'emergencyContacts': contacts
          });
        }
      }
      return await _getUserData(uid);
    } catch (e) {
      print('Update emergency contact error: $e');
      return null;
    }
  }

  // Delete emergency contact
  Future<UserModel?> deleteEmergencyContact(String uid, int index) async {
    try {
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        final contacts = List<Map<String, dynamic>>.from(data['emergencyContacts'] ?? []);
        
        if (index < contacts.length) {
          contacts.removeAt(index);
          await _firestore.collection('users').doc(uid).update({
            'emergencyContacts': contacts
          });
        }
      }
      return await _getUserData(uid);
    } catch (e) {
      print('Delete emergency contact error: $e');
      return null;
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // Get current user
  User? getCurrentUser() => _auth.currentUser;

  // Get current user model
  Future<UserModel?> getCurrentUserModel() async {
    final user = _auth.currentUser;
    if (user != null) {
      return await _getUserData(user.uid);
    }
    return null;
  }

  // Helper method to handle auth exceptions
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Invalid email address';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'user-not-found':
        return 'No user found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'email-already-in-use':
        return 'Email already registered';
      case 'weak-password':
        return 'Password is too weak';
      case 'operation-not-allowed':
        return 'Email/password sign in is not enabled';
      default:
        return e.message ?? 'Authentication failed';
    }
  }

  // Helper method to get current month
  String _getCurrentMonth() {
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[now.month - 1]} ${now.year}';
  }
}