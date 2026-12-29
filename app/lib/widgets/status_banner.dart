import 'package:faceswap_studio/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

enum BannerTone { info, success, warning, error }

class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.tone,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final BannerTone tone;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  Color get _color {
    return switch (tone) {
      BannerTone.info => AppColors.primary,
      BannerTone.success => AppColors.success,
      BannerTone.warning => AppColors.warning,
      BannerTone.error => AppColors.error,
    };
  }

  IconData get _icon {
    return switch (tone) {
      BannerTone.info => Icons.info_outline_rounded,
      BannerTone.success => Icons.check_circle_outline_rounded,
      BannerTone.warning => Icons.warning_amber_rounded,
      BannerTone.error => Icons.error_outline_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: color,
                visualDensity: VisualDensity.compact,
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}
