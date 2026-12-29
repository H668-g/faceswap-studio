import 'dart:io';

import 'package:faceswap_studio/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

class BeforeAfterSlider extends StatefulWidget {
  const BeforeAfterSlider({
    super.key,
    required this.beforeImagePath,
    required this.afterImagePath,
  });

  final String beforeImagePath;
  final String afterImagePath;

  @override
  State<BeforeAfterSlider> createState() => _BeforeAfterSliderState();
}

class _BeforeAfterSliderState extends State<BeforeAfterSlider> {
  double _split = 0.5;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final dividerX = (width * _split).clamp(0.0, width);

        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            if (width <= 0) return;
            setState(() {
              _split = ((dividerX + details.delta.dx) / width).clamp(0.04, 0.96);
            });
          },
          onTapDown: (details) {
            if (width <= 0) return;
            setState(() {
              _split = (details.localPosition.dx / width).clamp(0.04, 0.96);
            });
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Full "After" image (base layer)
                Image.file(
                  File(widget.afterImagePath),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Text('结果图加载失败'),
                  ),
                ),
                // Clipped "Before" image (left portion)
                ClipRect(
                  clipper: _LeftClipper(widthFraction: _split),
                  child: Image.file(
                    File(widget.beforeImagePath),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Text('原图加载失败'),
                    ),
                  ),
                ),
                // Vertical glowing divider
                Positioned(
                  left: dividerX - 1,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 2,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.65),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
                // Draggable knob
                Positioned(
                  left: dividerX - 18,
                  top: (constraints.maxHeight / 2) - 18,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated.withValues(alpha: 0.95),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.compare_arrows_rounded,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ),
                ),
                // Corner labels
                const Positioned(
                  left: 12,
                  top: 12,
                  child: _LabelBadge(text: '原图 BEFORE', isAccent: false),
                ),
                const Positioned(
                  right: 12,
                  top: 12,
                  child: _LabelBadge(text: '结果 AFTER', isAccent: true),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LeftClipper extends CustomClipper<Rect> {
  const _LeftClipper({required this.widthFraction});

  final double widthFraction;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(0, 0, size.width * widthFraction, size.height);
  }

  @override
  bool shouldReclip(covariant _LeftClipper oldClipper) {
    return oldClipper.widthFraction != widthFraction;
  }
}

class _LabelBadge extends StatelessWidget {
  const _LabelBadge({
    required this.text,
    required this.isAccent,
  });

  final String text;
  final bool isAccent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isAccent
            ? AppColors.primary.withValues(alpha: 0.85)
            : Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isAccent
              ? AppColors.primary
              : Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isAccent ? const Color(0xFF002029) : Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
