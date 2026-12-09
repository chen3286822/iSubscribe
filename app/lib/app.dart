import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/calendar/icloud_calendar_controller.dart';
import 'core/providers/app_providers.dart';
import 'core/theme/app_theme.dart';
import 'features/analytics/analytics_screen.dart';
import 'features/calendar/calendar_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/settings/ai_settings_screen.dart';
import 'features/settings/imap_settings_screen.dart';
import 'features/settings/notifier_settings_screen.dart';
import 'features/settings/preset_sources_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/subscriptions/ai_import_screen.dart';
import 'features/subscriptions/draft_inbox_screen.dart';
import 'features/subscriptions/subscription_detail_screen.dart';
import 'features/subscriptions/subscription_form_screen.dart';
import 'features/subscriptions/subscription_prefill.dart';
import 'features/subscriptions/subscriptions_screen.dart';
import 'l10n/app_localizations.dart';

final _routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/dashboard',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (_, _) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/subscriptions',
                builder: (_, _) => const SubscriptionsScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, state) => SubscriptionFormScreen(
                      prefill: state.extra as SubscriptionPrefill?,
                    ),
                  ),
                  GoRoute(
                    path: 'ai-import',
                    builder: (_, _) => const AiImportScreen(),
                  ),
                  GoRoute(
                    path: 'drafts',
                    builder: (_, _) => const DraftInboxScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => SubscriptionDetailScreen(
                      subscriptionId: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (_, state) => SubscriptionFormScreen(
                          subscriptionId: state.pathParameters['id'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (_, _) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/analytics',
                builder: (_, _) => const AnalyticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'notifiers',
                    builder: (_, _) => const NotifierSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'ai',
                    builder: (_, _) => const AiSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'imap',
                    builder: (_, _) => const ImapSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'presets',
                    builder: (_, _) => const PresetSourcesScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class ISubscribeApp extends ConsumerWidget {
  const ISubscribeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'iSubscribe',
      builder: (context, child) =>
          _IcloudCalendarSyncHost(child: child ?? const SizedBox.shrink()),
      scrollBehavior: const _AppScrollBehavior(),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    );
  }
}

class _IcloudCalendarSyncHost extends ConsumerStatefulWidget {
  const _IcloudCalendarSyncHost({required this.child});

  final Widget child;

  @override
  ConsumerState<_IcloudCalendarSyncHost> createState() =>
      _IcloudCalendarSyncHostState();
}

class _IcloudCalendarSyncHostState
    extends ConsumerState<_IcloudCalendarSyncHost>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(icloudCalendarProvider.notifier).syncIfEnabled();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(icloudCalendarProvider);
    return widget.child;
  }
}

class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.unknown,
  };
}
