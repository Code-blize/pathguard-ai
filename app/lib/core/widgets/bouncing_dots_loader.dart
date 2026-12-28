import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/constants/app_constants.dart';

/// Custom theme-synced Bouncing Dots loader (replaces generic CircularProgressIndicator).
class BouncingDotsLoader extends ConsumerStatefulWidget {
  const BouncingDotsLoader({
    super.key,
    this.label = 'Loading',
    this.dotSize = 14.0,
    this.color,
  });

  final String label;
  final double dotSize;
  final Color? color;

  @override
  ConsumerState<BouncingDotsLoader> createState() => _BouncingDotsLoaderState();
}

class _BouncingDotsLoaderState extends ConsumerState<BouncingDotsLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = widget.color ?? Theme.of(context).colorScheme.primary;
    return Semantics(
      label: widget.label,
      liveRegion: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: List<Widget>.generate(3, (index) {
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final phase = (_controller.value * 2 * math.pi) - (index * 0.9);
              final offset = -math.sin(phase).clamp(0.0, 1.0) * 10.0;
              return Transform.translate(offset: Offset(0, offset), child: child);
            },
            child: Container(
              width: widget.dotSize,
              height: widget.dotSize,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
              decoration: BoxDecoration(
                color: activeColor,
                shape: BoxShape.circle,
              ),
            ),
          );
        }),
      ),
    );
  }
}
