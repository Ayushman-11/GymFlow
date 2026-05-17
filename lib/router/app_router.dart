import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../models/user_model.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/auth/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/owner/owner_shell.dart';
import '../screens/owner/owner_dashboard_screen.dart';
import '../screens/owner/members_list_screen.dart';
import '../screens/owner/add_member_screen.dart';
import '../screens/owner/member_details_screen.dart';
import '../screens/owner/payments_screen.dart';
import '../screens/owner/owner_profile_screen.dart';
import '../screens/owner/gym_settings_screen.dart';
import '../screens/owner/notifications_screen.dart';
import '../screens/owner/attendance_screen.dart';
import '../screens/owner/challenges_leaderboard_screen.dart';
import '../screens/member/member_shell.dart';
import '../screens/member/member_home_screen.dart';
import '../screens/member/member_leaderboard_screen.dart';
import '../screens/member/member_profile_screen.dart';
import '../screens/member/member_qr_checkin_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);
final GlobalKey<NavigatorState> _ownerShellKey = GlobalKey<NavigatorState>(
  debugLabel: 'ownerShell',
);
final GlobalKey<NavigatorState> _memberShellKey = GlobalKey<NavigatorState>(
  debugLabel: 'memberShell',
);

GoRouter createRouter(AuthProvider authProvider) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final status = authProvider.status;
      final isOnSplash = state.matchedLocation == '/splash';
      final isOnAuth =
          state.matchedLocation.startsWith('/login') ||
          state.matchedLocation.startsWith('/signup') ||
          state.matchedLocation.startsWith('/onboarding');

      if (status == AuthStatus.initial || status == AuthStatus.loading) {
        return isOnSplash ? null : '/splash';
      }

      if (status == AuthStatus.unauthenticated || authProvider.user == null) {
        return isOnAuth ? null : '/onboarding';
      }

      if (status == AuthStatus.authenticated) {
        if (isOnSplash || isOnAuth) {
          final role = authProvider.user!.role;
          return role == UserRole.owner ? '/owner' : '/member';
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) {
          final role = state.extra as UserRole?;
          return LoginScreen(role: role ?? UserRole.member);
        },
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) {
          final role = state.extra as UserRole?;
          return SignupScreen(role: role ?? UserRole.owner);
        },
      ),
      // ── OWNER SHELL ─────────────────────────────────────────────────────
      ShellRoute(
        navigatorKey: _ownerShellKey,
        builder: (context, state, child) => OwnerShell(child: child),
        routes: [
          GoRoute(
            path: '/owner',
            builder: (context, state) => const OwnerDashboardScreen(),
          ),
          GoRoute(
            path: '/owner/members',
            builder: (context, state) => const MembersListScreen(),
          ),
          GoRoute(
            path: '/owner/payments',
            builder: (context, state) => const PaymentsScreen(),
          ),
          GoRoute(
            path: '/owner/attendance',
            builder: (context, state) => const AttendanceScreen(),
          ),
          GoRoute(
            path: '/owner/challenges',
            builder: (context, state) => const ChallengesLeaderboardScreen(),
          ),
          GoRoute(
            path: '/owner/profile',
            builder: (context, state) => const OwnerProfileScreen(),
          ),
          GoRoute(
            path: '/owner/notifications',
            builder: (context, state) => const NotificationsScreen(),
          ),
        ],
      ),
      // ── OWNER FULLSCREEN ─────────────────────────────────────────────────
      GoRoute(
        path: '/owner/members/add',
        builder: (context, state) {
          final memberId = state.extra as String?;
          return AddMemberScreen(memberId: memberId);
        },
      ),
      GoRoute(
        path: '/owner/members/:memberId',
        builder: (context, state) =>
            MemberDetailsScreen(memberId: state.pathParameters['memberId']!),
      ),
      GoRoute(
        path: '/owner/gym-settings',
        builder: (context, state) => const GymSettingsScreen(),
      ),
      // ── MEMBER SHELL ─────────────────────────────────────────────────────
      ShellRoute(
        navigatorKey: _memberShellKey,
        builder: (context, state, child) => MemberShell(child: child),
        routes: [
          GoRoute(
            path: '/member',
            builder: (context, state) => const MemberHomeScreen(),
          ),
          GoRoute(
            path: '/member/profile',
            builder: (context, state) => const MemberProfileScreen(),
          ),
          GoRoute(
            path: '/member/leaderboard',
            builder: (context, state) => const MemberLeaderboardScreen(),
          ),
          GoRoute(
            path: '/member/attendance',
            builder: (context, state) => const MemberQrCheckinScreen(),
          ),
          GoRoute(
            path: '/member/notifications',
            builder: (context, state) => const NotificationsScreen(),
          ),
        ],
      ),
    ],
  );
}
