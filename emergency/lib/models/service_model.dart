// models/service_model.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
class ServiceModel {
  final String id;
  final String name;
  final String type;
  final String phone;
  final double latitude;
  final double longitude;
  final String address;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  double? distance; // Calculated distance from user

  ServiceModel({
    required this.id,
    required this.name,
    required this.type,
    required this.phone,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.distance,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? 'hospital',
      phone: json['phone'] ?? '',
      latitude: (json['latitude'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? 0).toDouble(),
      address: json['address'] ?? '',
      isActive: json['isActive'] ?? true,
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (json['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'phone': phone,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  // Service types with their display names and icons
  static const Map<String, ServiceTypeInfo> serviceTypes = {
    'hospital': ServiceTypeInfo(
      label: 'Hospital',
      icon: Icons.local_hospital,
      color: Color(0xFFE53935),
      bgColor: Color(0xFFFFEBEE),
    ),
    'clinic': ServiceTypeInfo(
      label: 'Clinic',
      icon: Icons.medical_services,
      color: Color(0xFFE53935),
      bgColor: Color(0xFFFFEBEE),
    ),
    'police': ServiceTypeInfo(
      label: 'Police',
      icon: Icons.local_police,
      color: Color(0xFF1E88E5),
      bgColor: Color(0xFFE3F2FD),
    ),
    'fire': ServiceTypeInfo(
      label: 'Fire Station',
      icon: Icons.fire_truck,
      color: Color(0xFFFF6F00),
      bgColor: Color(0xFFFFF3E0),
    ),
    'ambulance': ServiceTypeInfo(
      label: 'Ambulance',
      icon: Icons.local_hospital,
      color: Color(0xFFE53935),
      bgColor: Color(0xFFFFEBEE),
    ),
  };

  // Get service type info
  ServiceTypeInfo get typeInfo {
    return ServiceModel.serviceTypes[type] ?? ServiceModel.serviceTypes['hospital']!;
  }
}

class ServiceTypeInfo {
  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const ServiceTypeInfo({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
  });
}