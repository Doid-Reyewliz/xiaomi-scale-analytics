import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Bespoke Material 3 Expressive custom vector glyphs for Xiaomi Scale Analytics.
/// All glyphs share a unified 24×24 optical grid, rounded caps/joins, and soft
/// squircle geometry matching `Google Sans Flex (ROND = 100)` and the app logo.
enum AppIconGlyph {
  // Navigation (outlined + filled/duotone active variants)
  dashboard,
  scale,
  analytics,
  exportReport,
  profile,

  // Body Composition & Biometrics
  bodyFat,
  muscle,
  water,
  bone,
  bmi,
  visceralFat,
  bmr,
  activity,

  // Header & Utility Actions
  history,
  bindkey,
  soundOn,
  soundOff,
  healthConnect,
  backup,
  add,
  addProfile,
}

/// Renders a crisp resolution-independent custom vector icon from [AppIconGlyph].
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.glyph, {
    super.key,
    this.size = 22,
    this.color,
    this.filled = false,
    this.strokeWidth = 1.9,
  });

  final AppIconGlyph glyph;
  final double size;
  final Color? color;
  final bool filled;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _AppIconPainter(
          glyph: glyph,
          color: effectiveColor,
          filled: filled,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _AppIconPainter extends CustomPainter {
  _AppIconPainter({
    required this.glyph,
    required this.color,
    required this.filled,
    required this.strokeWidth,
  });

  final AppIconGlyph glyph;
  final Color color;
  final bool filled;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 24.0;
    canvas.save();
    canvas.scale(scale, scale);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final softFill = Paint()
      ..color = color.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;

    switch (glyph) {
      case AppIconGlyph.dashboard:
        _drawDashboard(canvas, stroke, fill, softFill);
      case AppIconGlyph.scale:
        _drawScale(canvas, stroke, fill, softFill);
      case AppIconGlyph.analytics:
        _drawAnalytics(canvas, stroke, fill, softFill);
      case AppIconGlyph.exportReport:
        _drawExport(canvas, stroke, fill, softFill);
      case AppIconGlyph.profile:
        _drawProfile(canvas, stroke, fill, softFill);
      case AppIconGlyph.bodyFat:
        _drawBodyFat(canvas, stroke, fill, softFill);
      case AppIconGlyph.muscle:
        _drawMuscle(canvas, stroke, fill, softFill);
      case AppIconGlyph.water:
        _drawWater(canvas, stroke, fill, softFill);
      case AppIconGlyph.bone:
        _drawBone(canvas, stroke, fill, softFill);
      case AppIconGlyph.bmi:
        _drawBmi(canvas, stroke, fill, softFill);
      case AppIconGlyph.visceralFat:
        _drawVisceralFat(canvas, stroke, fill, softFill);
      case AppIconGlyph.bmr:
        _drawBmr(canvas, stroke, fill, softFill);
      case AppIconGlyph.activity:
        _drawActivity(canvas, stroke, fill, softFill);
      case AppIconGlyph.history:
        _drawHistory(canvas, stroke, fill);
      case AppIconGlyph.bindkey:
        _drawBindkey(canvas, stroke, fill, softFill);
      case AppIconGlyph.soundOn:
        _drawSoundOn(canvas, stroke, fill, softFill);
      case AppIconGlyph.soundOff:
        _drawSoundOff(canvas, stroke, softFill);
      case AppIconGlyph.healthConnect:
        _drawHealthConnect(canvas, stroke, fill, softFill);
      case AppIconGlyph.backup:
        _drawBackup(canvas, stroke, softFill);
      case AppIconGlyph.add:
        _drawAdd(canvas, stroke);
      case AppIconGlyph.addProfile:
        _drawAddProfile(canvas, stroke, softFill);
    }

    canvas.restore();
  }

  /// Asymmetric 4-tile M3 Expressive Bento Dashboard icon.
  void _drawDashboard(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    final tl = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3.2, 3.2, 7.6, 9.6),
      const Radius.circular(2.6),
    );
    final tr = RRect.fromRectAndRadius(
      const Rect.fromLTWH(13.2, 3.2, 7.6, 6.0),
      const Radius.circular(2.6),
    );
    final bl = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3.2, 15.2, 7.6, 5.6),
      const Radius.circular(2.6),
    );
    final br = RRect.fromRectAndRadius(
      const Rect.fromLTWH(13.2, 11.6, 7.6, 9.2),
      const Radius.circular(2.6),
    );

    if (filled) {
      canvas.drawRRect(tl, fill);
      canvas.drawRRect(br, fill);
      canvas.drawRRect(tr, softFill);
      canvas.drawRRect(bl, softFill);
      canvas.drawRRect(tr, stroke..strokeWidth = 1.6);
      canvas.drawRRect(bl, stroke);
    } else {
      canvas.drawRRect(tl, stroke);
      canvas.drawRRect(tr, stroke);
      canvas.drawRRect(bl, stroke);
      canvas.drawRRect(br, stroke);
    }
  }

  /// Signature minimalist smart scale matching the app's launcher logo:
  /// rounded squircle body + top pill dial window + precision needle.
  void _drawScale(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3.0, 3.0, 18.0, 18.0),
      const Radius.circular(5.0),
    );
    final dial = RRect.fromRectAndRadius(
      const Rect.fromLTWH(6.8, 5.8, 10.4, 4.8),
      const Radius.circular(2.4),
    );

    if (filled) {
      canvas.drawRRect(body, softFill);
      canvas.drawRRect(body, stroke);
      canvas.drawRRect(dial, fill);
      // Cutout-feel high-contrast needle inside dial via subtle arc + tick below
      final arcPath = Path()
        ..moveTo(8.5, 16.4)
        ..quadraticBezierTo(12.0, 13.8, 15.5, 16.4);
      canvas.drawPath(arcPath, stroke..strokeWidth = 1.8);
      canvas.drawCircle(const Offset(12.0, 16.4), 1.4, fill);
    } else {
      canvas.drawRRect(body, stroke);
      canvas.drawRRect(dial, stroke..strokeWidth = 1.6);
      canvas.drawLine(
        const Offset(12.0, 9.6),
        const Offset(13.8, 7.2),
        stroke..strokeWidth = 1.6,
      );
      canvas.drawCircle(const Offset(12.0, 9.6), 1.0, fill);
    }
  }

  /// Smooth biometric trend curve with glowing endpoint node.
  void _drawAnalytics(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    final wave = Path()
      ..moveTo(3.5, 16.2)
      ..cubicTo(6.5, 16.2, 7.4, 11.4, 10.2, 12.2)
      ..cubicTo(13.0, 13.0, 13.6, 15.4, 16.2, 12.4)
      ..cubicTo(17.6, 10.8, 18.4, 8.6, 20.0, 7.8);

    if (filled) {
      final area = Path.from(wave)
        ..lineTo(20.0, 19.5)
        ..lineTo(3.5, 19.5)
        ..close();
      canvas.drawPath(area, softFill);
      canvas.drawPath(wave, stroke..strokeWidth = 2.3);
      canvas.drawCircle(const Offset(20.0, 7.8), 2.6, fill);
    } else {
      canvas.drawLine(
        const Offset(3.5, 19.5),
        const Offset(20.5, 19.5),
        stroke..strokeWidth = 1.5,
      );
      canvas.drawPath(wave, stroke..strokeWidth = 2.0);
      canvas.drawCircle(const Offset(20.0, 7.8), 2.0, fill);
    }
  }

  /// Rounded tray + upward rounded export arrow.
  void _drawExport(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    final tray = Path()
      ..moveTo(4.0, 13.5)
      ..lineTo(4.0, 17.4)
      ..quadraticBezierTo(4.0, 20.2, 6.8, 20.2)
      ..lineTo(17.2, 20.2)
      ..quadraticBezierTo(20.0, 20.2, 20.0, 17.4)
      ..lineTo(20.0, 13.5);

    if (filled) {
      final trayFill = RRect.fromRectAndRadius(
        const Rect.fromLTWH(4.0, 13.6, 16.0, 6.6),
        const Radius.circular(3.0),
      );
      canvas.drawRRect(trayFill, softFill);
    }
    canvas.drawPath(tray, stroke);
    canvas.drawLine(
      const Offset(12.0, 15.0),
      const Offset(12.0, 4.2),
      stroke..strokeWidth = filled ? 2.2 : strokeWidth,
    );
    final head = Path()
      ..moveTo(7.8, 8.2)
      ..lineTo(12.0, 4.0)
      ..lineTo(16.2, 8.2);
    canvas.drawPath(head, stroke);
  }

  /// Soft geometric head + wide rounded shoulder capsule.
  void _drawProfile(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    const headCenter = Offset(12.0, 7.8);
    const headRadius = 3.8;
    final shoulders = Path()
      ..moveTo(4.5, 20.0)
      ..cubicTo(4.5, 15.6, 7.8, 13.8, 12.0, 13.8)
      ..cubicTo(16.2, 13.8, 19.5, 15.6, 19.5, 20.0);

    if (filled) {
      canvas.drawCircle(headCenter, headRadius, fill);
      final bodyClosed = Path.from(shoulders)
        ..quadraticBezierTo(12.0, 21.0, 4.5, 20.0)
        ..close();
      canvas.drawPath(bodyClosed, softFill);
      canvas.drawPath(shoulders, stroke..strokeWidth = 2.0);
    } else {
      canvas.drawCircle(headCenter, headRadius, stroke);
      canvas.drawPath(shoulders, stroke);
    }
  }

  /// Body Fat % — sculpted soft droplet with inner gloss arc.
  void _drawBodyFat(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    final drop = Path()
      ..moveTo(12.0, 3.0)
      ..cubicTo(12.0, 3.0, 18.6, 10.4, 18.6, 14.8)
      ..arcToPoint(
        const Offset(5.4, 14.8),
        radius: const Radius.circular(6.6),
      )
      ..cubicTo(5.4, 10.4, 12.0, 3.0, 12.0, 3.0)
      ..close();
    canvas.drawPath(drop, softFill);
    canvas.drawPath(drop, stroke);
    final inner = Path()
      ..moveTo(9.2, 14.6)
      ..quadraticBezierTo(9.4, 17.2, 11.8, 17.6);
    canvas.drawPath(inner, stroke..strokeWidth = 1.6);
  }

  /// Muscle Mass — minimalist rounded barbell glyph.
  void _drawMuscle(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    // Center grip bar
    canvas.drawLine(
      const Offset(7.2, 12.0),
      const Offset(16.8, 12.0),
      stroke..strokeWidth = 2.2,
    );
    // Inner plates
    final leftPlate = RRect.fromRectAndRadius(
      const Rect.fromLTWH(5.2, 6.8, 3.0, 10.4),
      const Radius.circular(1.5),
    );
    final rightPlate = RRect.fromRectAndRadius(
      const Rect.fromLTWH(15.8, 6.8, 3.0, 10.4),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(leftPlate, softFill);
    canvas.drawRRect(rightPlate, softFill);
    canvas.drawRRect(leftPlate, stroke..strokeWidth = 1.8);
    canvas.drawRRect(rightPlate, stroke);
    // Outer collars
    canvas.drawLine(const Offset(3.0, 9.2), const Offset(3.0, 14.8), stroke);
    canvas.drawLine(const Offset(21.0, 9.2), const Offset(21.0, 14.8), stroke);
  }

  /// Water % — dual hydration wave inside soft droplet.
  void _drawWater(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    final drop = Path()
      ..moveTo(12.0, 3.0)
      ..cubicTo(12.0, 3.0, 18.5, 10.3, 18.5, 14.7)
      ..arcToPoint(
        const Offset(5.5, 14.7),
        radius: const Radius.circular(6.5),
      )
      ..cubicTo(5.5, 10.3, 12.0, 3.0, 12.0, 3.0)
      ..close();
    canvas.drawPath(drop, stroke);

    final wave = Path()
      ..moveTo(7.2, 14.6)
      ..quadraticBezierTo(9.6, 13.0, 12.0, 14.6)
      ..quadraticBezierTo(14.4, 16.2, 16.8, 14.6);
    canvas.drawPath(wave, stroke..strokeWidth = 1.7);
  }

  /// Bone Mass — rounded geometric bone icon.
  void _drawBone(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(-math.pi / 4);
    canvas.translate(-12, -12);

    final shaft = RRect.fromRectAndRadius(
      const Rect.fromLTWH(6.5, 10.2, 11.0, 3.6),
      const Radius.circular(1.8),
    );
    canvas.drawRRect(shaft, softFill);
    canvas.drawLine(const Offset(7.2, 10.2), const Offset(16.8, 10.2), stroke);
    canvas.drawLine(const Offset(7.2, 13.8), const Offset(16.8, 13.8), stroke);

    for (final c in const <Offset>[
      Offset(5.8, 9.6),
      Offset(5.8, 14.4),
      Offset(18.2, 9.6),
      Offset(18.2, 14.4),
    ]) {
      canvas.drawCircle(c, 2.2, softFill);
      canvas.drawCircle(c, 2.2, stroke..strokeWidth = 1.7);
    }
    canvas.restore();
  }

  /// BMI — rounded horizontal calibration ruler.
  void _drawBmi(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    final ruler = RRect.fromRectAndRadius(
      const Rect.fromLTWH(2.8, 7.6, 18.4, 8.8),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(ruler, softFill);
    canvas.drawRRect(ruler, stroke);
    canvas.drawLine(const Offset(7.2, 7.8), const Offset(7.2, 11.4), stroke);
    canvas.drawLine(const Offset(12.0, 7.8), const Offset(12.0, 12.8), stroke);
    canvas.drawLine(const Offset(16.8, 7.8), const Offset(16.8, 11.4), stroke);
  }

  /// Visceral Fat — soft rounded shield with inner core dot.
  void _drawVisceralFat(
    Canvas canvas,
    Paint stroke,
    Paint fill,
    Paint softFill,
  ) {
    final shield = Path()
      ..moveTo(12.0, 3.0)
      ..lineTo(19.0, 5.8)
      ..lineTo(19.0, 11.5)
      ..cubicTo(19.0, 16.0, 15.8, 19.2, 12.0, 21.0)
      ..cubicTo(8.2, 19.2, 5.0, 16.0, 5.0, 11.5)
      ..lineTo(5.0, 5.8)
      ..close();
    canvas.drawPath(shield, softFill);
    canvas.drawPath(shield, stroke);
    canvas.drawCircle(const Offset(12.0, 11.8), 2.3, fill);
  }

  /// BMR — minimalist geometric metabolic flame.
  void _drawBmr(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    final flame = Path()
      ..moveTo(12.4, 3.0)
      ..cubicTo(16.8, 7.0, 19.0, 10.6, 18.6, 14.4)
      ..cubicTo(18.2, 18.2, 15.4, 20.8, 12.0, 20.8)
      ..cubicTo(8.4, 20.8, 5.6, 18.2, 5.6, 14.4)
      ..cubicTo(5.6, 11.6, 7.2, 9.6, 8.8, 8.2)
      ..cubicTo(8.8, 10.2, 9.8, 11.2, 11.0, 11.2)
      ..cubicTo(11.4, 8.4, 11.4, 5.6, 12.4, 3.0)
      ..close();
    canvas.drawPath(flame, softFill);
    canvas.drawPath(flame, stroke);
    canvas.drawCircle(const Offset(12.0, 16.2), 1.7, fill);
  }

  /// Steps & Sleep — rising pulse + crescent accent.
  void _drawActivity(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    final pulse = Path()
      ..moveTo(3.0, 14.5)
      ..lineTo(7.0, 14.5)
      ..lineTo(9.4, 8.6)
      ..lineTo(12.6, 17.6)
      ..lineTo(15.2, 12.4)
      ..lineTo(20.6, 12.4);
    canvas.drawPath(pulse, stroke);
    canvas.drawCircle(const Offset(18.2, 6.2), 2.1, softFill);
    canvas.drawCircle(const Offset(18.2, 6.2), 2.1, stroke..strokeWidth = 1.6);
  }

  /// History — counter-clockwise rounded arc with clock hands.
  void _drawHistory(Canvas canvas, Paint stroke, Paint fill) {
    final arcRect = Rect.fromCircle(center: const Offset(12.2, 12.0), radius: 7.8);
    canvas.drawArc(arcRect, -math.pi * 0.72, math.pi * 1.65, false, stroke);
    // Arrow head at top-left
    final arrow = Path()
      ..moveTo(4.2, 5.6)
      ..lineTo(4.6, 9.6)
      ..lineTo(8.6, 9.0);
    canvas.drawPath(arrow, stroke);
    // Clock hands
    canvas.drawLine(const Offset(12.2, 12.0), const Offset(12.2, 8.0), stroke);
    canvas.drawLine(const Offset(12.2, 12.0), const Offset(15.2, 13.8), stroke);
    canvas.drawCircle(const Offset(12.2, 12.0), 1.1, fill);
  }

  /// Bindkey — minimalist rounded encryption key.
  void _drawBindkey(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    const bow = Offset(7.8, 12.0);
    canvas.drawCircle(bow, 4.2, softFill);
    canvas.drawCircle(bow, 4.2, stroke);
    canvas.drawCircle(bow, 1.2, fill);
    canvas.drawLine(const Offset(12.0, 12.0), const Offset(20.6, 12.0), stroke);
    canvas.drawLine(const Offset(16.8, 12.0), const Offset(16.8, 15.2), stroke);
    canvas.drawLine(const Offset(20.0, 12.0), const Offset(20.0, 14.8), stroke);
  }

  /// Sound On — rounded speaker cone with 2 soft harmonic arcs.
  void _drawSoundOn(Canvas canvas, Paint stroke, Paint fill, Paint softFill) {
    final cone = Path()
      ..moveTo(4.0, 9.5)
      ..lineTo(7.8, 9.5)
      ..lineTo(12.4, 5.6)
      ..lineTo(12.4, 18.4)
      ..lineTo(7.8, 14.5)
      ..lineTo(4.0, 14.5)
      ..close();
    canvas.drawPath(cone, softFill);
    canvas.drawPath(cone, stroke);
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(13.2, 12.0), radius: 3.6),
      -math.pi / 3,
      (2 * math.pi) / 3,
      false,
      stroke,
    );
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(13.2, 12.0), radius: 6.6),
      -math.pi / 3,
      (2 * math.pi) / 3,
      false,
      stroke,
    );
  }

  /// Sound Off — rounded speaker cone with crisp diagonal mute bar.
  void _drawSoundOff(Canvas canvas, Paint stroke, Paint softFill) {
    final cone = Path()
      ..moveTo(4.0, 9.5)
      ..lineTo(7.8, 9.5)
      ..lineTo(12.4, 5.6)
      ..lineTo(12.4, 18.4)
      ..lineTo(7.8, 14.5)
      ..lineTo(4.0, 14.5)
      ..close();
    canvas.drawPath(cone, softFill);
    canvas.drawPath(cone, stroke);
    canvas.drawLine(const Offset(16.0, 9.4), const Offset(20.6, 14.0), stroke);
    canvas.drawLine(const Offset(20.6, 9.4), const Offset(16.0, 14.0), stroke);
  }

  /// Health Connect — rounded heart-pulse emblem.
  void _drawHealthConnect(
    Canvas canvas,
    Paint stroke,
    Paint fill,
    Paint softFill,
  ) {
    final heart = Path()
      ..moveTo(12.0, 20.2)
      ..cubicTo(12.0, 20.2, 3.6, 14.8, 3.6, 9.0)
      ..cubicTo(3.6, 5.8, 6.0, 3.8, 8.6, 3.8)
      ..cubicTo(10.3, 3.8, 11.4, 4.8, 12.0, 5.8)
      ..cubicTo(12.6, 4.8, 13.7, 3.8, 15.4, 3.8)
      ..cubicTo(18.0, 3.8, 20.4, 5.8, 20.4, 9.0)
      ..cubicTo(20.4, 14.8, 12.0, 20.2, 12.0, 20.2)
      ..close();
    canvas.drawPath(heart, softFill);
    canvas.drawPath(heart, stroke);
    final ecg = Path()
      ..moveTo(7.4, 11.8)
      ..lineTo(9.6, 11.8)
      ..lineTo(11.1, 9.2)
      ..lineTo(13.0, 14.2)
      ..lineTo(14.5, 11.8)
      ..lineTo(16.6, 11.8);
    canvas.drawPath(ecg, stroke..strokeWidth = 1.7);
  }

  /// JSON Backup — soft cloud vault with upward/downward arrow.
  void _drawBackup(Canvas canvas, Paint stroke, Paint softFill) {
    final cloud = Path()
      ..moveTo(7.0, 18.2)
      ..cubicTo(4.4, 18.2, 3.0, 16.4, 3.0, 14.2)
      ..cubicTo(3.0, 12.2, 4.4, 10.6, 6.4, 10.4)
      ..cubicTo(7.0, 7.2, 9.6, 5.2, 12.8, 5.2)
      ..cubicTo(16.2, 5.2, 18.8, 7.6, 19.0, 10.8)
      ..cubicTo(20.4, 11.2, 21.2, 12.6, 21.2, 14.4)
      ..cubicTo(21.2, 16.6, 19.6, 18.2, 17.4, 18.2)
      ..close();
    canvas.drawPath(cloud, softFill);
    canvas.drawPath(cloud, stroke);
    canvas.drawLine(const Offset(12.0, 15.2), const Offset(12.0, 10.2), stroke);
    final tip = Path()
      ..moveTo(9.6, 12.4)
      ..lineTo(12.0, 10.0)
      ..lineTo(14.4, 12.4);
    canvas.drawPath(tip, stroke);
  }

  /// Bold rounded plus mark.
  void _drawAdd(Canvas canvas, Paint stroke) {
    final bold = stroke..strokeWidth = 2.2;
    canvas.drawLine(const Offset(12.0, 5.2), const Offset(12.0, 18.8), bold);
    canvas.drawLine(const Offset(5.2, 12.0), const Offset(18.8, 12.0), bold);
  }

  /// Add Profile — person glyph + rounded plus badge.
  void _drawAddProfile(Canvas canvas, Paint stroke, Paint softFill) {
    const head = Offset(9.5, 8.0);
    canvas.drawCircle(head, 3.4, softFill);
    canvas.drawCircle(head, 3.4, stroke);
    final shoulders = Path()
      ..moveTo(3.4, 19.4)
      ..cubicTo(3.4, 15.6, 6.2, 14.0, 9.5, 14.0)
      ..cubicTo(12.8, 14.0, 15.4, 15.6, 15.4, 19.4);
    canvas.drawPath(shoulders, stroke);
    canvas.drawLine(const Offset(18.6, 8.2), const Offset(18.6, 13.8), stroke);
    canvas.drawLine(const Offset(15.8, 11.0), const Offset(21.4, 11.0), stroke);
  }

  @override
  bool shouldRepaint(covariant _AppIconPainter oldDelegate) {
    return oldDelegate.glyph != glyph ||
        oldDelegate.color != color ||
        oldDelegate.filled != filled ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
