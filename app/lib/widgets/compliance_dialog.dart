import 'package:faceswap_studio/core/constants/app_constants.dart';
import 'package:faceswap_studio/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

class ComplianceDialog extends StatefulWidget {
  const ComplianceDialog({
    super.key,
    required this.requireConfirmation,
  });

  final bool requireConfirmation;

  static Future<bool> show(
    BuildContext context, {
    bool requireConfirmation = true,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: !requireConfirmation,
      builder: (_) => ComplianceDialog(
        requireConfirmation: requireConfirmation,
      ),
    );
    return result ?? false;
  }

  @override
  State<ComplianceDialog> createState() => _ComplianceDialogState();
}

class _ComplianceDialogState extends State<ComplianceDialog> {
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    final canProceed = !widget.requireConfirmation || _checked;

    return PopScope(
      canPop: !widget.requireConfirmation,
      child: AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
        contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
        actionsPadding: const EdgeInsets.fromLTRB(22, 4, 22, 18),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                AppConstants.disclaimerTitle,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '仅限娱乐、学习与合法授权素材使用。请在使用前仔细阅读以下条款：',
                style: TextStyle(
                  color: AppColors.warning,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              ...AppConstants.disclaimerPoints.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${entry.key + 1}.',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.requireConfirmation) ...[
                const SizedBox(height: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _checked = !_checked),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _checked ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _checked,
                          activeColor: AppColors.primary,
                          checkColor: const Color(0xFF002029),
                          onChanged: (value) =>
                              setState(() => _checked = value ?? false),
                        ),
                        const Expanded(
                          child: Text(
                            '我已阅读并同意遵守上述合规与免责声明',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed:
                  canProceed ? () => Navigator.of(context).pop(true) : null,
              child: Text(widget.requireConfirmation ? '同意并进入' : '我已了解'),
            ),
          ),
        ],
      ),
    );
  }
}
