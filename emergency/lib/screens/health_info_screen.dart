// screens/health_info_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:emergency_app/utils/haptics.dart';
import 'package:emergency_app/providers/auth_provider.dart';

class HealthInfoScreen extends StatefulWidget {
  const HealthInfoScreen({super.key});

  @override
  State<HealthInfoScreen> createState() => _HealthInfoScreenState();
}

class _HealthInfoScreenState extends State<HealthInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers for health information
  late final TextEditingController _bloodTypeController;
  late final TextEditingController _allergiesController;
  late final TextEditingController _medicationsController;
  late final TextEditingController _conditionsController;
  late final TextEditingController _emergencyNotesController;
  
  bool _isLoading = false;
  String? _selectedBloodType;
  bool _hasUnsavedChanges = false;

  final List<String> _bloodTypes = [
    'A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-', 'Unknown'
  ];

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadExistingHealthInfo();
    });
  }

  void _initializeControllers() {
    _bloodTypeController = TextEditingController();
    _allergiesController = TextEditingController();
    _medicationsController = TextEditingController();
    _conditionsController = TextEditingController();
    _emergencyNotesController = TextEditingController();

    // Add listeners to track changes
    _bloodTypeController.addListener(_onFormChanged);
    _allergiesController.addListener(_onFormChanged);
    _medicationsController.addListener(_onFormChanged);
    _conditionsController.addListener(_onFormChanged);
    _emergencyNotesController.addListener(_onFormChanged);
  }

  void _onFormChanged() {
    if (!_hasUnsavedChanges) {
      setState(() => _hasUnsavedChanges = true);
    }
  }

  void _loadExistingHealthInfo() {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.user?.healthInfo != null) {
      final healthInfo = userProvider.user!.healthInfo!;
      
      setState(() {
        _selectedBloodType = healthInfo['bloodType'] ?? '';
        _bloodTypeController.text = _selectedBloodType ?? '';
        _allergiesController.text = healthInfo['allergies'] ?? '';
        _medicationsController.text = healthInfo['medications'] ?? '';
        _conditionsController.text = healthInfo['conditions'] ?? '';
        _emergencyNotesController.text = healthInfo['emergencyNotes'] ?? '';
        _hasUnsavedChanges = false;
      });
    }
  }

  @override
  void dispose() {
    _bloodTypeController.dispose();
    _allergiesController.dispose();
    _medicationsController.dispose();
    _conditionsController.dispose();
    _emergencyNotesController.dispose();
    super.dispose();
  }

  Future<void> _saveHealthInfo() async {
    if (!_formKey.currentState!.validate()) return;

    Haptics.medium();
    setState(() => _isLoading = true);

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    
    final healthInfo = {
      'bloodType': _bloodTypeController.text,
      'allergies': _allergiesController.text,
      'medications': _medicationsController.text,
      'conditions': _conditionsController.text,
      'emergencyNotes': _emergencyNotesController.text,
      'lastUpdated': DateTime.now().toIso8601String(),
    };

    final success = await userProvider.updateUserProfile(healthInfo: healthInfo);

    if (success && mounted) {
      setState(() => _hasUnsavedChanges = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Health information saved successfully'),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: const EdgeInsets.all(16),
        ),
      );
      
      if (Navigator.canPop(context)) {
        Navigator.pop(context, true);
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(userProvider.error ?? 'Failed to save health information'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasUnsavedChanges) return true;
    
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('You have unsaved changes. Are you sure you want to leave?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Stay',
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    
    return result ?? false;
  }

  void _showClearConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all information'),
        content: const Text('Are you sure you want to clear all health information? This action cannot be undone.'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Haptics.medium();
              setState(() {
                _bloodTypeController.clear();
                _allergiesController.clear();
                _medicationsController.clear();
                _conditionsController.clear();
                _emergencyNotesController.clear();
                _selectedBloodType = null;
                _hasUnsavedChanges = true;
              });
              Navigator.pop(context);
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('All fields cleared'),
                  backgroundColor: Colors.orange.shade600,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  margin: const EdgeInsets.all(16),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _getBloodTypeInfo(String bloodType) {
    switch (bloodType) {
      case 'A+':
      case 'A-':
        return {
          'color': Colors.blue.shade600,
          'icon': Icons.bloodtype,
          'gradient': const [Color(0xFF2196F3), Color(0xFF1976D2)]
        };
      case 'B+':
      case 'B-':
        return {
          'color': Colors.green.shade600,
          'icon': Icons.bloodtype,
          'gradient': const [Color(0xFF4CAF50), Color(0xFF388E3C)]
        };
      case 'O+':
      case 'O-':
        return {
          'color': Colors.orange.shade600,
          'icon': Icons.bloodtype,
          'gradient': const [Color(0xFFFF9800), Color(0xFFF57C00)]
        };
      case 'AB+':
      case 'AB-':
        return {
          'color': Colors.purple.shade600,
          'icon': Icons.bloodtype,
          'gradient': const [Color(0xFF9C27B0), Color(0xFF7B1FA2)]
        };
      default:
        return {
          'color': Colors.grey.shade600,
          'icon': Icons.help,
          'gradient': [Colors.grey.shade400, Colors.grey.shade600]
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        return WillPopScope(
          onWillPop: _onWillPop,
          child: Scaffold(
            backgroundColor: Colors.grey.shade50,
            appBar: AppBar(
              title: const Text(
                'Health Information',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.grey.shade800,
                  size: 20,
                ),
                onPressed: () async {
                  if (await _onWillPop()) {
                    if (mounted) Navigator.pop(context);
                  }
                },
              ),
              actions: [
                if (userProvider.user?.hasHealthInfo ?? false)
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.clear_all_rounded,
                        color: Colors.grey.shade700,
                        size: 20,
                      ),
                    ),
                    onPressed: _showClearConfirmation,
                  ),
                const SizedBox(width: 8),
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveHealthInfo,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Save',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Medical Alert Header
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFFE53935).withOpacity(0.1),
                              const Color(0xFFE53935).withOpacity(0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFE53935).withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE53935).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.emergency_rounded,
                                color: Color(0xFFE53935),
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Emergency Medical Information',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Color(0xFFE53935),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'This critical information will be shared instantly with emergency services during an SOS alert',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Last updated indicator
                      if (userProvider.user?.hasHealthInfo ?? false)
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.update_rounded,
                                size: 16,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Last updated: ${userProvider.user!.formattedHealthLastUpdated}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Blood Type Section
                      _buildSectionTitle('Blood Type', Icons.bloodtype_rounded),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.shade200,
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: DropdownButtonFormField<String>(
                          value: _selectedBloodType,
                          hint: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              'Select blood type',
                              style: TextStyle(color: Colors.grey.shade500),
                            ),
                          ),
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          icon: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey.shade600),
                          items: _bloodTypes.map((type) {
                            final info = _getBloodTypeInfo(type);
                            return DropdownMenuItem(
                              value: type,
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: info['color'].withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      info['icon'],
                                      color: info['color'],
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    type,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedBloodType = value;
                              _bloodTypeController.text = value ?? '';
                            });
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Blood type is required';
                            }
                            return null;
                          },
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Allergies Section
                      _buildSectionTitle('Allergies', Icons.warning_amber_rounded),
                      const SizedBox(height: 12),
                      _buildAnimatedTextField(
                        controller: _allergiesController,
                        hint: 'e.g., Penicillin, Peanuts, Latex',
                        maxLines: 3,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please list your allergies';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 24),

                      // Current Medications
                      _buildSectionTitle('Current Medications', Icons.medication_rounded),
                      const SizedBox(height: 12),
                      _buildAnimatedTextField(
                        controller: _medicationsController,
                        hint: 'List medications you\'re currently taking',
                        maxLines: 3,
                      ),

                      const SizedBox(height: 24),

                      // Medical Conditions
                      _buildSectionTitle('Medical Conditions', Icons.health_and_safety_rounded),
                      const SizedBox(height: 12),
                      _buildAnimatedTextField(
                        controller: _conditionsController,
                        hint: 'e.g., Diabetes, Asthma, Heart disease',
                        maxLines: 3,
                      ),

                      const SizedBox(height: 24),

                      // Emergency Notes
                      _buildSectionTitle('Emergency Notes', Icons.note_alt_rounded),
                      const SizedBox(height: 12),
                      _buildAnimatedTextField(
                        controller: _emergencyNotesController,
                        hint: 'Additional information for first responders',
                        maxLines: 4,
                      ),

                      const SizedBox(height: 32),

                      // Save Button
                      Container(
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFFE53935),
                              const Color(0xFFC62828),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFE53935).withOpacity(0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveHealthInfo,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.save_rounded, size: 22),
                                    SizedBox(width: 8),
                                    Text(
                                      'Save Health Information',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFFE53935).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFFE53935)),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 300),
      tween: Tween(begin: 0, end: 1),
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: child,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade200,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(16),
          ),
          maxLines: maxLines,
          validator: validator,
          style: const TextStyle(fontSize: 15, height: 1.4),
        ),
      ),
    );
  }
}