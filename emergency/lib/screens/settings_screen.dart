// screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:emergency_app/utils/haptics.dart';
import 'package:emergency_app/providers/auth_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Settings state
  bool _notificationsEnabled = true;
  bool _locationAlwaysEnabled = true;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  bool _autoSOSEnabled = false;
  String _language = 'English';
  String _mapType = 'Standard';
  String _distanceUnit = 'km';
  String _privacySetting = 'Medium';

  // Update menu items - removed dark mode
  final List<Map<String, dynamic>> _settingsSections = [
    {
      'title': 'Preferences',
      'items': [
        {
          'icon': Icons.language,
          'label': 'Language',
          'type': 'option',
          'color': const Color(0xFF43A047),
          'options': ['English', 'Khmer', 'French', 'Chinese'],
          'key': 'language',
        },
        {
          'icon': Icons.map,
          'label': 'Map Type',
          'type': 'option',
          'color': const Color(0xFF8E44AD),
          'options': ['Standard', 'Satellite', 'Terrain'],
          'key': 'mapType',
        },
        {
          'icon': Icons.straighten,
          'label': 'Distance Unit',
          'type': 'option',
          'color': const Color(0xFFFF6F00),
          'options': ['km', 'miles'],
          'key': 'distanceUnit',
        },
      ],
    },
    {
      'title': 'Notifications',
      'items': [
        {
          'icon': Icons.notifications_active,
          'label': 'Push Notifications',
          'type': 'toggle',
          'color': const Color(0xFF1E88E5),
          'key': 'notifications',
        },
        {
          'icon': Icons.volume_up,
          'label': 'Sound',
          'type': 'toggle',
          'color': const Color(0xFF43A047),
          'key': 'sound',
        },
        {
          'icon': Icons.vibration,
          'label': 'Vibration',
          'type': 'toggle',
          'color': const Color(0xFF8E44AD),
          'key': 'vibration',
        },
        {
          'icon': Icons.sos,
          'label': 'Auto SOS',
          'type': 'toggle',
          'color': const Color(0xFFE53935),
          'key': 'autoSOS',
        },
      ],
    },
    {
      'title': 'Privacy & Security',
      'items': [
        {
          'icon': Icons.lock,
          'label': 'Privacy Level',
          'type': 'option',
          'color': const Color(0xFF1E88E5),
          'options': ['Low', 'Medium', 'High'],
          'key': 'privacyLevel',
        },
        {
          'icon': Icons.location_on,
          'label': 'Location Access',
          'type': 'toggle',
          'color': const Color(0xFF43A047),
          'key': 'location',
        },
        {
          'icon': Icons.biotech,
          'label': 'Health Information',
          'type': 'navigate',
          'color': const Color(0xFFE53935),
          'route': 'health',
        },
        {
          'icon': Icons.shield,
          'label': 'Emergency Contacts',
          'type': 'navigate',
          'color': const Color(0xFF8E44AD),
          'route': 'emergency_contacts',
        },
      ],
    },
    {
      'title': 'About',
      'items': [
        {
          'icon': Icons.info,
          'label': 'App Version',
          'type': 'info',
          'color': const Color(0xFF1E88E5),
          'value': '1.0.0',
        },
        {
          'icon': Icons.description,
          'label': 'Terms of Service',
          'type': 'navigate',
          'color': const Color(0xFF43A047),
          'route': 'terms-of-service',
        },
        {
          'icon': Icons.privacy_tip,
          'label': 'Privacy Policy',
          'type': 'navigate',
          'color': const Color(0xFF8E44AD),
          'route': 'privacy-policy',
        },
        {
          'icon': Icons.support_agent,
          'label': 'Contact Support',
          'type': 'navigate',
          'color': const Color(0xFFE53935),
          'route': 'contact-support',
        },
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FA),
          appBar: AppBar(
            title: const Text('Settings'),
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Color(0xFF1E2A38)),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _settingsSections.length,
            itemBuilder: (context, index) {
              final section = _settingsSections[index];
              return _buildSettingsSection(section);
            },
          ),
        );
      },
    );
  }

  Widget _buildSettingsSection(Map<String, dynamic> section) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8),
          child: Text(
            section['title'],
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
              ),
            ],
          ),
          child: Column(
            children: (section['items'] as List).map((item) {
              return _buildSettingsItem(item);
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsItem(Map<String, dynamic> item) {
    final type = item['type'];
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleSettingsItemTap(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (item['color'] as Color).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  item['icon'],
                  color: item['color'],
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              
              // Label
              Expanded(
                child: Text(
                  item['label'],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E2A38),
                  ),
                ),
              ),
              
              // Value/Control
              _buildSettingsControl(item),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsControl(Map<String, dynamic> item) {
    final type = item['type'];
    final key = item['key'];
    
    switch (type) {
      case 'toggle':
        bool value;
        switch (key) {
          case 'notifications':
            value = _notificationsEnabled;
            break;
          case 'sound':
            value = _soundEnabled;
            break;
          case 'vibration':
            value = _vibrationEnabled;
            break;
          case 'autoSOS':
            value = _autoSOSEnabled;
            break;
          case 'location':
            value = _locationAlwaysEnabled;
            break;
          default:
            value = false;
        }
        
        return Switch(
          value: value,
          onChanged: (newValue) {
            Haptics.light();
            setState(() {
              switch (key) {
                case 'notifications':
                  _notificationsEnabled = newValue;
                  break;
                case 'sound':
                  _soundEnabled = newValue;
                  break;
                case 'vibration':
                  _vibrationEnabled = newValue;
                  break;
                case 'autoSOS':
                  _autoSOSEnabled = newValue;
                  break;
                case 'location':
                  _locationAlwaysEnabled = newValue;
                  break;
              }
            });
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${item['label']} ${newValue ? 'enabled' : 'disabled'}'),
                duration: const Duration(seconds: 1),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          activeColor: const Color(0xFFE53935),
        );
        
      case 'option':
        String value;
        switch (key) {
          case 'language':
            value = _language;
            break;
          case 'mapType':
            value = _mapType;
            break;
          case 'distanceUnit':
            value = _distanceUnit;
            break;
          case 'privacyLevel':
            value = _privacySetting;
            break;
          default:
            value = '';
        }
        
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_drop_down,
              color: Colors.grey.shade400,
            ),
          ],
        );
        
      case 'info':
        return Text(
          item['value'] ?? '',
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 14,
          ),
        );
        
      case 'navigate':
      default:
        return Icon(
          Icons.chevron_right,
          color: Colors.grey.shade400,
        );
    }
  }

  void _handleSettingsItemTap(Map<String, dynamic> item) {
    Haptics.light();
    final type = item['type'];
    
    if (type == 'option') {
      _showOptionsDialog(item);
    } else if (type == 'navigate') {
      _navigateToSettingsItem(item);
    }
  }

  void _showOptionsDialog(Map<String, dynamic> item) {
    final options = item['options'] as List<String>;
    final key = item['key'];
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item['label']),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.map((option) {
            return ListTile(
              title: Text(option),
              onTap: () {
                Haptics.light();
                setState(() {
                  switch (key) {
                    case 'language':
                      _language = option;
                      break;
                    case 'mapType':
                      _mapType = option;
                      break;
                    case 'distanceUnit':
                      _distanceUnit = option;
                      break;
                    case 'privacyLevel':
                      _privacySetting = option;
                      break;
                  }
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${item['label']} set to $option'),
                    duration: const Duration(seconds: 1),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _navigateToSettingsItem(Map<String, dynamic> item) {
    switch (item['route']) {
      case 'health':
        Navigator.pushNamed(context, '/app/health-info');
        break;
      case 'emergency_contacts':
        Navigator.pushNamed(context, '/app/emergency-contacts');
        break;
      case 'terms-of-service':
        Navigator.pushNamed(context, '/app/terms-of-service');
        break;
      case 'privacy-policy':
        Navigator.pushNamed(context, '/app/privacy-policy');
        break;
      case 'contact-support':
        Navigator.pushNamed(context, '/app/contact-support');
        break;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${item['label']} coming soon'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }
}