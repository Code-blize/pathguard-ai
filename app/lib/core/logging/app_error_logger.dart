import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/theme/app_theme.dart';

class AppErrorLogger {
  final List<String> _recentEvents = <String>[];

  List<String> get recentEvents => List.unmodifiable(_recentEvents);

  void recordError(
    String tag,
    Object error, [
    StackTrace? stackTrace,
  ]) {
    final entry = '[${DateTime.now().toIso8601String()}] $tag: $error';
    _recentEvents.add(entry);
    if (_recentEvents.length > 50) _recentEvents.removeAt(0);
    developer.log(
      entry,
      name: 'PathGuardAI.$tag',
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
  }

  void recordInfo(String tag, String message) {
    final entry = '[${DateTime.now().toIso8601String()}] $tag: $message';
    _recentEvents.add(entry);
    if (_recentEvents.length > 50) _recentEvents.removeAt(0);
    developer.log(entry, name: 'PathGuardAI.$tag', level: 800);
  }

  void showUserFeedback(
    BuildContext context, {
    required String message,
    bool isError = false,
  }) {
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final colors = context.semanticColors;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError ? colors.critical : colors.clear,
          content: Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: isError ? colors.onCritical : colors.onClear,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ),
      );
  }
}

final appErrorLoggerProvider = Provider<AppErrorLogger>(
  (ref) => AppErrorLogger(),
);
