// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/domain/entities/enums.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/horizon_widgets.dart';

/// Display style for [MetricGaugeCard]:
/// - [MetricCardVariant.stageRow]: horizontal proportional stage bar with
///   `[Optimal]` brackets (inspired by The Outsiders Tile 1).
/// - [MetricCardVariant.vitalTile]: open editorial 2-column metric tile with
///   bold numeral and uppercase micro-status badge (The Outsiders Tile 6).
enum MetricCardVariant { stageRow, vitalTile }

/// Expandable biometric metric component supporting both horizontal stage-bar
/// rows (for proportional body composition) and editorial vital tiles.
class MetricGaugeCard extends StatefulWidget {
  const MetricGaugeCard({
    super.key,
    required this.label,
    required this.valueText,
    required this.status,
    required this.normalizedProgress,
    this.variant = MetricCardVariant.vitalTile,
    this.icon,
    this.customIcon,
    this.subtitle,
    this.normRangeText,
    this.detailText,
    this.isEstimated = false,
  });

  final String label;
  final String valueText;
  final NormStatus status;

  /// Progress in `[0.0, 1.0]` for the stage bar.
  final double normalizedProgress;
  final MetricCardVariant variant;
  final IconData? icon;
  final AppIconGlyph? customIcon;
  final String? subtitle;
  final String? normRangeText;
  final String? detailText;
  final bool isEstimated;

  @override
  State<MetricGaugeCard> createState() => _MetricGaugeCardState();
}

class _MetricGaugeCardState extends State<MetricGaugeCard> {
  bool _expanded = false;

  bool get _hasDetails =>
      widget.normRangeText != null ||
      widget.detailText != null ||
      widget.isEstimated;

  void _toggleExpanded() {
    if (!_hasDetails) return;
    setState(() => _expanded = !_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = AppTheme.colorForNormScheme(widget.status, colorScheme);
    final statusBg =
        AppTheme.containerColorForNormScheme(widget.status, colorScheme);
    final statusFg =
        AppTheme.onContainerColorForNormScheme(widget.status, colorScheme);
    final statusLabel = l10n.normLabel(widget.status);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    final Widget content = widget.variant == MetricCardVariant.stageRow
        ? _buildStageRow(
            context,
            l10n,
            colorScheme,
            statusColor,
            statusBg,
            statusFg,
            statusLabel,
            reducedMotion,
            duration,
          )
        : _buildVitalTile(
            context,
            l10n,
            colorScheme,
            statusColor,
            statusLabel,
            reducedMotion,
            duration,
          );

    if (!_hasDetails) return content;

    return Semantics(
      button: true,
      expanded: _expanded,
      label: '${widget.label}, ${widget.valueText}, $statusLabel',
      hint: _expanded ? l10n.collapseMetricHint : l10n.expandMetricHint,
      child: content,
    );
  }

  Widget _buildStageRow(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colorScheme,
    Color statusColor,
    Color statusBg,
    Color statusFg,
    String statusLabel,
    bool reducedMotion,
    Duration duration,
  ) {
    return InkWell(
      onTap: _hasDetails ? _toggleExpanded : null,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (widget.customIcon != null) ...<Widget>[
                  AppIcon(widget.customIcon!, size: 16, color: statusColor),
                  const SizedBox(width: 7),
                ] else if (widget.icon != null) ...<Widget>[
                  Icon(widget.icon, size: 15, color: statusColor),
                  const SizedBox(width: 7),
                ],
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  widget.valueText,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    statusLabel,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          color: statusFg,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                if (_hasDetails) ...<Widget>[
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0.0,
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.expand_more_rounded,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            HorizonStageBar(
              progress: widget.normalizedProgress,
              status: widget.status,
              height: 9,
            ),
            if (_hasDetails)
              reducedMotion
                  ? (_expanded
                      ? _buildDetailSection(context, l10n, colorScheme)
                      : const SizedBox.shrink())
                  : AnimatedSize(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: _expanded
                          ? _buildDetailSection(context, l10n, colorScheme)
                          : const SizedBox.shrink(),
                    ),
          ],
        ),
      ),
    );
  }

  Widget _buildVitalTile(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colorScheme,
    Color statusColor,
    String statusLabel,
    bool reducedMotion,
    Duration duration,
  ) {
    return HorizonPanel(
      borderRadius: 20,
      padding: const EdgeInsets.all(15),
      onTap: _hasDetails ? _toggleExpanded : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 102),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (widget.customIcon != null) ...<Widget>[
                  AppIcon(
                    widget.customIcon!,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                ] else if (widget.icon != null) ...<Widget>[
                  Icon(
                    widget.icon,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                ],
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                if (_hasDetails)
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0.0,
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.expand_more_rounded,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                widget.valueText,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      color: colorScheme.onSurface,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                maxLines: 1,
              ),
            ),
            if (widget.subtitle != null) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                widget.subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                    ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    statusLabel.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          letterSpacing: 0.5,
                          color: statusColor,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            if (_hasDetails)
              reducedMotion
                  ? (_expanded
                      ? _buildDetailSection(context, l10n, colorScheme)
                      : const SizedBox.shrink())
                  : AnimatedSize(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: _expanded
                          ? _buildDetailSection(context, l10n, colorScheme)
                          : const SizedBox.shrink(),
                    ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailSection(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Divider(
            height: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 8),
          if (widget.normRangeText != null)
            Text(
              '${l10n.normRangeLabel}: ${widget.normRangeText!}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
            ),
          if (widget.detailText != null) ...<Widget>[
            const SizedBox(height: 3),
            Text(
              widget.detailText!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
          if (widget.isEstimated) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              l10n.estimatedWithoutImpedance,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}
