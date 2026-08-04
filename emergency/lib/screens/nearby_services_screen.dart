// screens/nearby_services_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geocoding/geocoding.dart';
import 'package:emergency_app/utils/haptics.dart';
import 'package:emergency_app/widgets/nav.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import 'dart:async';

class NearbyServicesScreen extends StatefulWidget {
  const NearbyServicesScreen({super.key});

  @override
  State<NearbyServicesScreen> createState() => _NearbyServicesScreenState();
}

class _NearbyServicesScreenState extends State<NearbyServicesScreen> {
  String _searchQuery = '';
  String _selectedType = 'all';
  
  // Advanced search filters
  String _selectedProvince = 'all';
  String _selectedDistrict = 'all';
  String _selectedCommune = 'all';
  
  final TextEditingController _searchController = TextEditingController();
  
  // Location variables
  LatLng? _currentLatLng;
  Position? _currentPosition;
  String _currentAddress = 'Unknown location';
  bool _isLoadingLocation = true;
  String? _locationError;
  
  // Map variables
  final MapController _mapController = MapController();
  bool _showMap = false;
  bool _isMapReady = false;
  List<Marker> _markers = [];

  // Services from Firebase
  List<Map<String, dynamic>> _services = [];
  List<Map<String, dynamic>> _filteredServices = [];
  bool _isLoadingServices = true;
  
  // Available locations for filters
  List<String> _availableProvinces = [];
  Map<String, List<String>> _availableDistricts = {};
  Map<String, Map<String, List<String>>> _availableCommunes = {};

  final List<Map<String, dynamic>> _types = const [
    {'value': 'all', 'label': 'All'},
    {'value': 'hospital', 'label': 'Hospitals'},
    {'value': 'clinic', 'label': 'Clinics'},
    {'value': 'police', 'label': 'Police'},
    {'value': 'fire', 'label': 'Fire'},
  ];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _loadServicesFromFirebase();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  // Show permission dialog
  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Location Permission Required'),
        content: const Text(
          'Location permission is permanently denied. Please enable it in app settings to use nearby services.'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // Get current location using GPS
  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _locationError = null;
    });

    try {
      // First check if location services are enabled
      bool isLocationServiceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!isLocationServiceEnabled) {
        setState(() {
          _currentAddress = 'Location services are disabled';
          _locationError = 'Please enable location services';
          _isLoadingLocation = false;
        });
        return;
      }

      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _currentAddress = 'Location permission denied';
            _locationError = 'Please grant location permission';
            _isLoadingLocation = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _currentAddress = 'Location permissions permanently denied';
          _locationError = 'Please enable from settings';
          _isLoadingLocation = false;
        });
        
        _showPermissionDialog();
        return;
      }

      // Get current position with timeout
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 30),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('Location request timed out');
        },
      );

      setState(() {
        _currentPosition = position;
        _currentLatLng = LatLng(position.latitude, position.longitude);
        _locationError = null;
      });

      // Get address from coordinates with error handling
      await _getAddressFromLatLng(position);

      setState(() {
        _isLoadingLocation = false;
      });

      // Update markers with current location
      _updateMarkers();
      
      // Center map on current location only if map is ready
      if (_currentLatLng != null && _isMapReady) {
        _mapController.move(_currentLatLng!, 14.0);
      }
    } on TimeoutException catch (e) {
      print('Location timeout: $e');
      setState(() {
        _currentAddress = 'Location request timed out';
        _locationError = 'Please try again';
        _isLoadingLocation = false;
      });
    } catch (e) {
      print('Error getting location: $e');
      setState(() {
        _currentAddress = 'Error getting location';
        _locationError = e.toString();
        _isLoadingLocation = false;
      });
    }
  }

  // Get address from latitude and longitude
  Future<void> _getAddressFromLatLng(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () => [],
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        
        // Build address string
        List<String> addressParts = [];
        
        if (place.street != null && place.street!.isNotEmpty) {
          addressParts.add(place.street!);
        }
        if (place.locality != null && place.locality!.isNotEmpty) {
          addressParts.add(place.locality!);
        }
        if (place.administrativeArea != null && place.administrativeArea!.isNotEmpty) {
          addressParts.add(place.administrativeArea!);
        }
        if (place.country != null && place.country!.isNotEmpty) {
          addressParts.add(place.country!);
        }
        
        setState(() {
          _currentAddress = addressParts.isNotEmpty 
              ? addressParts.join(', ')
              : 'Unknown location';
        });
      } else {
        setState(() {
          _currentAddress = '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
        });
      }
    } catch (e) {
      print('Error getting address: $e');
      setState(() {
        _currentAddress = '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
      });
    }
  }

  // Load services from Firebase and extract location data
  Future<void> _loadServicesFromFirebase() async {
    setState(() {
      _isLoadingServices = true;
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('services')
          .get();

      List<Map<String, dynamic>> services = [];
      Set<String> provinces = {};
      Map<String, Set<String>> districts = {};
      Map<String, Map<String, Set<String>>> communes = {};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        
        // Get location data
        String province = data['location']?['province'] ?? '';
        String district = data['location']?['district'] ?? '';
        String commune = data['location']?['commune'] ?? '';
        String village = data['location']?['village'] ?? '';
        String address = data['location']?['address'] ?? '';
        
        // Build full address
        List<String> fullAddressParts = [];
        if (address.isNotEmpty) fullAddressParts.add(address);
        if (village.isNotEmpty) fullAddressParts.add(village);
        if (commune.isNotEmpty) fullAddressParts.add(commune);
        if (district.isNotEmpty) fullAddressParts.add(district);
        if (province.isNotEmpty) fullAddressParts.add(province);
        
        String fullAddress = fullAddressParts.join(', ');
        
        // Add to location filters
        if (province.isNotEmpty) {
          provinces.add(province);
          
          if (!districts.containsKey(province)) {
            districts[province] = <String>{};
          }
          if (district.isNotEmpty) {
            districts[province]!.add(district);
          }
          
          if (!communes.containsKey(province)) {
            communes[province] = <String, Set<String>>{};
          }
          if (district.isNotEmpty && commune.isNotEmpty) {
            if (!communes[province]!.containsKey(district)) {
              communes[province]![district] = <String>{};
            }
            communes[province]![district]!.add(commune);
          }
        }
        
        services.add({
          'id': doc.id,
          'name': data['name'] ?? '',
          'type': data['type'] ?? '',
          'address': fullAddress.isNotEmpty ? fullAddress : (data['address'] ?? ''),
          'phone': data['phone'] ?? '',
          'available': data['available'] ?? true,
          'latitude': data['location']?['latitude'] ?? data['latitude'] ?? 0.0,
          'longitude': data['location']?['longitude'] ?? data['longitude'] ?? 0.0,
          'rating': data['rating'] ?? 0.0,
          'openHours': data['openHours'] ?? '24/7',
          'location': data['location'] ?? {},
          'province': province,
          'district': district,
          'commune': commune,
          'village': village,
        });
      }

      // Calculate distance for each service
      if (_currentPosition != null) {
        for (var service in services) {
          if (service['latitude'] != 0.0 && service['longitude'] != 0.0) {
            double distance = Geolocator.distanceBetween(
              _currentPosition!.latitude,
              _currentPosition!.longitude,
              service['latitude'],
              service['longitude'],
            );
            service['distance'] = _formatDistance(distance);
            service['distanceValue'] = distance;
          } else {
            service['distance'] = 'Unknown';
            service['distanceValue'] = double.infinity;
          }
        }

        // Sort by distance
        services.sort((a, b) => 
          (a['distanceValue'] ?? double.infinity)
              .compareTo(b['distanceValue'] ?? double.infinity)
        );
      }

      // Convert sets to lists for the filters
      List<String> provinceList = provinces.toList()..sort();
      
      Map<String, List<String>> districtMap = {};
      districts.forEach((key, value) {
        districtMap[key] = value.toList()..sort();
      });
      
      Map<String, Map<String, List<String>>> communeMap = {};
      communes.forEach((province, districtMap) {
        communeMap[province] = {};
        districtMap.forEach((district, communeSet) {
          communeMap[province]![district] = communeSet.toList()..sort();
        });
      });

      setState(() {
        _services = services;
        _availableProvinces = provinceList;
        _availableDistricts = districtMap;
        _availableCommunes = communeMap;
        _applyFilters();
        _isLoadingServices = false;
      });

      _updateMarkers();
    } catch (e) {
      print('Error loading services: $e');
      setState(() {
        _isLoadingServices = false;
      });
    }
  }

  // Apply all filters
  void _applyFilters() {
    List<Map<String, dynamic>> filtered = List.from(_services);
    
    // Filter by type
    if (_selectedType != 'all') {
      filtered = filtered.where((s) => s['type'] == _selectedType).toList();
    }
    
    // Filter by search query (name, address, village, etc.)
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((s) {
        return s['name'].toLowerCase().contains(query) ||
               s['address'].toLowerCase().contains(query) ||
               (s['village']?.toLowerCase() ?? '').contains(query) ||
               (s['commune']?.toLowerCase() ?? '').contains(query) ||
               (s['district']?.toLowerCase() ?? '').contains(query) ||
               (s['province']?.toLowerCase() ?? '').contains(query);
      }).toList();
    }
    
    // Filter by province
    if (_selectedProvince != 'all') {
      filtered = filtered.where((s) => s['province'] == _selectedProvince).toList();
    }
    
    // Filter by district
    if (_selectedDistrict != 'all') {
      filtered = filtered.where((s) => s['district'] == _selectedDistrict).toList();
    }
    
    // Filter by commune
    if (_selectedCommune != 'all') {
      filtered = filtered.where((s) => s['commune'] == _selectedCommune).toList();
    }
    
    setState(() {
      _filteredServices = filtered;
    });
  }

  // Format distance (meters to km/m)
  String _formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    } else {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
  }

  // Update map markers
  void _updateMarkers() {
    if (_currentLatLng == null) return;

    List<Marker> markers = [];

    // Add current location marker
    markers.add(
      Marker(
        point: _currentLatLng!,
        width: 40,
        height: 40,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(
            Icons.my_location,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );

    // Add service markers
    for (var service in _filteredServices) {
      if (service['latitude'] != 0.0 && service['longitude'] != 0.0) {
        Color markerColor = _getMarkerColor(service['type']);
        
        markers.add(
          Marker(
            point: LatLng(service['latitude'], service['longitude']),
            width: 40,
            height: 40,
            child: GestureDetector(
              onTap: () => _showServiceDetails(service),
              child: Container(
                decoration: BoxDecoration(
                  color: markerColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  _getMarkerIcon(service['type']),
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        );
      }
    }

    setState(() {
      _markers = markers;
    });
  }

  // Get marker color based on service type
  Color _getMarkerColor(String type) {
    switch (type) {
      case 'hospital':
        return Colors.red;
      case 'clinic':
        return Colors.red.shade300;
      case 'police':
        return Colors.blue;
      case 'fire':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  // Get marker icon based on service type
  IconData _getMarkerIcon(String type) {
    switch (type) {
      case 'hospital':
      case 'clinic':
        return Icons.local_hospital;
      case 'police':
        return Icons.local_police;
      case 'fire':
        return Icons.local_fire_department;
      default:
        return Icons.place;
    }
  }

  Map<String, dynamic> _getServiceStyle(String type) {
    switch (type) {
      case 'hospital':
      case 'clinic':
        return {
          'color': const Color(0xFFFFEBEE),
          'iconColor': const Color(0xFFE53935),
          'icon': Icons.local_hospital,
        };
      case 'police':
        return {
          'color': const Color(0xFFE3F2FD),
          'iconColor': const Color(0xFF1E88E5),
          'icon': Icons.local_police,
        };
      case 'fire':
        return {
          'color': const Color(0xFFFFF3E0),
          'iconColor': const Color(0xFFFF6F00),
          'icon': Icons.local_fire_department,
        };
      default:
        return {
          'color': Colors.grey.shade100,
          'iconColor': Colors.grey.shade600,
          'icon': Icons.place,
        };
    }
  }

  // Get full location string
  String _getFullLocation(Map<String, dynamic> location) {
    if (location.isEmpty) return '';
    
    List<String> parts = [];
    if (location['address']?.isNotEmpty ?? false) parts.add(location['address']);
    if (location['village']?.isNotEmpty ?? false) parts.add(location['village']);
    if (location['commune']?.isNotEmpty ?? false) parts.add(location['commune']);
    if (location['district']?.isNotEmpty ?? false) parts.add(location['district']);
    if (location['province']?.isNotEmpty ?? false) parts.add(location['province']);
    
    return parts.join(', ');
  }

  // Make phone call
  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );
    
    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cannot make phone call'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error making phone call: $e');
    }
  }

  // Open in maps for navigation
  Future<void> _openInMaps(double latitude, double longitude, String name) async {
    final Uri googleMapsUri = Uri(
      scheme: 'https',
      host: 'www.google.com',
      path: '/maps/dir/',
      queryParameters: {
        'api': '1',
        'destination': '$latitude,$longitude',
        'destination_place_id': name,
      },
    );

    final Uri appleMapsUri = Uri(
      scheme: 'https',
      host: 'maps.apple.com',
      path: '/',
      queryParameters: {
        'daddr': '$latitude,$longitude',
        'dirflg': 'd',
      },
    );

    try {
      if (await canLaunchUrl(googleMapsUri)) {
        await launchUrl(googleMapsUri);
      } else if (await canLaunchUrl(appleMapsUri)) {
        await launchUrl(appleMapsUri);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cannot open maps'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error opening maps: $e');
    }
  }

  // Show service details in bottom sheet
  void _showServiceDetails(Map<String, dynamic> service) {
    final style = _getServiceStyle(service['type']);
    final location = service['location'] ?? {};
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: style['color'],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      style['icon'],
                      color: style['iconColor'],
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service['name'],
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E2A38),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          service['type'].toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
            
            Divider(height: 1, color: Colors.grey.shade200),
            
            // Details
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow(
                        Icons.location_on,
                        'Distance',
                        service['distance'] ?? 'Unknown',
                      ),
                      const SizedBox(height: 16),
                      _buildDetailRow(
                        Icons.phone,
                        'Phone',
                        service['phone'] ?? 'N/A',
                      ),
                      const SizedBox(height: 16),
                      _buildDetailRow(
                        Icons.access_time,
                        'Hours',
                        service['openHours'] ?? '24/7',
                      ),
                      const SizedBox(height: 16),
                      _buildDetailRow(
                        Icons.star,
                        'Rating',
                        '${service['rating']?.toStringAsFixed(1) ?? '0.0'} / 5.0',
                      ),
                      const SizedBox(height: 24),
                      
                      // Location Details Title
                      const Text(
                        'Location Details',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2A38),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      // Province
                      if (service['province']?.isNotEmpty ?? false)
                        _buildLocationDetailRow(
                          'Province/City',
                          service['province'],
                        ),
                      
                      // District/Khan
                      if (service['district']?.isNotEmpty ?? false)
                        _buildLocationDetailRow(
                          'District/Khan',
                          service['district'],
                        ),
                      
                      // Commune/Sangkat
                      if (service['commune']?.isNotEmpty ?? false)
                        _buildLocationDetailRow(
                          'Commune/Sangkat',
                          service['commune'],
                        ),
                      
                      // Village/Phum
                      if (service['village']?.isNotEmpty ?? false)
                        _buildLocationDetailRow(
                          'Village/Phum',
                          service['village'],
                        ),
                      
                      // Street Address
                      if (location['address']?.isNotEmpty ?? false)
                        _buildLocationDetailRow(
                          'Address',
                          location['address'],
                        ),
                      
                      const SizedBox(height: 24),
                      
                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _makePhoneCall(service['phone']),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFE53935),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.phone, size: 18),
                                  SizedBox(width: 8),
                                  Text('Call'),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                _openInMaps(
                                  service['latitude'],
                                  service['longitude'],
                                  service['name'],
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFE53935),
                                side: const BorderSide(color: Color(0xFFE53935)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.directions, size: 18),
                                  SizedBox(width: 8),
                                  Text('Directions'),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: Colors.grey.shade700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E2A38),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1E2A38),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Column(
          children: [
            // Header with location
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        decoration: const BoxDecoration(
                          color: Color(0xFFF5F5F5),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nearby Services',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E2A38),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on,
                                  size: 14,
                                  color: _isLoadingLocation 
                                      ? Colors.grey 
                                      : (_locationError == null 
                                          ? const Color(0xFFE53935) 
                                          : Colors.red),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    _isLoadingLocation 
                                        ? 'Finding location...'
                                        : _currentAddress,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _isLoadingLocation 
                                          ? Colors.grey 
                                          : (_locationError == null 
                                              ? Colors.grey.shade600 
                                              : Colors.red),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            if (_locationError != null && !_isLoadingLocation)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  _locationError!,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.red,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Map toggle button
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _showMap = !_showMap;
                          });
                          Haptics.light();
                        },
                        icon: Icon(
                          _showMap ? Icons.list : Icons.map,
                          color: const Color(0xFFE53935),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Search field
                  TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                      _applyFilters();
                    },
                    decoration: InputDecoration(
                      hintText: 'Search by name, address, village...',
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, 
                        vertical: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Advanced Filters
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: _isLoadingServices
                  ? const Center(
                      child: SizedBox(
                        height: 100,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFE53935),
                          ),
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Service Type Filter
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _types.map((type) {
                              final isSelected = _selectedType == type['value'];
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  label: Text(type['label']),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    setState(() {
                                      _selectedType = type['value'];
                                    });
                                    _applyFilters();
                                    Haptics.light();
                                  },
                                  backgroundColor: Colors.grey.shade100,
                                  selectedColor: const Color(0xFFE53935),
                                  labelStyle: TextStyle(
                                    color: isSelected ? Colors.white : Colors.grey.shade700,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Province Filter
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedProvince,
                              isExpanded: true,
                              icon: Icon(Icons.arrow_drop_down, color: Colors.grey.shade700),
                              items: [
                                const DropdownMenuItem(
                                  value: 'all',
                                  child: Text('All Provinces'),
                                ),
                                ..._availableProvinces.map((province) {
                                  return DropdownMenuItem(
                                    value: province,
                                    child: Text(province),
                                  );
                                }).toList(),
                              ],
                              onChanged: (newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _selectedProvince = newValue;
                                    _selectedDistrict = 'all';
                                    _selectedCommune = 'all';
                                  });
                                  _applyFilters();
                                }
                              },
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 8),
                        
                        // District Filter
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: _selectedProvince != 'all' ? Colors.white : Colors.grey.shade50,
                            border: Border.all(
                              color: _selectedProvince != 'all' ? Colors.grey.shade300 : Colors.grey.shade200,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedDistrict,
                              isExpanded: true,
                              icon: Icon(
                                Icons.arrow_drop_down,
                                color: _selectedProvince != 'all' ? Colors.grey.shade700 : Colors.grey.shade400,
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: 'all',
                                  child: Text('All Districts'),
                                ),
                                if (_selectedProvince != 'all' && _availableDistricts[_selectedProvince] != null)
                                  ..._availableDistricts[_selectedProvince]!.map((district) {
                                    return DropdownMenuItem(
                                      value: district,
                                      child: Text(district),
                                    );
                                  }).toList(),
                              ],
                              onChanged: _selectedProvince != 'all' 
                                  ? (newValue) {
                                      if (newValue != null) {
                                        setState(() {
                                          _selectedDistrict = newValue;
                                          _selectedCommune = 'all';
                                        });
                                        _applyFilters();
                                      }
                                    }
                                  : null,
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 8),
                        
                        // Commune Filter
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: _selectedDistrict != 'all' ? Colors.white : Colors.grey.shade50,
                            border: Border.all(
                              color: _selectedDistrict != 'all' ? Colors.grey.shade300 : Colors.grey.shade200,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedCommune,
                              isExpanded: true,
                              icon: Icon(
                                Icons.arrow_drop_down,
                                color: _selectedDistrict != 'all' ? Colors.grey.shade700 : Colors.grey.shade400,
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: 'all',
                                  child: Text('All Communes'),
                                ),
                                if (_selectedProvince != 'all' && 
                                    _selectedDistrict != 'all' && 
                                    _availableCommunes[_selectedProvince] != null &&
                                    _availableCommunes[_selectedProvince]![_selectedDistrict] != null)
                                  ..._availableCommunes[_selectedProvince]![_selectedDistrict]!.map((commune) {
                                    return DropdownMenuItem(
                                      value: commune,
                                      child: Text(commune),
                                    );
                                  }).toList(),
                              ],
                              onChanged: _selectedDistrict != 'all'
                                  ? (newValue) {
                                      if (newValue != null) {
                                        setState(() {
                                          _selectedCommune = newValue;
                                        });
                                        _applyFilters();
                                      }
                                    }
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),

            // Results count
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text(
                '${_filteredServices.length} services found',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            // Content (Map or List)
            Expanded(
              child: _isLoadingServices
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFE53935),
                      ),
                    )
                  : _showMap
                      ? _buildMapView()
                      : _buildListView(),
            ),
          ],
        ),
      ),
      // Bottom Navigation Bar
      bottomNavigationBar: AppNavigationBar(
        currentIndex: 1,
        onTap: (index) {},
      ),
    );
  }

  // Build map view with Flutter Map
  Widget _buildMapView() {
    if (_currentLatLng == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_off,
              size: 64,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              _locationError ?? 'Cannot get location',
              style: const TextStyle(
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _getCurrentLocation,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        center: _currentLatLng,
        zoom: 14.0,
        maxZoom: 18.0,
        minZoom: 3.0,
        onMapReady: () {
          setState(() {
            _isMapReady = true;
          });
          if (_currentLatLng != null) {
            _mapController.move(_currentLatLng!, 14.0);
          }
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.emergency_app',
          tileProvider: CancellableNetworkTileProvider(),
        ),
        MarkerLayer(
          markers: _markers,
        ),
      ],
    );
  }

  // Build list view
  Widget _buildListView() {
    if (_filteredServices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_off,
              size: 64,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              'No services found',
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            if (_selectedProvince != 'all' || _selectedDistrict != 'all' || _selectedCommune != 'all' || _searchQuery.isNotEmpty)
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedProvince = 'all';
                    _selectedDistrict = 'all';
                    _selectedCommune = 'all';
                    _searchQuery = '';
                    _searchController.clear();
                  });
                  _applyFilters();
                },
                child: const Text(
                  'Clear filters',
                  style: TextStyle(color: Color(0xFFE53935)),
                ),
              ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      itemCount: _filteredServices.length,
      itemBuilder: (context, index) {
        final service = _filteredServices[index];
        final style = _getServiceStyle(service['type']);
        
        return GestureDetector(
          onTap: () => _showServiceDetails(service),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: style['color'],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    style['icon'],
                    color: style['iconColor'],
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),

                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              service['name'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E2A38),
                                fontSize: 15,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: service['available']
                                  ? Colors.green.shade50
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              service['available'] ? 'Open' : 'Closed',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: service['available']
                                    ? Colors.green.shade700
                                    : Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      
                      // Distance
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            service['distance'] ?? 'Unknown',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFE53935),
                            ),
                          ),
                          const SizedBox(width: 12),
                          if (service['rating'] > 0)
                            Row(
                              children: [
                                Icon(
                                  Icons.star,
                                  size: 14,
                                  color: Colors.amber.shade600,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  service['rating'].toStringAsFixed(1),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      
                      // Location summary
                      if (service['province']?.isNotEmpty ?? false)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Row(
                            children: [
                              Icon(
                                Icons.location_city,
                                size: 12,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  service['province'],
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      
                      // Full address
                      Text(
                        service['address'],
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}