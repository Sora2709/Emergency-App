// providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:emergency_app/services/auth_service.dart';
import 'package:emergency_app/models/user_model.dart';

class UserProvider extends ChangeNotifier {
  UserModel? _userModel;
  bool _isLoading = false;
  String? _error;

  final AuthService _authService = AuthService();

  // Getters
  UserModel? get user => _userModel;
  bool get isLoading => _isLoading;
  String? get error => _error;

  UserProvider() {
    _authService.authStateChanges.listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    if (firebaseUser != null) {
      // Get full user data from Firestore
      _userModel = await _authService.getCurrentUserModel();
    } else {
      _userModel = null;
    }
    notifyListeners();
  }

  // Set loading state
  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Login
  Future<bool> login(String email, String password) async {
    setLoading(true);
    clearError();
    
    try {
      final user = await _authService.signInWithEmail(
        email: email,
        password: password,
      );
      
      if (user != null) {
        _userModel = user;
        return true;
      } else {
        _error = 'Login failed';
        return false;
      }
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Register
  Future<bool> register({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    setLoading(true);
    clearError();
    
    try {
      final user = await _authService.signUpWithEmail(
        email: email,
        password: password,
        name: name,
        phone: phone,
      );
      
      if (user != null) {
        _userModel = user;
        return true;
      } else {
        _error = 'Registration failed';
        return false;
      }
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Update user profile
  Future<bool> updateUserProfile({
    String? name,
    String? email,
    String? phone,
    Map<String, dynamic>? healthInfo,
    List<Map<String, dynamic>>? emergencyContacts,
  }) async {
    setLoading(true);
    clearError();
    
    try {
      if (_userModel != null) {
        final updatedUser = await _authService.updateUserProfile(
          uid: _userModel!.id,
          name: name,
          email: email,
          phone: phone,
          healthInfo: healthInfo,
          emergencyContacts: emergencyContacts,
        );
        
        if (updatedUser != null) {
          _userModel = updatedUser;
          return true;
        }
      }
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Add emergency contact
  Future<bool> addEmergencyContact(Map<String, dynamic> contact) async {
    setLoading(true);
    clearError();
    
    try {
      if (_userModel != null) {
        final updatedUser = await _authService.addEmergencyContact(
          _userModel!.id,
          contact,
        );
        
        if (updatedUser != null) {
          _userModel = updatedUser;
          return true;
        }
      }
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Update emergency contact
  Future<bool> updateEmergencyContact(int index, Map<String, dynamic> contact) async {
    setLoading(true);
    clearError();
    
    try {
      if (_userModel != null) {
        final updatedUser = await _authService.updateEmergencyContact(
          _userModel!.id,
          index,
          contact,
        );
        
        if (updatedUser != null) {
          _userModel = updatedUser;
          return true;
        }
      }
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Delete emergency contact
  Future<bool> deleteEmergencyContact(int index) async {
    setLoading(true);
    clearError();
    
    try {
      if (_userModel != null) {
        final updatedUser = await _authService.deleteEmergencyContact(
          _userModel!.id,
          index,
        );
        
        if (updatedUser != null) {
          _userModel = updatedUser;
          return true;
        }
      }
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Logout
  Future<void> logout() async {
    setLoading(true);
    try {
      await _authService.signOut();
      _userModel = null;
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      setLoading(false);
    }
  }

  // Reset password
  Future<bool> resetPassword(String email) async {
    setLoading(true);
    clearError();
    
    try {
      await _authService.resetPassword(email);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Refresh user data
  Future<void> refreshUserData() async {
    if (_userModel != null) {
      final updatedUser = await _authService.getCurrentUserModel();
      if (updatedUser != null) {
        _userModel = updatedUser;
        notifyListeners();
      }
    }
  }
}