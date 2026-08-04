// providers/service_provider.dart
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math'; // This provides sin, cos, sqrt, atan2, pi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:emergency_app/models/service_model.dart';

class ServiceProvider extends ChangeNotifier {
  List<ServiceModel> _services = [];
  List<ServiceModel> _filteredServices = [];
  bool _isLoading = false;
  String? _error;
  Position? _currentPosition;
  String _selectedType = 'all';
  String _searchQuery = '';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot>? _servicesSubscription;

  // Getters
  List<ServiceModel> get services => _filteredServices;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Position? get currentPosition => _currentPosition;
  String get selectedType => _selectedType;

  ServiceProvider() {
    _initLocation();
    _listenToServices();
  }

  // Initialize location
  Future<void> _initLocation() async {
    try {
      _isLoading = true;
      notifyListeners();

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _error = 'Location services are disabled';
        _isLoading = false;
        notifyListeners();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _error = 'Location permissions are denied';
          _isLoading = false;
          notifyListeners();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _error = 'Location permissions are permanently denied';
        _isLoading = false;
        notifyListeners();
        return;
      }

      _currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      _calculateDistances();
      _filterServices();
      
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Listen to real-time updates from Firestore
  void _listenToServices() {
    _servicesSubscription = _firestore
        .collection('services')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .listen((snapshot) {
      _services = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return ServiceModel.fromJson(data);
      }).toList();
      
      _calculateDistances();
      _filterServices();
      notifyListeners();
    }, onError: (error) {
      _error = error.toString();
      notifyListeners();
    });
  }

  // Calculate distances from user location
  void _calculateDistances() {
    if (_currentPosition == null) return;

    for (var service in _services) {
      service.distance = _calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        service.latitude,
        service.longitude,
      );
    }
    
    // Sort by distance
    _services.sort((a, b) {
      if (a.distance == null) return 1;
      if (b.distance == null) return -1;
      return a.distance!.compareTo(b.distance!);
    });
  }

  // Haversine formula for distance calculation (CORRECTED VERSION)
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double R = 6371; // Earth's radius in km
    
    double lat1Rad = _deg2rad(lat1);
    double lat2Rad = _deg2rad(lat2);
    double dLat = _deg2rad(lat2 - lat1);
    double dLon = _deg2rad(lon2 - lon1);
    
    double a = sin(dLat / 2) * sin(dLat / 2) +
               sin(dLon / 2) * sin(dLon / 2) * 
               cos(lat1Rad) * cos(lat2Rad);
    
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    
    return R * c;
  }

  double _deg2rad(double deg) {
    return deg * (pi / 180.0);
  }

  // Filter services by type and search query
  void _filterServices() {
    _filteredServices = _services.where((service) {
      final matchesType = _selectedType == 'all' || service.type == _selectedType;
      final matchesSearch = _searchQuery.isEmpty ||
          service.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          service.address.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesType && matchesSearch;
    }).toList();
  }

  // Set search query
  void setSearchQuery(String query) {
    _searchQuery = query;
    _filterServices();
    notifyListeners();
  }

  // Set selected type
  void setSelectedType(String type) {
    _selectedType = type;
    _filterServices();
    notifyListeners();
  }

  // Refresh location
  Future<void> refreshLocation() async {
    await _initLocation();
  }

  // Get service by ID
  ServiceModel? getServiceById(String id) {
    try {
      return _services.firstWhere((service) => service.id == id);
    } catch (e) {
      return null;
    }
  }

  // Get all service types for filter
  List<Map<String, dynamic>> getFilterTypes() {
    final types = [
      {'value': 'all', 'label': 'All Services', 'count': _services.length},
    ];

    final typeCount = <String, int>{};
    for (var service in _services) {
      typeCount[service.type] = (typeCount[service.type] ?? 0) + 1;
    }

    typeCount.forEach((type, count) {
      types.add({
        'value': type,
        'label': ServiceModel.serviceTypes[type]?.label ?? type,
        'count': count,
      });
    });

    return types;
  }

  @override
  void dispose() {
    _servicesSubscription?.cancel();
    super.dispose();
  }
}