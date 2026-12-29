import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../domain/entities/enums.dart';
import 'app_icons.dart';
import 'app_theme.dart';

/// Full-bleed atmospheric top gradient header strictly driven by Material 3
/// Expressive adaptive [ColorScheme] roles. Dissolves seamlessly into the
/// scaffold background color with zero hard seam.
class HorizonStageHeader extends StatelessWidget {
  const HorizonStageHeader({
    super.key,
    required this.accentColor,
    required this.child,
    this.secondaryAccentColor,
    this.glowAlignment = const Alignment(0.75, 0.25),
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
    this.reducedMotion = false,
  });

  final Color accentColor;
  final Color? secondaryAccentColor;
  final Alignment glowAlignment;
  final EdgeInsetsGeometry padding;
  final bool reducedMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topInset = MediaQuery.paddingOf(context).top;
    final surface = Theme.of(context).scaffoldBackgroundColor;
    final secondary = secondaryAccentColor ?? accentColor;

    final topAlpha = isDark ? 0.36 : 0.24;
    final effectiveGlowAlignment = Alignment(
      glowAlignment.x,
      math.min(glowAlignment.y - 0.30, 0.05),
    );

    return AnimatedContainer(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color.alphaBlend(accentColor.withValues(alpha: topAlpha), surface),
            Color.alphaBlend(
              accentColor.withValues(alpha: topAlpha * 0.68),
              surface,
            ),
            Color.alphaBlend(
              secondary.withValues(alpha: topAlpha * 0.34),
              surface,
            ),
            Color.alphaBlend(
              secondary.withValues(alpha: topAlpha * 0.13),
              surface,
            ),
            Color.alphaBlend(
              secondary.withValues(alpha: topAlpha * 0.03),
              surface,
            ),
            surface,
          ],
          stops: const <double>[0.0, 0.22, 0.45, 0.68, 0.86, 1.0],
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: effectiveGlowAlignment,
                    radius: 1.0,
                    colors: <Color>[
                      secondary.withValues(alpha: isDark ? 0.28 : 0.18),
                      accentColor.withValues(alpha: isDark ? 0.12 : 0.07),
                      accentColor.withValues(alpha: isDark ? 0.03 : 0.015),
                      Colors.transparent,
                    ],
                    stops: const <double>[0.0, 0.38, 0.72, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // Seamless bottom dissolve scrim so the bloom never clips against
          // the scaffold background color.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      surface.withValues(alpha: 0.0),
                      surface.withValues(alpha: 0.0),
                      surface.withValues(alpha: 0.14),
                      surface.withValues(alpha: 0.42),
                      surface.withValues(alpha: 0.74),
                      surface.withValues(alpha: 0.94),
                      surface,
                    ],
                    stops: const <double>[
                      0.0,
                      0.34,
                      0.52,
                      0.68,
                      0.82,
                      0.93,
                      1.0,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );
  }
}

/// Material 3 Expressive tonal circular icon button floating over the header.
class HorizonGlassButton extends StatelessWidget {
  const HorizonGlassButton({
    super.key,
    this.icon,
    this.customIcon,
    required this.onPressed,
    this.tooltip,
    this.accentColor,
  }) : assert(icon != null || customIcon != null);

  final IconData? icon;
  final AppIconGlyph? customIcon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fgColor = onPressed == null
        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.4)
        : (accentColor ?? colorScheme.onSurface);

    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: colorScheme.surfaceContainerHigh,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: customIcon != null
                  ? AppIcon(customIcon!, size: 20, color: fgColor)
                  : Icon(icon, size: 20, color: fgColor),
            ),
          ),
        ),
      ),
    );
  }
}

/// Borderless Material 3 Expressive tonal container surface.
class HorizonPanel extends StatelessWidget {
  const HorizonPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 28,
    this.accentColor,
    this.solidAccent = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? accentColor;
  final bool solidAccent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(borderRadius);

    final Color bg;
    if (solidAccent && accentColor != null) {
      bg = accentColor!;
    } else if (accentColor != null) {
      bg = Color.alphaBlend(
        accentColor!.withValues(alpha: 0.14),
        colorScheme.surfaceContainerLow,
      );
    } else {
      bg = colorScheme.surfaceContainerLow;
    }

    return Material(
      color: bg,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Padding(padding: padding, child: child),
            )
          : Padding(padding: padding, child: child),
    );
  }
}

/// Material 3 Expressive section title with optional micro-subtitle & trailing action.
class HorizonSectionLabel extends StatelessWidget {
  const HorizonSectionLabel({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: colorScheme.onSurface,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  subtitle!.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        letterSpacing: 0.7,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

/// Adaptive Material 3 Expressive horizontal spectrum indicator using strictly
/// [ColorScheme] roles (`secondary` → `primary` → `tertiary` → `error`).
class HorizonSpectrumBar extends StatelessWidget {
  const HorizonSpectrumBar({
    super.key,
    required this.value,
    required this.activeColor,
    this.targetCenter = 0.5,
    this.reducedMotion = false,
    this.leftLabel,
    this.centerLabel,
    this.rightLabel,
  });

  final double value;
  final Color activeColor;
  final double targetCenter;
  final bool reducedMotion;
  final String? leftLabel;
  final String? centerLabel;
  final String? rightLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final clamped = value.clamp(0.04, 0.96);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: 36,
          width: double.infinity,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: clamped),
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            builder: (context, animatedPos, _) {
              return CustomPaint(
                painter: _SpectrumBarPainter(
                  position: animatedPos,
                  targetCenter: targetCenter.clamp(0.2, 0.8),
                  activeColor: activeColor,
                  spectrumColors: <Color>[
                    AppTheme.colorForNormScheme(NormStatus.low, colorScheme),
                    AppTheme.colorForNormScheme(NormStatus.normal, colorScheme),
                    AppTheme.colorForNormScheme(NormStatus.high, colorScheme),
                    AppTheme.colorForNormScheme(
                      NormStatus.veryHigh,
                      colorScheme,
                    ),
                  ],
                  bracketColor: colorScheme.outline,
                  thumbRingColor: colorScheme.surfaceContainerLowest,
                ),
              );
            },
          ),
        ),
        if (leftLabel != null || centerLabel != null || rightLabel != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  leftLabel ?? '',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                Text(
                  centerLabel ?? '',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                ),
                Text(
                  rightLabel ?? '',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SpectrumBarPainter extends CustomPainter {
  _SpectrumBarPainter({
    required this.position,
    required this.targetCenter,
    required this.activeColor,
    required this.spectrumColors,
    required this.bracketColor,
    required this.thumbRingColor,
  });

  final double position;
  final double targetCenter;
  final Color activeColor;
  final List<Color> spectrumColors;
  final Color bracketColor;
  final Color thumbRingColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const barHeight = 8.0;
    final barRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, cy - barHeight / 2, size.width - 16, barHeight),
      const Radius.circular(999),
    );

    final gradientPaint = Paint()
      ..shader = LinearGradient(
        colors: spectrumColors,
      ).createShader(barRect.outerRect);
    canvas.drawRRect(barRect, gradientPaint);

    final usableWidth = size.width - 16;
    final zoneHalf = usableWidth * 0.14;
    final zoneCenterX = 8 + usableWidth * targetCenter;
    final leftBracketX = (zoneCenterX - zoneHalf).clamp(12.0, size.width - 24.0);
    final rightBracketX = (zoneCenterX + zoneHalf).clamp(24.0, size.width - 12.0);
    final bracketPaint = Paint()
      ..color = bracketColor
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    for (final bx in <double>[leftBracketX, rightBracketX]) {
      canvas.drawLine(Offset(bx, cy - 11), Offset(bx, cy + 11), bracketPaint);
    }

    // M3 Expressive pill handle thumb
    final thumbX = 8 + usableWidth * position;
    canvas.drawCircle(
      Offset(thumbX, cy),
      13,
      Paint()..color = activeColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      Offset(thumbX, cy),
      9.0,
      Paint()..color = thumbRingColor,
    );
    canvas.drawCircle(
      Offset(thumbX, cy),
      6.0,
      Paint()..color = activeColor,
    );
  }

  @override
  bool shouldRepaint(covariant _SpectrumBarPainter oldDelegate) {
    return oldDelegate.position != position ||
        oldDelegate.targetCenter != targetCenter ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.bracketColor != bracketColor ||
        oldDelegate.thumbRingColor != thumbRingColor;
  }
}

/// Adaptive Material 3 Expressive linear stage bar with `[Optimal]` tick brackets.
class HorizonStageBar extends StatelessWidget {
  const HorizonStageBar({
    super.key,
    required this.progress,
    required this.status,
    this.optimalStart = 0.25,
    this.optimalEnd = 0.68,
    this.height = 10,
  });

  final double progress;
  final NormStatus status;
  final double optimalStart;
  final double optimalEnd;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final barColor = AppTheme.colorForNormScheme(status, colorScheme);

    return SizedBox(
      height: height + 6,
      width: double.infinity,
      child: CustomPaint(
        painter: _StageBarPainter(
          progress: progress.clamp(0.05, 1.0),
          barColor: barColor,
          trackColor: colorScheme.surfaceContainerHighest,
          bracketColor: colorScheme.outline.withValues(alpha: 0.65),
          optimalStart: optimalStart,
          optimalEnd: optimalEnd,
          barHeight: height,
        ),
      ),
    );
  }
}

class _StageBarPainter extends CustomPainter {
  _StageBarPainter({
    required this.progress,
    required this.barColor,
    required this.trackColor,
    required this.bracketColor,
    required this.optimalStart,
    required this.optimalEnd,
    required this.barHeight,
  });

  final double progress;
  final Color barColor;
  final Color trackColor;
  final Color bracketColor;
  final double optimalStart;
  final double optimalEnd;
  final double barHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final top = (size.height - barHeight) / 2;
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, top, size.width, barHeight),
      Radius.circular(barHeight / 2),
    );
    canvas.drawRRect(trackRect, Paint()..color = trackColor);

    final fillWidth = math.max(barHeight, size.width * progress);
    final fillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, top, fillWidth, barHeight),
      Radius.circular(barHeight / 2),
    );
    canvas.drawRRect(fillRect, Paint()..color = barColor);

    final tickPaint = Paint()
      ..color = bracketColor
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final x1 = size.width * optimalStart;
    final x2 = size.width * optimalEnd;
    canvas.drawLine(Offset(x1, 0), Offset(x1, size.height), tickPaint);
    canvas.drawLine(Offset(x2, 0), Offset(x2, size.height), tickPaint);
  }

  @override
  bool shouldRepaint(covariant _StageBarPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.barColor != barColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.bracketColor != bracketColor;
  }
}

/// Solid opaque Material 3 Expressive stadium pill container used by the
/// floating toolbar navigation bar (`surfaceContainerHigh`, zero border stroke,
/// soft shadow matching `HorizontalFloatingToolbar`).
class HorizonFrostedCapsule extends StatelessWidget {
  const HorizonFrostedCapsule({
    super.key,
    required this.child,
    this.borderRadius = 999,
  });

  final Widget child;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: colorScheme.surfaceContainerHigh,
      elevation: isDark ? 6 : 4,
      shadowColor: colorScheme.shadow.withValues(alpha: isDark ? 0.45 : 0.18),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
