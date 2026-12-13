import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// A rubber stamp that slams onto the surface.
///
/// On first build it scales from 1.8 to 1.0 with a small rotation settle over
/// 200ms (easeOutBack) and fires a heavy haptic. With reduced motion it
/// appears in its final state; the haptic still fires when [haptic] is true.
/// Rotation defaults to -10 degrees (spec range -8 to -12).
class Stamp extends StatefulWidget {
  const Stamp(
    this.text, {
    super.key,
    this.color = AppColors.signal,
    this.rotation = -10,
    this.fontSize = 40,
    this.haptic = true,
    this.animate = true,
  });

  /// Stamp text. Rendered uppercase.
  final String text;

  /// Ink colour for border and text.
  final Color color;

  /// Final tilt in degrees.
  final double rotation;

  final double fontSize;

  /// Fire [HapticFeedback.heavyImpact] when the slam starts.
  final bool haptic;

  /// Play the slam. False renders the final state immediately.
  final bool animate;

  @override
  State<Stamp> createState() => _StampState();
}

class _StampState extends State<Stamp> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.stamp,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.haptic) HapticFeedback.heavyImpact();
    if (widget.animate && !AppMotion.reduced(context)) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _controller, curve: AppMotion.stamp);
    final base = widget.rotation * math.pi / 180;
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: curved,
        builder: (BuildContext context, Widget? child) {
          final t = curved.value;
          return Opacity(
            opacity: _controller.value.clamp(0.0, 1.0).toDouble(),
            child: Transform.scale(
              scale: 1.8 - 0.8 * t,
              child: Transform.rotate(
                // Start 6 degrees past the final tilt and settle.
                angle: base - (1 - t) * 0.1,
                child: child,
              ),
            ),
          );
        },
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: widget.fontSize * 0.35,
            vertical: widget.fontSize * 0.08,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: widget.color, width: 3),
            borderRadius: AppRadii.cardBorder,
          ),
          child: Text(
            widget.text.toUpperCase(),
            style: AppText.display72.copyWith(
              fontSize: widget.fontSize,
              color: widget.color,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}
