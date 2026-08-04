// models/user_model.dart
class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String memberSince;
  final String? profileImageUrl; // Add this field
  final Map<String, dynamic>? healthInfo;
  final List<Map<String, dynamic>> emergencyContacts;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.memberSince,
    this.profileImageUrl, // Add this
    this.healthInfo,
    this.emergencyContacts = const [],
  });

  // Create UserModel from JSON (Firestore document)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      memberSince: json['memberSince'] ?? _getCurrentMonth(),
      profileImageUrl: json['profileImageUrl'], // Add this
      healthInfo: json['healthInfo'] != null 
          ? Map<String, dynamic>.from(json['healthInfo']) 
          : null,
      emergencyContacts: json['emergencyContacts'] != null
          ? List<Map<String, dynamic>>.from(
              (json['emergencyContacts'] as List).map(
                (item) => Map<String, dynamic>.from(item)
              )
            )
          : [],
    );
  }

  // Convert UserModel to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'memberSince': memberSince,
      'profileImageUrl': profileImageUrl, // Add this
      'healthInfo': healthInfo,
      'emergencyContacts': emergencyContacts,
    };
  }

  // Create a copy of UserModel with updated fields
  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? memberSince,
    String? profileImageUrl, // Add this
    Map<String, dynamic>? healthInfo,
    List<Map<String, dynamic>>? emergencyContacts,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      memberSince: memberSince ?? this.memberSince,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl, // Add this
      healthInfo: healthInfo ?? this.healthInfo,
      emergencyContacts: emergencyContacts ?? this.emergencyContacts,
    );
  }

  // Create a new UserModel with updated health info
  UserModel updateHealthInfo(Map<String, dynamic> newHealthInfo) {
    final updatedHealthInfo = {...?healthInfo, ...newHealthInfo};
    return copyWith(healthInfo: updatedHealthInfo);
  }

  // Helper method to get current month and year
  static String _getCurrentMonth() {
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[now.month - 1]} ${now.year}';
  }

  // Get formatted member since date
  String getFormattedMemberSince() {
    return memberSince;
  }

  // Check if user has any emergency contacts
  bool get hasEmergencyContacts => emergencyContacts.isNotEmpty;

  // Get emergency contact by index
  Map<String, dynamic>? getEmergencyContact(int index) {
    if (index >= 0 && index < emergencyContacts.length) {
      return emergencyContacts[index];
    }
    return null;
  }

  // Get primary emergency contact (first one)
  Map<String, dynamic>? get primaryEmergencyContact {
    return emergencyContacts.isNotEmpty ? emergencyContacts.first : null;
  }

  // Get formatted phone number
  String get formattedPhone {
    // You can add phone formatting logic here if needed
    return phone;
  }

  // Check if user has profile image
  bool get hasProfileImage => profileImageUrl != null && profileImageUrl!.isNotEmpty;

  // Get initials for avatar (used when no profile image)
  String get initials {
    if (name.isEmpty) return '?';
    
    final nameParts = name.trim().split(' ');
    if (nameParts.length > 1) {
      return '${nameParts[0][0]}${nameParts[1][0]}'.toUpperCase();
    } else {
      return nameParts[0][0].toUpperCase();
    }
  }

  // Get display name (first name only)
  String get firstName {
    if (name.isEmpty) return '';
    return name.split(' ')[0];
  }

  // Get last name
  String get lastName {
    if (name.isEmpty) return '';
    final parts = name.split(' ');
    return parts.length > 1 ? parts.sublist(1).join(' ') : '';
  }

  // ========== HEALTH INFO HELPER METHODS ==========

  // Check if user has health information
  bool get hasHealthInfo => healthInfo != null && healthInfo!.isNotEmpty;

  // Get specific health field with fallback
  String getHealthField(String field, [String defaultValue = '']) {
    return healthInfo?[field]?.toString() ?? defaultValue;
  }

  // Get blood type
  String get bloodType => getHealthField('bloodType', 'Unknown');

  // Get allergies
  String get allergies => getHealthField('allergies', 'None reported');

  // Get medications
  String get medications => getHealthField('medications', 'None');

  // Get medical conditions
  String get conditions => getHealthField('conditions', 'None');

  // Get emergency notes
  String get emergencyNotes => getHealthField('emergencyNotes', '');

  // Get last updated date
  DateTime? get healthInfoLastUpdated {
    if (healthInfo?['lastUpdated'] == null) return null;
    try {
      return DateTime.parse(healthInfo!['lastUpdated']);
    } catch (e) {
      return null;
    }
  }

  // Format health info last updated
  String get formattedHealthLastUpdated {
    final date = healthInfoLastUpdated;
    if (date == null) return 'Never updated';
    
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else {
      return 'Just now';
    }
  }

  // Get health summary for display
  String get healthSummary {
    if (!hasHealthInfo) return 'No health information';
    
    final List<String> info = [];
    if (bloodType != 'Unknown') info.add('Blood: $bloodType');
    if (allergies != 'None reported') info.add('Allergies: Yes');
    if (conditions != 'None') info.add('Conditions: Yes');
    if (medications != 'None') info.add('Medications: Yes');
    
    return info.isNotEmpty ? info.join(' • ') : 'Basic info available';
  }

  // Check if essential health information is provided
  bool get hasEssentialHealthInfo {
    if (!hasHealthInfo) return false;
    
    // Consider essential fields
    final hasBloodType = bloodType != 'Unknown' && bloodType.isNotEmpty;
    final hasAllergies = allergies.isNotEmpty && allergies != 'None reported';
    final hasConditions = conditions.isNotEmpty && conditions != 'None';
    
    // At minimum, blood type is essential for emergency
    return hasBloodType;
  }

  // Get all health info as a formatted string for emergency display
  String get formattedHealthInfo {
    if (!hasHealthInfo) return 'No health information on file';
    
    final buffer = StringBuffer();
    
    if (bloodType != 'Unknown') {
      buffer.writeln('🩸 Blood Type: $bloodType');
    }
    
    if (allergies.isNotEmpty && allergies != 'None reported') {
      buffer.writeln('⚠️ Allergies: $allergies');
    }
    
    if (conditions.isNotEmpty && conditions != 'None') {
      buffer.writeln('🏥 Conditions: $conditions');
    }
    
    if (medications.isNotEmpty && medications != 'None') {
      buffer.writeln('💊 Medications: $medications');
    }
    
    if (emergencyNotes.isNotEmpty) {
      buffer.writeln('📝 Notes: $emergencyNotes');
    }
    
    final lastUpdated = formattedHealthLastUpdated;
    buffer.writeln('⏱️ Updated: $lastUpdated');
    
    return buffer.toString();
  }

  @override
  String toString() {
    return 'UserModel(id: $id, name: $name, email: $email, phone: $phone, memberSince: $memberSince, hasProfileImage: $hasProfileImage)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel &&
        other.id == id &&
        other.name == name &&
        other.email == email &&
        other.phone == phone &&
        other.memberSince == memberSince;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        email.hashCode ^
        phone.hashCode ^
        memberSince.hashCode;
  }
}

// Extension for emergency contact validation
extension EmergencyContactValidation on Map<String, dynamic> {
  bool get isValidEmergencyContact {
    return this['name'] != null && 
           this['name'].toString().isNotEmpty &&
           this['phone'] != null && 
           this['phone'].toString().isNotEmpty;
  }

  String get formattedContactInfo {
    final relation = this['relation'] ?? 'Contact';
    final phone = this['phone'] ?? '';
    return '$relation • $phone';
  }
}

// Emergency contact model (optional - for better type safety)
class EmergencyContact {
  final String name;
  final String relation;
  final String phone;
  final String? email;
  final bool isPrimary;

  EmergencyContact({
    required this.name,
    required this.relation,
    required this.phone,
    this.email,
    this.isPrimary = false,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      name: json['name'] ?? '',
      relation: json['relation'] ?? 'Contact',
      phone: json['phone'] ?? '',
      email: json['email'],
      isPrimary: json['isPrimary'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'relation': relation,
      'phone': phone,
      'email': email,
      'isPrimary': isPrimary,
    };
  }

  EmergencyContact copyWith({
    String? name,
    String? relation,
    String? phone,
    String? email,
    bool? isPrimary,
  }) {
    return EmergencyContact(
      name: name ?? this.name,
      relation: relation ?? this.relation,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }

  @override
  String toString() {
    return 'EmergencyContact(name: $name, relation: $relation, phone: $phone)';
  }
}