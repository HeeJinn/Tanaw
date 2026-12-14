import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:b_risk/core/navigation/app_shell.dart';
import 'package:b_risk/features/auth/presentation/auth_screen.dart';
import 'package:b_risk/features/auth/presentation/providers/auth_providers.dart';
import 'package:b_risk/features/auth/domain/entities/app_user.dart';
import 'package:b_risk/features/auth/domain/repositories/auth_repository.dart';
import 'package:b_risk/features/auth/presentation/verify_email_screen.dart';
import 'package:b_risk/features/verification/presentation/pending_screen.dart';
import 'package:b_risk/features/verification/presentation/review_screens.dart';
import 'package:b_risk/features/dashboard/presentation/dashboard_screen.dart';
import 'package:b_risk/features/map/presentation/map_screen.dart';
import 'package:b_risk/features/alerts/presentation/alerts_screen.dart';
import 'package:b_risk/features/messages/presentation/messages_screen.dart';
import 'package:b_risk/features/reports/presentation/reports_screen.dart';

part 'router.g.dart';

// Global keys for navigation
final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _shellNavigatorDashboardKey = GlobalKey<NavigatorState>(debugLabel: 'dashboard');
final _shellNavigatorMapKey = GlobalKey<NavigatorState>(debugLabel: 'map');
final _shellNavigatorAlertsKey = GlobalKey<NavigatorState>(debugLabel: 'alerts');
final _shellNavigatorReportsKey = GlobalKey<NavigatorState>(debugLabel: 'reports');
final _shellNavigatorMessagesKey = GlobalKey<NavigatorState>(debugLabel: 'messages');

/// Where an account is on the way in. `unknown` while Firebase is still
/// restoring the session or loading the profile.
enum AuthStatus { unknown, signedOut, unverified, unapproved, approved }

AuthStatus authStatusOf(AsyncValue<AuthSession?> session, AsyncValue<AppUser?> profile) {
  if (session.isLoading && !session.hasValue) return AuthStatus.unknown;
  final s = session.value;
  if (s == null) return AuthStatus.signedOut;
  if (!s.emailVerified) return AuthStatus.unverified;
  // A profile that fails to load still leads to the pending screen, which can resubmit
  if (profile.hasError) return AuthStatus.unapproved;
  final user = profile.value;
  if (user == null) return AuthStatus.unknown;
  return user.isApproved ? AuthStatus.approved : AuthStatus.unapproved;
}

const _gates = ['/login', '/verify', '/pending'];

/// Each step of signing up has one screen; only approved accounts get the app.
String? authRedirect(AuthStatus status, String location) {
  String? only(String page) => location == page ? null : page;
  return switch (status) {
    AuthStatus.unknown => null,
    AuthStatus.signedOut => only('/login'),
    AuthStatus.unverified => only('/verify'),
    AuthStatus.unapproved => only('/pending'),
    AuthStatus.approved => _gates.contains(location) ? '/dashboard' : null,
  };
}

@riverpod
GoRouter goRouter(Ref ref) {
  final status = ValueNotifier(AuthStatus.unknown);
  void update() => status.value = authStatusOf(ref.read(authSessionProvider), ref.read(currentUserProvider));
  ref.listen(authSessionProvider, (_, _) => update(), fireImmediately: true);
  ref.listen(currentUserProvider, (_, _) => update(), fireImmediately: true);
  ref.onDispose(status.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/dashboard',
    refreshListenable: status,
    redirect: (context, state) => authRedirect(status.value, state.matchedLocation),
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/verify',
        builder: (context, state) => const VerifyEmailScreen(),
      ),
      GoRoute(
        path: '/pending',
        builder: (context, state) => const PendingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavigatorDashboardKey,
            routes: [
              GoRoute(
                path: '/dashboard',
                name: 'dashboard',
                builder: (context, state) => const DashboardScreen(),
                routes: [
                  // Admins review new sign-ups here
                  GoRoute(
                    path: 'residents',
                    builder: (context, state) => const ReviewListScreen(),
                    routes: [
                      GoRoute(
                        path: ':uid',
                        builder: (context, state) => ReviewDetailScreen(uid: state.pathParameters['uid']!),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorMapKey,
            routes: [
              GoRoute(
                path: '/map',
                name: 'map',
                builder: (context, state) => const MapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorAlertsKey,
            routes: [
              GoRoute(
                path: '/alerts',
                name: 'alerts',
                builder: (context, state) => const AlertsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorReportsKey,
            routes: [
              GoRoute(
                path: '/reports',
                name: 'reports',
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorMessagesKey,
            routes: [
              GoRoute(
                path: '/messages',
                name: 'messages',
                builder: (context, state) => const MessagesScreen(),
                routes: [
                  // An admin's view of one resident's conversation
                  GoRoute(
                    path: ':uid',
                    builder: (context, state) => ChatScreen(threadUid: state.pathParameters['uid']!),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
