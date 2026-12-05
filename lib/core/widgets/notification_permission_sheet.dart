import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sooq/core/services/notifications/push_notification_service.dart';
import 'package:sooq/core/theme/app_colors.dart';
import 'package:sooq/core/theme/app_text_styles.dart';
import 'package:sooq/core/utils/custom_button.dart';
import 'package:sooq/core/utils/custom_text.dart';
import 'package:sooq/core/utils/di/get_it.dart';

/// Asks for notification permission at a moment that makes sense: right after
/// the customer placed an order, with a short explanation first.
abstract final class NotificationPermissionSheet {
  static const String _dismissedKey = 'push_prompt_dismissed';

  static Future<void> showIfNeeded(BuildContext context) async {
    try {
      final push = getIt<PushNotificationService>();
      final prefs = await SharedPreferences.getInstance();

      // Asked before and declined: do not nag.
      if (prefs.getBool(_dismissedKey) ?? false) return;

      // Already allowed (or blocked in the system settings): nothing to ask.
      final status = await push.permissionStatus();
      if (status != AuthorizationStatus.notDetermined || !context.mounted) return;

      final accepted = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: AppColors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => const _PromptContent(),
      );

      if (accepted == true) {
        await push.requestPermission();
      } else {
        await prefs.setBool(_dismissedKey, true);
      }
    } catch (e) {
      debugPrint('Notification prompt skipped: $e');
    }
  }
}

class _PromptContent extends StatelessWidget {
  const _PromptContent();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: AppColors.primary,
                size: 36,
              ),
            ),
            const Gap(20),
            const CustomText(text: 'Stay updated', style: AppTextStyles.titleLarge),
            const Gap(8),
            const CustomText(
              text:
                  'Get a notification when your order is confirmed, on its way and delivered.',
              maxLines: 3,
              align: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            const Gap(24),
            SizedBox(
              width: double.infinity,
              child: CustomButton(
                radius: 16,
                padding: const EdgeInsets.symmetric(vertical: 14),
                onPressed: () => Navigator.of(context).pop(true),
                child: const CustomText(
                  text: 'Turn on notifications',
                  align: TextAlign.center,
                  style: AppTextStyles.button,
                ),
              ),
            ),
            const Gap(4),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not now'),
            ),
          ],
        ),
      ),
    );
  }
}
