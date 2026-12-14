import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:movcheck/theme/app_theme.dart';

// ─── GlassCard ────────────────────────────────────────────────────────────────
/// In light mode: milky-white frosted card with a gentle drop shadow.
/// In dark mode: translucent dark panel with subtle border.
class GlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double blurSigma;
  final Color? accentColor; // only used in dark mode subtly
  final VoidCallback? onTap;
  final double? width;
  final double? height;

  const GlassCard({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.padding,
    this.margin,
    this.blurSigma = 16,
    this.accentColor,
    this.onTap,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        margin: margin,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: isDark ? blurSigma : 0,
              sigmaY: isDark ? blurSigma : 0,
            ),
            child: Container(
              padding: padding ?? const EdgeInsets.all(16),
              decoration: GlassStyle.decoration(
                isDark: isDark,
                borderRadius: borderRadius,
                // pass accent only in dark mode
                accentColor: isDark ? accentColor : null,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── GlassButton ─────────────────────────────────────────────────────────────
/// In light mode: solid accent fill, no glow — clean & flat.
/// In dark mode: gentle glow shadow with the same gradient.
class GlassButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final AccentPalette accent;
  final double width;
  final double height;
  final Widget? icon;
  final bool loading;
  final Color? errorColor;

  const GlassButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.accent,
    this.width = double.infinity,
    this.height = 52,
    this.icon,
    this.loading = false,
    this.errorColor,
  });

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = widget.errorColor ?? widget.accent.primary;
    final secondary = widget.errorColor != null
        ? widget.errorColor!.withValues(alpha: 0.80)
        : widget.accent.secondary;

    return AnimatedBuilder(
      animation: _scale,
      builder: (_, __) => Transform.scale(
        scale: _scale.value,
        child: GestureDetector(
          onTapDown: (_) => _ctrl.forward(),
          onTapUp: (_) {
            _ctrl.reverse();
            if (!widget.loading) widget.onTap?.call();
          },
          onTapCancel: () => _ctrl.reverse(),
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [primary, secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              // Only show glow in dark mode
              boxShadow: isDark
                  ? [
                      BoxShadow(
                        color: primary.withValues(alpha: 0.30),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Center(
              child: widget.loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[
                          widget.icon!,
                          const SizedBox(width: 8),
                        ],
                        Text(
                          widget.label,
                          style: const TextStyle(
                            fontFamily: 'ClashDisplay',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.0,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
