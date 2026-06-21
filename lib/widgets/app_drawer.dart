import 'package:flutter/material.dart';
import '../theme.dart';
import 'faq_sheet.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Drawer(
      width: screenWidth * 0.62,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/Gemini_Generated_Image_kv8r7rkv8r7rkv8r.png',
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'PlantMate',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkText,
                      ),
                    ),
                  ),
                  Semantics(
                    label: 'Close menu',
                    button: true,
                    child: IconButton(
                      icon: const Icon(Icons.close, size: 22),
                      color: AppColors.muted,
                      tooltip: 'Close menu',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),
            const SizedBox(height: 8),

            // Menu items
            _DrawerItem(
              icon: Icons.help_outline,
              label: 'How to Use',
              description: 'Tips & guidance',
              onTap: () {
                Navigator.of(context).pop();
                FAQSheet.show(context);
              },
            ),
            _DrawerItem(
              icon: Icons.info_outline,
              label: 'About PlantMate',
              description: 'Version & mission',
              onTap: () {
                Navigator.of(context).pop();
                _showAboutDialog(context);
              },
            ),
            _DrawerItem(
              icon: Icons.mail_outline,
              label: 'Contact Support',
              description: 'Get help from us',
              onTap: () {
                Navigator.of(context).pop();
                _showContactDialog(context);
              },
            ),
            _DrawerItem(
              icon: Icons.privacy_tip_outlined,
              label: 'Privacy Policy',
              description: 'How we handle data',
              onTap: () {
                Navigator.of(context).pop();
                _showPrivacyDialog(context);
              },
            ),

            const Spacer(),
            const Divider(height: 1),

            // Version footer
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Text(
                'PlantMate v1.0.0\n© 2026 PlantMate',
                style: TextStyle(fontSize: 11, color: Colors.grey[400], height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.lightSage.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.eco, color: AppColors.forest, size: 20),
            ),
            const SizedBox(width: 10),
            const Text('About PlantMate'),
          ],
        ),
        content: const Text(
          'PlantMate helps you monitor your plants\' moisture and temperature in real time, '
          'with automatic watering and smart alerts.\n\n'
          'Built with care for plant lovers who want their green friends to thrive — '
          'even when they\'re busy or away.\n\n'
          'Version 1.0.0',
          style: TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showContactDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Contact Support'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Having trouble? We\'re happy to help.',
              style: TextStyle(height: 1.5),
            ),
            const SizedBox(height: 16),
            _ContactRow(icon: Icons.mail_outline, text: 'support@plantmate.app'),
            const SizedBox(height: 8),
            _ContactRow(icon: Icons.schedule, text: 'Mon–Fri, 9:00–17:00'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text(
            'Your data is stored securely in your own Firebase account. '
            'PlantMate does not sell, share, or access your personal data.\n\n'
            '• Sensor readings are stored in your private database\n'
            '• Photos are stored in your private Firebase Storage\n'
            '• We do not collect usage analytics\n'
            '• You can delete all your data at any time from the app\n\n'
            'For questions, contact support@plantmate.app',
            style: TextStyle(height: 1.6),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      hint: description,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 22, color: AppColors.forest),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkText)),
                    Text(description,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: Colors.grey[300]),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ContactRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.muted),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 13, color: AppColors.darkText)),
      ],
    );
  }
}
