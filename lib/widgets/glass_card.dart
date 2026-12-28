import 'package:flutter/material.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    required this.isLight,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.backgroundColor,
    this.radius = 24,
  });

  final Widget child;
  final bool isLight;
  final EdgeInsets padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ??
        (isLight ? Colors.white.withValues(alpha: .95) : Colors.white.withValues(alpha: .045));
    final border = borderColor ??
        (isLight ? const Color(0xFFE2E8F0) : Colors.white.withValues(alpha: .10));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isLight ? .035 : .22),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}
