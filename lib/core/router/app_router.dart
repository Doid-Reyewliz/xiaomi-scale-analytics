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

/// Provides the application [GoRouter] with a 5-tab Material 3 [NavigationBar]
/// shell and safe error fallback for unknown routes.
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
      StatefulShellRoute.indexedStack(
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
/// subtle tonal shadow, expanded `secondaryContainer` pill on active tab).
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
    final animDuration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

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
                      final fgColor = selected
                          ? colorScheme.onSecondaryContainer
                          : colorScheme.onSurfaceVariant;

                      final Widget tabContent = Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: selected ? 14 : 9,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              selected ? dest.selectedIcon : dest.icon,
                              size: selected ? 20 : 22,
                              color: fgColor,
                            ),
                            if (selected) ...<Widget>[
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  dest.label,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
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

                      final Widget tabBody = Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: ValueKey<String>('nav_tab_$index'),
                          customBorder: const StadiumBorder(),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onSelected(index);
                          },
                          child: AnimatedContainer(
                            duration: animDuration,
                            curve: Curves.easeOutCubic,
                            height: double.infinity,
                            constraints: const BoxConstraints(minWidth: 42),
                            decoration: ShapeDecoration(
                              color: selected
                                  ? colorScheme.secondaryContainer
                                  : Colors.transparent,
                              shape: const StadiumBorder(),
                            ),
                            child: reducedMotion
                                ? tabContent
                                : AnimatedSize(
                                    duration: animDuration,
                                    curve: Curves.easeOutCubic,
                                    alignment: Alignment.center,
                                    child: tabContent,
                                  ),
                          ),
                        ),
                      );

                      final Widget wrapped = Semantics(
                        selected: selected,
                        button: true,
                        label:
                            '${dest.label}\nTab ${index + 1} of ${destinations.length}',
                        child: Tooltip(
                          message: dest.label,
                          child: tabBody,
                        ),
                      );

                      return selected ? Flexible(child: wrapped) : wrapped;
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
