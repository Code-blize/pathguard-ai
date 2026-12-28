import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pathguard_ai/features/hazards/index.dart';
import 'package:pathguard_ai/features/naira/index.dart';
import 'package:pathguard_ai/features/onboarding/index.dart';
import 'package:pathguard_ai/features/settings/index.dart';
import 'package:pathguard_ai/features/sos/index.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final consentAsync = ref.watch(consentProvider);

  return GoRouter(
    initialLocation: '/home',
    redirect: (BuildContext context, GoRouterState state) {
      final hasConsented = consentAsync.asData?.value ?? false;
      final onOnboarding = state.matchedLocation == '/onboarding';
      if (!hasConsented && !onOnboarding) return '/onboarding';
      if (hasConsented && onOnboarding) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const NavigationHubScreen(),
      ),
      GoRoute(
        path: '/hazards',
        builder: (context, state) => const HazardNavigationScreen(),
      ),
      GoRoute(
        path: '/naira',
        builder: (context, state) => const NairaCheckScreen(),
      ),
      GoRoute(
        path: '/sos',
        builder: (context, state) => const SosCaregiverScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
