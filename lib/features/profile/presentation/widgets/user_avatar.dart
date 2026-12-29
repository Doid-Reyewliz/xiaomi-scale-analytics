import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Circular Material 3 Expressive user avatar rendering the user's uploaded
/// local photo when available, or falling back to a tonal initial badge.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.avatarPath,
    this.size = 40,
    this.showGlow = false,
    this.showEditBadge = false,
    this.isSelected = true,
    this.onTap,
    this.tooltip,
  });

  final String name;
  final String? avatarPath;
  final double size;
  final bool showGlow;
  final bool showEditBadge;
  final bool isSelected;
  final VoidCallback? onTap;
  final String? tooltip;

  bool get _hasValidFile {
    final path = avatarPath;
    if (path == null || path.trim().isEmpty) return false;
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasFile = _hasValidFile;
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    final bgColor = isSelected
        ? colorScheme.primary
        : colorScheme.surfaceContainerHigh;
    final fgColor = isSelected
        ? colorScheme.onPrimary
        : colorScheme.onSurfaceVariant;

    final Widget fallback = Container(
      width: size,
      height: size,
      color: bgColor,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: (size * 0.42).clamp(10.0, 26.0),
          fontWeight: FontWeight.w800,
          color: fgColor,
          height: 1.0,
        ),
      ),
    );

    final Widget circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
        boxShadow: showGlow
            ? <BoxShadow>[
                BoxShadow(
                  color: colorScheme.primary.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: hasFile
          ? Image.file(
              File(avatarPath!),
              key: ValueKey<String>('avatar_image_${avatarPath!}'),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            )
          : fallback,
    );

    Widget result = showEditBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              circle,
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: (size * 0.38).clamp(20.0, 26.0),
                  height: (size * 0.38).clamp(20.0, 26.0),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.photo_camera_outlined,
                    size: (size * 0.21).clamp(11.0, 14.0),
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          )
        : circle;

    if (onTap != null) {
      result = Semantics(
        button: true,
        label: tooltip ?? 'Change profile photo',
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: result,
          ),
        ),
      );
      if (tooltip != null) {
        result = Tooltip(message: tooltip!, child: result);
      }
    }

    return result;
  }
}
