import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathguard_ai/core/index.dart';
import 'package:pathguard_ai/main.dart';
import 'package:pathguard_ai/services/audio/index.dart';

void main() {
  testWidgets(
    'enforces consent redirect, displays two giant half-screen mode buttons, and triggers P0 open_gutter alert',
    (WidgetTester tester) async {
      final vault = InMemoryKeyValueVault();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureVaultProvider.overrideWithValue(vault),
            audioCueServiceProvider.overrideWith(
              (ref) => AudioCueService(
                logger: ref.watch(appErrorLoggerProvider),
                enablePlatformAudio: false,
              ),
            ),
          ],
          child: const PathGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. GoRouter redirects unconsented session to /onboarding.
      expect(find.text('Welcome to PathGuard AI'), findsOneWidget);

      final agreeBtn = find.text('I Understand & Agree — Start PathGuard');
      await tester.ensureVisible(agreeBtn);
      await tester.pumpAndSettle();
      await tester.tap(agreeBtn);
      await tester.pumpAndSettle();

      // 2. Two giant half-screen mode buttons + dedicated SOS bar on /home.
      expect(find.text('HAZARD NAVIGATION'), findsOneWidget);
      expect(find.text('NAIRA NOTE CHECK'), findsOneWidget);
      expect(find.text('EMERGENCY CAREGIVER SOS (3s CANCEL)'), findsOneWidget);

      // 3. Enter Hazard Navigation and trigger P0 open_gutter.
      await tester.tap(find.text('HAZARD NAVIGATION'));
      await tester.pumpAndSettle();

      expect(find.text('PATH CLEAR'), findsOneWidget);
      final testGutterBtn = find.text('Test P0: open_gutter (Preempts Vehicle)');
      await tester.ensureVisible(testGutterBtn);
      await tester.pumpAndSettle();
      await tester.tap(testGutterBtn);
      await tester.pumpAndSettle();

      expect(find.text('CRITICAL HAZARD (P0)'), findsOneWidget);
      expect(find.textContaining('Open gutter'), findsOneWidget);
    },
  );

  testWidgets('BouncingDotsLoader renders without CircularProgressIndicator',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.buildDark(),
          home: const Scaffold(
            body: Center(child: BouncingDotsLoader(label: 'Scanning')),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(BouncingDotsLoader), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
