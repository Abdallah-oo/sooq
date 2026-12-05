import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:sooq/core/theme/app_colors.dart';
import 'package:sooq/core/theme/app_text_styles.dart';
import 'package:sooq/core/utils/custom_text.dart';

/// Glass banner at the TOP of the screen for push notifications that arrive
/// while the app is open (the system shows nothing in that case).
///
/// Tap = run [onTap]; swipe up or the close button = dismiss; it also hides
/// itself after a few seconds. Only one banner is visible at a time, and it
/// does not touch the snackbars.
abstract final class InAppBanner {
  static OverlayEntry? _entry;
  static GlobalKey<_BannerCardState>? _key;
  static Timer? _timer;

  static void show(
    OverlayState overlay, {
    required String title,
    required String body,
    IconData icon = Icons.notifications_active_rounded,
    VoidCallback? onTap,
    Duration duration = const Duration(seconds: 5),
  }) {
    _removeNow(); // a newer notification replaces the previous one

    final key = GlobalKey<_BannerCardState>();
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 50, 16, 0),
            child: _BannerCard(
              key: key,
              title: title,
              body: body,
              icon: icon,
              onTap: () {
                dismiss();
                onTap?.call();
              },
              onClose: dismiss,
            ),
          ),
        ),
      ),
    );

    _entry = entry;
    _key = key;
    overlay.insert(entry);
    _timer = Timer(duration, dismiss);
  }

  /// Slides the banner out, then removes it.
  static Future<void> dismiss() async {
    _timer?.cancel();
    _timer = null;

    final entry = _entry;
    final state = _key?.currentState;
    _entry = null;
    _key = null;
    if (entry == null) return;

    await state?.hide();
    if (entry.mounted) entry.remove();
  }

  static void _removeNow() {
    _timer?.cancel();
    _timer = null;

    final entry = _entry;
    _entry = null;
    _key = null;
    if (entry != null && entry.mounted) entry.remove();
  }
}

class _BannerCard extends StatefulWidget {
  const _BannerCard({
    super.key,
    required this.title,
    required this.body,
    required this.icon,
    required this.onTap,
    required this.onClose,
  });

  final String title;
  final String body;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  State<_BannerCard> createState() => _BannerCardState();
}

class _BannerCardState extends State<_BannerCard> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    reverseDuration: const Duration(milliseconds: 260),
  );

  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -1.4),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
  );

  late final Animation<double> _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  Future<void> hide() async {
    if (mounted) await _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slide,
      child: FadeTransition(
        opacity: _fade,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          // Swipe up to dismiss, like a system notification.
          onVerticalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) < -150) widget.onClose();
          },
          child: Material(
            type: MaterialType.transparency,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                    boxShadow: AppColors.shadowMd,
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 44,
                        width: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(widget.icon, color: AppColors.primary, size: 24),
                      ),
                      const Gap(12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomText(
                              text: widget.title,
                              style: AppTextStyles.titleSmall.copyWith(color: Colors.white),
                            ),
                            if (widget.body.isNotEmpty) ...[
                              const Gap(2),
                              CustomText(
                                text: widget.body,
                                maxLines: 2,
                                style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey100),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const Gap(8),
                      GestureDetector(
                        onTap: widget.onClose,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, size: 16, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
