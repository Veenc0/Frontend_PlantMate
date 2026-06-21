import 'package:flutter/material.dart';
import '../theme.dart';

class FAQSheet {
  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _FAQContent(),
    );
  }
}

class _FAQContent extends StatelessWidget {
  const _FAQContent();

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle bar
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.lightSage.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.help_outline,
                        color: AppColors.forest, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Help & FAQ',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.darkText)),
                        Text('Tap a question to expand',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  Semantics(
                    label: 'Close help',
                    button: true,
                    child: IconButton(
                      icon: const Icon(Icons.close),
                      color: AppColors.muted,
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // FAQ list
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: const [
                  _SectionHeader('Getting started'),
                  _FAQItem(
                    question: 'How do I add a new plant sensor?',
                    answer:
                        'Tap the green "Add Plant" button on the home screen. '
                        'Make sure your PlantMate sensor device is powered on — '
                        'it will broadcast a Bluetooth signal for the first few minutes. '
                        'Follow the on-screen steps to connect it to your WiFi and give it a name.',
                  ),
                  _FAQItem(
                    question: 'How do I identify a plant?',
                    answer:
                        'Open a device, tap on a sensor slot, then tap "Identify Plant". '
                        'You can take or upload a photo and the AI will identify the species '
                        'and set the ideal moisture thresholds automatically. '
                        'You can also enter the plant details manually.',
                  ),
                  _FAQItem(
                    question: 'How do I rename a device?',
                    answer:
                        'Open the device by tapping it on the home screen. '
                        'Tap the pencil ✏️ icon in the top-right corner to rename it. '
                        'The new name will sync across all devices.',
                  ),

                  _SectionHeader('Understanding the display'),
                  _FAQItem(
                    question: 'What do the moisture colours mean?',
                    answer:
                        '🟢 Green — Healthy. Moisture is in the ideal range.\n'
                        '🟠 Orange — Getting dry. Water your plant soon.\n'
                        '🔴 Red — Needs water now. The moisture is critically low.\n'
                        '🔵 Blue — Overwatered. Give it time to dry out.',
                  ),
                  _FAQItem(
                    question: 'What does "Sleeping" mean?',
                    answer:
                        'To save battery, the sensor device checks your plants periodically '
                        '(every 15 minutes by default) and sleeps in between. '
                        '"Sleeping · Xm ago" means it last reported X minutes ago and is '
                        'resting until the next check. This is completely normal.',
                  ),
                  _FAQItem(
                    question: 'What does "Offline" mean?',
                    answer:
                        'The device has not reported in over 3 minutes. This usually means:\n'
                        '• The device lost power\n'
                        '• It lost its WiFi connection\n'
                        '• It is out of range\n\n'
                        'Check that it is plugged in and your WiFi is working.',
                  ),

                  _SectionHeader('Managing plants & slots'),
                  _FAQItem(
                    question: 'How do I move a sensor to a different plant?',
                    answer:
                        'Open the device detail screen and tap the ⋮ (three dots) '
                        'on the slot you want to clear. Select "Remove plant" and confirm. '
                        'The slot becomes free and you can plug in your sensor elsewhere '
                        'and identify the new plant.',
                  ),
                  _FAQItem(
                    question: 'How does auto-watering work?',
                    answer:
                        'When moisture drops below the minimum threshold for a plant, '
                        'the connected pump runs for a set time to water it. '
                        'Auto-watering must be enabled per plant in the plant settings. '
                        'Make sure the pump tube is correctly placed in the pot.',
                  ),
                  _FAQItem(
                    question: 'How do I delete a device?',
                    answer:
                        'Open the device detail screen and tap the 🗑 (bin) icon '
                        'in the top-right corner. Confirm deletion. '
                        'Note: this only removes it from the app — the physical device '
                        'will re-appear if it is still powered and connects to WiFi.',
                  ),

                  _SectionHeader('Troubleshooting'),
                  _FAQItem(
                    question: 'My sensor shows wrong readings — what do I do?',
                    answer:
                        '• Make sure the sensor probe is fully inserted in the soil\n'
                        '• Avoid air pockets around the probe\n'
                        '• Do not submerge the sensor above the soil line\n'
                        '• Allow a few minutes after watering for readings to stabilise',
                  ),
                  _FAQItem(
                    question: 'How do I change the WiFi network?',
                    answer:
                        'Currently, changing WiFi requires a factory reset of the device. '
                        'Hold the reset button for 5 seconds until the indicator light '
                        'flashes — the device will enter setup mode and you can reconnect '
                        'it to a new network via the "Add Plant" flow.',
                  ),
                  _FAQItem(
                    question: 'The app is not finding my device during setup.',
                    answer:
                        '• Make sure Bluetooth is enabled on your phone\n'
                        '• Stay within 2–3 metres of the device during setup\n'
                        '• The device only broadcasts Bluetooth for the first few minutes '
                        'after powering on — try restarting it\n'
                        '• Make sure you have granted Bluetooth permission to the app',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 6),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.muted,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _FAQItem extends StatelessWidget {
  final String question;
  final String answer;

  const _FAQItem({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: question,
      hint: 'Double-tap to expand',
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        elevation: 0,
        color: Colors.grey[50],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey[200]!),
        ),
        child: Theme(
          // Remove the default divider inside ExpansionTile
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Text(
              question,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.darkText,
              ),
            ),
            iconColor: AppColors.forest,
            collapsedIconColor: AppColors.muted,
            children: [
              Text(
                answer,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.muted,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
