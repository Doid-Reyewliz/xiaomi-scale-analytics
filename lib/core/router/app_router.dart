// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analytics/presentation/screens/analytics_screen.dart';
import '../../features/ble_scale/presentation/screens/live_capture_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/reporting/presentation/screens/export_screen.dart';
import '../l10n/app_localizations.dart';

/// Tracks the current active route path across both NavigationBar taps and
/// programmatic `router.go(...)` navigation.
class ActiveRouteNotifier extends Notifier<String> {
  @override
  String build() => '/live-capture';

  void setRoute(String route) {
    if (state != route) {
      state = route;
    }
  }
}

final activeRouteProvider = NotifierProvider<ActiveRouteNotifier, String>(
  ActiveRouteNotifier.new,
);

/// Provides the application [GoRouter] with a 5-tab Material 3 Expressive
/// shell, spring-bounce branch transitions, and safe unknown-route fallback.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/live-capture',
    redirect: (context, state) {
      final path = state.uri.path;
      if (path == '/' || path.isEmpty || path == '/capture') {
        return '/live-capture';
      }
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              Text(
                'Route not found: ${state.uri}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/dashboard'),
                child: const Text('Go to Dashboard'),
              ),
            ],
          ),
        ),
      ),
    ),
    routes: <RouteBase>[
      StatefulShellRoute(
        navigatorContainerBuilder: (context, navigationShell, children) {
          return _BounceBranchContainer(
            currentIndex: navigationShell.currentIndex,
            children: children,
          );
        },
        builder: (context, state, navigationShell) {
          return _AppShellScaffold(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/live-capture',
                builder: (context, state) => const LiveCaptureScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/analytics',
                builder: (context, state) => const AnalyticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/export',
                builder: (context, state) => const ExportScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  void syncRoute() {
    final loc = router.routerDelegate.currentConfiguration.uri.path;
    if (loc.isNotEmpty) {
      ref.read(activeRouteProvider.notifier).setRoute(loc);
    }
  }

  router.routerDelegate.addListener(syncRoute);
  ref.onDispose(() {
    router.routerDelegate.removeListener(syncRoute);
    router.dispose();
  });
  return router;
});

/// Preserves all [StatefulShellBranch] navigator states while animating tab
/// switches with an expressive directional spring-bounce slide, subtle scale
/// pop, and crisp cross-fade (respecting `MediaQuery.disableAnimationsOf`).
class _BounceBranchContainer extends StatefulWidget {
  const _BounceBranchContainer({
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<_BounceBranchContainer> createState() => _BounceBranchContainerState();
}

class _BounceBranchContainerState extends State<_BounceBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int? _previousIndex;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      value: 1.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _previousIndex != null) {
          if (mounted) {
            setState(() => _previousIndex = null);
          }
        }
      });
  }

  @override
  void didUpdateWidget(covariant _BounceBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      final reducedMotion = MediaQuery.disableAnimationsOf(context);
      _direction = widget.currentIndex > oldWidget.currentIndex ? 1 : -1;
      if (reducedMotion) {
        _previousIndex = null;
        _controller.value = 1.0;
      } else {
        _previousIndex = oldWidget.currentIndex;
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final isAnimating = !reducedMotion && _controller.isAnimating;
        final enterSlide = CurvedAnimation(
          parent: _controller,
          curve: Curves.easeOutBack,
        );
        final enterScale = CurvedAnimation(
          parent: _controller,
          curve: Curves.easeOutBack,
        );
        final enterOpacity = CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
        );
        final exitProgress = CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.0, 0.45, curve: Curves.easeInCubic),
        );

        return Stack(
          fit: StackFit.expand,
          children: List<Widget>.generate(widget.children.length, (index) {
            final isCurrent = index == widget.currentIndex;
            final isExiting = isAnimating && index == _previousIndex;
            final isVisible = isCurrent || isExiting;

            Widget child = widget.children[index];

            if (isCurrent && isAnimating) {
              final dx = _direction * 0.055 * (1.0 - enterSlide.value);
              final scale = 0.965 + 0.035 * enterScale.value;
              child = Opacity(
                opacity: enterOpacity.value.clamp(0.0, 1.0),
                child: FractionalTranslation(
                  translation: Offset(dx, 0.0),
                  child: Transform.scale(
                    scale: scale,
                    alignment: Alignment.center,
                    child: child,
                  ),
                ),
              );
            } else if (isExiting) {
              final dx = -_direction * 0.03 * exitProgress.value;
              child = IgnorePointer(
                child: Opacity(
                  opacity: (1.0 - exitProgress.value).clamp(0.0, 1.0),
                  child: FractionalTranslation(
                    translation: Offset(dx, 0.0),
                    child: child,
                  ),
                ),
              );
            }

            return Offstage(
              offstage: !isVisible,
              child: TickerMode(
                enabled: isVisible,
                child: child,
              ),
            );
          }),
        );
      },
    );
  }
}

class _AppShellScaffold extends StatelessWidget {
  const _AppShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = <({IconData icon, IconData selectedIcon, String label})>[
    (
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    (
      icon: Icons.monitor_weight_outlined,
      selectedIcon: Icons.monitor_weight_rounded,
      label: 'Live Capture',
    ),
    (
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
      label: 'Analytics',
    ),
    (
      icon: Icons.ios_share_outlined,
      selectedIcon: Icons.ios_share_rounded,
      label: 'Export',
    ),
    (
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  void _onSelect(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final localizedDestinations =
        <({IconData icon, IconData selectedIcon, String label})>[
          (
            icon: _destinations[0].icon,
            selectedIcon: _destinations[0].selectedIcon,
            label: l10n.navDashboard,
          ),
          (
            icon: _destinations[1].icon,
            selectedIcon: _destinations[1].selectedIcon,
            label: l10n.navLiveCapture,
          ),
          (
            icon: _destinations[2].icon,
            selectedIcon: _destinations[2].selectedIcon,
            label: l10n.navAnalytics,
          ),
          (
            icon: _destinations[3].icon,
            selectedIcon: _destinations[3].selectedIcon,
            label: l10n.navExport,
          ),
          (
            icon: _destinations[4].icon,
            selectedIcon: _destinations[4].selectedIcon,
            label: l10n.navProfile,
          ),
        ];
    final useRail = MediaQuery.sizeOf(context).width >= 840;

    if (useRail) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            SafeArea(
              child: NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _onSelect,
                destinations: localizedDestinations
                    .map(
                      (d) => NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: _FloatingExpressiveNavBar(
        selectedIndex: navigationShell.currentIndex,
        destinations: localizedDestinations,
        onSelected: _onSelect,
      ),
    );
  }
}

/// Material 3 Expressive floating stadium-pill toolbar navigation bar
/// matching `HorizontalFloatingToolbar` (`surfaceContainerHigh`, zero border,
/// subtle tonal shadow, spring-bounce expanded `secondaryContainer` pill).
class _FloatingExpressiveNavBar extends StatelessWidget {
  const _FloatingExpressiveNavBar({
    required this.selectedIndex,
    required this.destinations,
    required this.onSelected,
  });

  final int selectedIndex;
  final List<({IconData icon, IconData selectedIcon, String label})>
      destinations;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final scrimBg = Theme.of(context).scaffoldBackgroundColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            scrimBg.withValues(alpha: 0.0),
            scrimBg.withValues(alpha: 0.78),
            scrimBg,
          ],
          stops: const <double>[0.0, 0.45, 1.0],
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Material(
              color: colorScheme.surfaceContainerHigh,
              elevation: isDark ? 6 : 4,
              shadowColor:
                  colorScheme.shadow.withValues(alpha: isDark ? 0.45 : 0.18),
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                height: 58,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List<Widget>.generate(destinations.length, (
                      index,
                    ) {
                      final dest = destinations[index];
                      final selected = index == selectedIndex;

                      final Widget tab = _BounceNavTab(
                        index: index,
                        total: destinations.length,
                        icon: dest.icon,
                        selectedIcon: dest.selectedIcon,
                        label: dest.label,
                        selected: selected,
                        reducedMotion: reducedMotion,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelected(index);
                        },
                      );

                      return selected ? Flexible(child: tab) : tab;
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BounceNavTab extends StatefulWidget {
  const _BounceNavTab({
    required this.index,
    required this.total,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.reducedMotion,
    required this.onTap,
  });

  final int index;
  final int total;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final bool reducedMotion;
  final VoidCallback onTap;

  @override
  State<_BounceNavTab> createState() => _BounceNavTabState();
}

class _BounceNavTabState extends State<_BounceNavTab> {
  bool _pressed = false;
  int _selectPulse = 0;

  @override
  void didUpdateWidget(covariant _BounceNavTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.selected && widget.selected) {
      _selectPulse++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fgColor = widget.selected
        ? colorScheme.onSecondaryContainer
        : colorScheme.onSurfaceVariant;
    final reducedMotion = widget.reducedMotion;
    final colorDuration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 240);
    final bounceDuration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 340);

    final Widget iconWidget = Icon(
      widget.selected ? widget.selectedIcon : widget.icon,
      size: widget.selected ? 20 : 22,
      color: fgColor,
    );

    final Widget bouncedIcon = reducedMotion || !widget.selected
        ? iconWidget
        : TweenAnimationBuilder<double>(
            key: ValueKey<int>(_selectPulse),
            tween: Tween<double>(begin: 0.72, end: 1.0),
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) {
              return Transform.scale(scale: scale, child: child);
            },
            child: iconWidget,
          );

    final Widget tabContent = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: widget.selected ? 14 : 9,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          bouncedIcon,
          if (widget.selected) ...<Widget>[
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                widget.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 12.5,
                      height: 1.1,
                      letterSpacing: -0.1,
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                    ),
              ),
            ),
          ],
        ],
      ),
    );

    final Widget pillBody = AnimatedScale(
      scale: (!reducedMotion && _pressed) ? 0.90 : 1.0,
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey<String>('nav_tab_${widget.index}'),
          customBorder: const StadiumBorder(),
          onTapDown: (_) {
            if (!reducedMotion && mounted) setState(() => _pressed = true);
          },
          onTapUp: (_) {
            if (_pressed && mounted) setState(() => _pressed = false);
          },
          onTapCancel: () {
            if (_pressed && mounted) setState(() => _pressed = false);
          },
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: colorDuration,
            curve: Curves.easeOutCubic,
            height: double.infinity,
            constraints: const BoxConstraints(minWidth: 42),
            decoration: ShapeDecoration(
              color: widget.selected
                  ? colorScheme.secondaryContainer
                  : Colors.transparent,
              shape: const StadiumBorder(),
            ),
            child: reducedMotion
                ? tabContent
                : AnimatedSize(
                    duration: bounceDuration,
                    curve: Curves.easeOutBack,
                    alignment: Alignment.center,
                    child: tabContent,
                  ),
          ),
        ),
      ),
    );

    return Semantics(
      selected: widget.selected,
      button: true,
      label: '${widget.label}\nTab ${widget.index + 1} of ${widget.total}',
      child: Tooltip(
        message: widget.label,
        child: pillBody,
      ),
    );
  }
}
