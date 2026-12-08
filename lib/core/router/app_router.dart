import 'dart:ui';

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

/// Material 3 Expressive Frosted-Glass Floating Navigation Bar with an
/// expanding active pill (inspired by M3 Expressive Floating Toolbars &
/// modern Flutter glassmorphic nav bars).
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                  spreadRadius: -4,
                ),
                BoxShadow(
                  color: colorScheme.primary.withValues(
                    alpha: isDark ? 0.10 : 0.06,
                  ),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh.withValues(
                      alpha: isDark ? 0.72 : 0.80,
                    ),
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : Colors.white.withValues(alpha: 0.85),
                      width: 1.2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List<Widget>.generate(destinations.length, (
                        index,
                      ) {
                        final dest = destinations[index];
                        final selected = index == selectedIndex;
                        return Flexible(
                          flex: selected ? 4 : 2,
                          child: Semantics(
                            selected: selected,
                            button: true,
                            label:
                                '${dest.label}\nTab ${index + 1} of ${destinations.length}',
                            child: Tooltip(
                              message: dest.label,
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(26),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    onSelected(index);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                    height: 50,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: selected ? 12 : 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? colorScheme.secondaryContainer
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(26),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Icon(
                                          selected
                                              ? dest.selectedIcon
                                              : dest.icon,
                                          size: 22,
                                          color: selected
                                              ? colorScheme.onSecondaryContainer
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                        Flexible(
                                          child: AnimatedSize(
                                            duration: const Duration(
                                              milliseconds: 240,
                                            ),
                                            curve: Curves.easeOutCubic,
                                            child: selected
                                                ? Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          left: 6,
                                                        ),
                                                    child: Text(
                                                      dest.label,
                                                      maxLines: 1,
                                                      softWrap: false,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: colorScheme
                                                            .onSecondaryContainer,
                                                      ),
                                                    ),
                                                  )
                                                : SizedBox(
                                                    width: 0,
                                                    height: 1,
                                                    child: Opacity(
                                                      opacity: 0,
                                                      child: Text(dest.label),
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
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
