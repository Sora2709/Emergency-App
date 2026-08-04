// widgets/service_card.dart
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:emergency_app/utils/haptics.dart';

class ServiceCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final String phone;
  final VoidCallback? onTap; // Optional custom onTap
  final bool showPhone; // Option to hide phone number
  final double? elevation; // Custom elevation

  const ServiceCard({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.phone,
    this.onTap,
    this.showPhone = true,
    this.elevation,
  });

  Future<void> _makePhoneCall() async {
    try {
      final Uri launchUri = Uri(
        scheme: 'tel',
        path: phone.replaceAll(RegExp(r'\s+'), ''), // Remove spaces from phone number
      );
      
      if (await canLaunchUrl(launchUri)) {
        Haptics.medium();
        await launchUrl(launchUri);
      } else {
        throw 'Could not launch $launchUri';
      }
    } catch (e) {
      debugPrint('Error making phone call: $e');
      // You might want to show a snackbar here
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap ?? _makePhoneCall,
        borderRadius: BorderRadius.circular(16),
        onTapDown: (_) => Haptics.light(), // Light haptic on tap down
        child: Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(16),
            boxShadow: elevation != null
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: elevation!,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon with badge (optional)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: 28,
                    ),
                  ),
                  // Optional phone indicator
                  if (showPhone)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.phone,
                          color: Colors.white,
                          size: 8,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              // Service label
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Color(0xFF1E2A38),
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              // Phone number (optional)
              if (showPhone) ...[
                const SizedBox(height: 4),
                Text(
                  phone,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Optional: Create a specialized emergency card for SOS
class EmergencyServiceCard extends StatelessWidget {
  final String label;
  final String phone;
  final bool isAvailable;

  const EmergencyServiceCard({
    super.key,
    required this.label,
    required this.phone,
    this.isAvailable = true,
  });

  @override
  Widget build(BuildContext context) {
    return ServiceCard(
      icon: Icons.warning,
      label: label,
      color: isAvailable ? const Color(0xFFE53935) : Colors.grey,
      phone: phone,
      showPhone: isAvailable,
      elevation: isAvailable ? 4 : 0,
    );
  }
}