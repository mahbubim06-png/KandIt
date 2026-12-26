import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';

/// Outlined button with a Google "G" mark matching KandIt's button system.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.label = 'Continue with Google',
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final String label;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return KanditButton.outlined(
      label: label,
      isLoading: isLoading,
      leadingIcon: const SizedBox(
        width: 18,
        height: 18,
        child: CustomPaint(painter: _GoogleLogoPainter()),
      ),
      onPressed: onPressed,
    );
  }
}

/// Subtle horizontal divider separating email/password form from social sign-in.
class AuthMethodDivider extends StatelessWidget {
  const AuthMethodDivider({super.key, this.label = 'or'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
          ),
        ),
        const Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = size.width * 0.2;
    final rect = Rect.fromCircle(
      center: center,
      radius: (size.width - stroke) / 2,
    );

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    const red = Color(0xFFEA4335);
    const yellow = Color(0xFFFBBC05);
    const green = Color(0xFF34A853);
    const blue = Color(0xFF4285F4);

    canvas.drawArc(rect, -math.pi * 0.85, math.pi * 0.65, false, arcPaint(red));
    canvas.drawArc(
      rect,
      math.pi * 0.78,
      math.pi * 0.38,
      false,
      arcPaint(yellow),
    );
    canvas.drawArc(
      rect,
      math.pi * 0.16,
      math.pi * 0.64,
      false,
      arcPaint(green),
    );
    canvas.drawArc(rect, -0.05, math.pi * 0.26, false, arcPaint(blue));

    final barPaint = Paint()
      ..color = blue
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx,
        center.dy - stroke / 2,
        size.width / 2 - stroke * 0.05,
        stroke,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
