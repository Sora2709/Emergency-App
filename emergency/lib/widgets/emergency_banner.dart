import 'package:flutter/material.dart';

enum BannerType { warning, error, info }

class EmergencyBanner extends StatefulWidget {
  final String message;
  final BannerType type;
  final VoidCallback? onClose;

  const EmergencyBanner({
    super.key,
    required this.message,
    this.type = BannerType.warning,
    this.onClose,
  });

  @override
  State<EmergencyBanner> createState() => _EmergencyBannerState();
}

class _EmergencyBannerState extends State<EmergencyBanner> {
  bool _isVisible = true;

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) return const SizedBox.shrink();

    ColorScheme colors;
    switch (widget.type) {
      case BannerType.warning:
        colors = const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFFFFA000),
          onPrimary: Color(0xFF856404),
          secondary: Color(0xFFFFF3CD),
          onSecondary: Color(0xFF856404),
          error: Colors.transparent,
          onError: Colors.transparent,
          background: Color(0xFFFFF3CD),
          onBackground: Color(0xFF856404),
          surface: Color(0xFFFFF3CD),
          onSurface: Color(0xFF856404),
        );
        break;
      case BannerType.error:
        colors = const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFFE53935),
          onPrimary: Color(0xFF721C24),
          secondary: Color(0xFFF8D7DA),
          onSecondary: Color(0xFF721C24),
          error: Colors.transparent,
          onError: Colors.transparent,
          background: Color(0xFFF8D7DA),
          onBackground: Color(0xFF721C24),
          surface: Color(0xFFF8D7DA),
          onSurface: Color(0xFF721C24),
        );
        break;
      case BannerType.info:
        colors = const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFF17A2B8),
          onPrimary: Color(0xFF0C5460),
          secondary: Color(0xFFD1ECF1),
          onSecondary: Color(0xFF0C5460),
          error: Colors.transparent,
          onError: Colors.transparent,
          background: Color(0xFFD1ECF1),
          onBackground: Color(0xFF0C5460),
          surface: Color(0xFFD1ECF1),
          onSurface: Color(0xFF0C5460),
        );
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(left: BorderSide(color: colors.primary, width: 4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_rounded,
            color: colors.primary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.message,
              style: TextStyle(
                color: colors.onBackground,
                fontSize: 14,
              ),
            ),
          ),
          if (widget.onClose != null)
            GestureDetector(
              onTap: () {
                setState(() => _isVisible = false);
                widget.onClose!();
              },
              child: Icon(
                Icons.close,
                color: colors.onBackground,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}