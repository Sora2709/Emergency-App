// screens/privacy_level_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:emergency_app/utils/haptics.dart';
import 'package:emergency_app/providers/auth_provider.dart';

class PrivacyLevelScreen extends StatefulWidget {
  const PrivacyLevelScreen({super.key});

  @override
  State<PrivacyLevelScreen> createState() => _PrivacyLevelScreenState();
}

class _PrivacyLevelScreenState extends State<PrivacyLevelScreen> {
  String _selectedLevel = 'Medium';
  bool _shareLocation = true;
  bool _shareHealthInfo = true;
  bool _shareContacts = true;
  bool _anonymousData = false;

  final List<Map<String, dynamic>> _privacyLevels = [
    {
      'level': 'Low',
      'icon': Icons.public,
      'color': Colors.green,
      'description': 'Share all information with emergency services',
      'features': {
        'location': true,
        'healthInfo': true,
        'contacts': true,
        'anonymous': false,
      }
    },
    {
      'level': 'Medium',
      'icon': Icons.lock_outline,
      'color': Colors.orange,
      'description': 'Share essential information only',
      'features': {
        'location': true,
        'healthInfo': true,
        'contacts': false,
        'anonymous': false,
      }
    },
    {
      'level': 'High',
      'icon': Icons.lock,
      'color': Colors.red,
      'description': 'Share minimal information, maximum privacy',
      'features': {
        'location': true,
        'healthInfo': false,
        'contacts': false,
        'anonymous': true,
      }
    },
  ];

  @override
  void initState() {
    super.initState();
    // Load current privacy setting
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      // You can load from user settings if stored
    });
  }

  void _updatePrivacyLevel(String level) {
    setState(() {
      _selectedLevel = level;
      final features = _privacyLevels.firstWhere((l) => l['level'] == level)['features'];
      _shareLocation = features['location'];
      _shareHealthInfo = features['healthInfo'];
      _shareContacts = features['contacts'];
      _anonymousData = features['anonymous'];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Privacy Level'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).iconTheme.color),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Haptics.medium();
              // Save privacy settings
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Privacy settings saved'),
                  backgroundColor: Colors.green,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              Navigator.pop(context);
            },
            child: const Text(
              'Save',
              style: TextStyle(
                color: Color(0xFFE53935),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Privacy Level',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose how much information to share during emergencies',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),

            // Privacy Level Cards
            ..._privacyLevels.map((level) => _buildPrivacyLevelCard(level)).toList(),

            const SizedBox(height: 32),

            // Detailed Settings
            const Text(
              'Privacy Settings',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _buildPrivacySettingTile(
                    icon: Icons.location_on,
                    title: 'Share Location',
                    subtitle: 'Share your real-time location',
                    value: _shareLocation,
                    onChanged: (value) => setState(() => _shareLocation = value),
                  ),
                  const Divider(height: 0, indent: 70),
                  _buildPrivacySettingTile(
                    icon: Icons.medical_services,
                    title: 'Share Health Information',
                    subtitle: 'Share blood type, allergies, medications',
                    value: _shareHealthInfo,
                    onChanged: (value) => setState(() => _shareHealthInfo = value),
                  ),
                  const Divider(height: 0, indent: 70),
                  _buildPrivacySettingTile(
                    icon: Icons.contacts,
                    title: 'Share Emergency Contacts',
                    subtitle: 'Share your emergency contact list',
                    value: _shareContacts,
                    onChanged: (value) => setState(() => _shareContacts = value),
                  ),
                  const Divider(height: 0, indent: 70),
                  _buildPrivacySettingTile(
                    icon: Icons.analytics,
                    title: 'Anonymous Data',
                    subtitle: 'Share anonymous usage data to improve services',
                    value: _anonymousData,
                    onChanged: (value) => setState(() => _anonymousData = value),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.security, color: Color(0xFFE53935)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your Privacy Matters',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFE53935),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Your data is encrypted and only shared with emergency services when you trigger an SOS alert.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrivacyLevelCard(Map<String, dynamic> level) {
    final isSelected = _selectedLevel == level['level'];
    
    return GestureDetector(
      onTap: () {
        Haptics.light();
        _updatePrivacyLevel(level['level']);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
              ? level['color'].withOpacity(0.1)
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? level['color'] : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: level['color'].withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                level['icon'],
                color: level['color'],
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${level['level']} Privacy',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? level['color'] : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    level['description'],
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: level['color'],
                size: 24,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrivacySettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.grey.shade700, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFFE53935),
          ),
        ],
      ),
    );
  }
}