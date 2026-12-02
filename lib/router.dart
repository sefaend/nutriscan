import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nutri_scan/features/app.dart';
import 'package:nutri_scan/features/auth/forget_password_screen.dart';
import 'package:nutri_scan/features/auth/login_screen.dart';
import 'package:nutri_scan/features/auth/signup_screen.dart';
import 'package:nutri_scan/features/product/product_screen.dart';
import 'package:nutri_scan/features/profile/profile_screen.dart';
import 'package:nutri_scan/features/scanner/scanner_screen.dart';

import 'features/home/home_screen.dart';

final _rooterKey = GlobalKey<NavigatorState>();

class AppRoutes {
  AppRoutes._();

  static const String home = "/";
  static const String scanner = "/scanner";
  static const String profile = "/profile";
  static const String login = "/login";
  static const String signup = "/signup";
  static const String forgotPassword = '/forgot-password';
  static const String product = "/product/:barcode";
}

final router = GoRouter(
  initialLocation: AppRoutes.home,
  navigatorKey: _rooterKey,
  routes: [
    GoRoute(
      parentNavigatorKey: _rooterKey,
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rooterKey,
      path: AppRoutes.signup,
      builder: (context, state) => const SignupScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rooterKey,
      path: AppRoutes.product,
      // Tam sayfa yerine şeffaf "pop-up" sayfa: arkadaki ekran görünür kalır.
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.black54,
        barrierLabel: 'Kapat',
        transitionDuration: const Duration(milliseconds: 250),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        child: ProductScreen(barcode: state.pathParameters['barcode']!),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeIn,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    ),
    StatefulShellRoute(
      builder: (context, state, navigationShell) =>
          AppScreen(navigationShell: navigationShell),
      navigatorContainerBuilder: (context, navigationShell, children) =>
          AnimatedBranchContainer(
            currentIndex: navigationShell.currentIndex,
            children: children,
          ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.scanner,
              builder: (context, state) => const ScannerScreen(),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);