// routes.dart
import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/root_screen.dart';
import 'screens/home_screen.dart';
import 'screens/sos_screen.dart';
import 'screens/map_tracking_screen.dart';
import 'screens/nearby_services_screen.dart';
import 'screens/notification_screen.dart'; // This is now your notification screen
import 'screens/profile_screen.dart';
import 'screens/not_found_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/health_info_screen.dart';
import 'screens/emergency_contacts_screen.dart';
import 'screens/privacy_level_screen.dart';
import 'screens/terms_of_service_screen.dart';
import 'screens/privacy_policy_screen.dart';
import 'screens/contact_support_screen.dart';

// Note: If you still have a history_screen.dart file, uncomment this line:
// import 'screens/history_screen.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case '/login':
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case '/register':
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case '/app':
        return MaterialPageRoute(builder: (_) => const RootScreen());
      case '/app/home':
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case '/app/sos':
        return MaterialPageRoute(builder: (_) => const SOSScreen());
      case '/app/map':
        return MaterialPageRoute(builder: (_) => const MapTrackingScreen());
      case '/app/nearby':
        return MaterialPageRoute(builder: (_) => const NearbyServicesScreen());
      
      case '/app/notifications':
      case '/app/history': // Keep this for backward compatibility
        return MaterialPageRoute(builder: (_) => const NotificationScreen());
      
      case '/app/profile':
        return MaterialPageRoute(builder: (_) => const ProfileScreen());
      case '/app/settings':
        return MaterialPageRoute(builder: (_) => const SettingsScreen());
      case '/app/health-info':
        return MaterialPageRoute(builder: (_) => const HealthInfoScreen());
      case '/app/emergency-contacts':
        return MaterialPageRoute(builder: (_) => const EmergencyContactsScreen());
      case '/app/privacy-level':
        return MaterialPageRoute(builder: (_) => const PrivacyLevelScreen());
      case '/app/terms-of-service':
        return MaterialPageRoute(builder: (_) => const TermsOfServiceScreen());
      case '/app/privacy-policy':
        return MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen());
      case '/app/contact-support':
        return MaterialPageRoute(builder: (_) => const ContactSupportScreen());
      
      default:
        return MaterialPageRoute(
          builder: (_) => const NotFoundScreen(),
          settings: settings,
        );
    }
  }
}

// Optional: Add a navigation helper class
class AppNavigation {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String root = '/app';
  static const String home = '/app/home';
  static const String sos = '/app/sos';
  static const String map = '/app/map';
  static const String nearby = '/app/nearby';
  static const String notifications = '/app/notifications';
  static const String history = '/app/history'; // Keep for backward compatibility
  static const String profile = '/app/profile';
  static const String settings = '/app/settings';
  static const String healthInfo = '/app/health-info';
  static const String emergencyContacts = '/app/emergency-contacts';
  static const String privacyLevel = '/app/privacy-level';
  static const String termsOfService = '/app/terms-of-service';
  static const String privacyPolicy = '/app/privacy-policy';
  static const String contactSupport = '/app/contact-support';
}