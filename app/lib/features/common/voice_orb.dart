import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// What the app is doing with sound right now. Each state has its own colours,
/// motion and label, so people can always tell whether they were heard.
enum VoicePhase { idle, listening, thinking, speaking }

const _rainbow = [
  Color(0xFF00A39A), Color(0xFF5FD3C3), Color(0xFF7AA7FF), Color(0xFFFF9B7A), Color(0xFFFFD36E), Color(0xFF00A39A)
];
const _blues = [Color(0xFF3E6BFF), Color(0xFF7AA7FF), Color(0xFFB9CCFF), Color(0xFF5E8BFF), Color(0xFF3E6BFF)];
const _calm = [Color(0xFF7FB8B1), Color(0xFFB9CCFF), Color(0xFFE0CCFF), Color(0xFFA9D8D0), Color(0xFF7FB8B1)];

extension VoicePhaseLook on VoicePhase {
  List<Color> get colors => switch (this) {
        VoicePhase.speaking => _blues,
        VoicePhase.thinking => _calm,
        _ => _rainbow,
      };

  Color get color => switch (this) {
        VoicePhase.listening => AppColors.teal,
        VoicePhase.thinking => AppColors.secondary,
        VoicePhase.speaking => AppColors.speaking,
        VoicePhase.idle => AppColors.teal,
      };

  Color get glow => switch (this) {
        VoicePhase.speaking => const Color(0x733E6BFF),
        VoicePhase.thinking => const Color(0x40B9CCFF),
        _ => const Color(0x7300A39A),
      };

  IconData? get icon => switch (this) {
        VoicePhase.idle => Icons.mic_rounded,
        _ => null,
      };

  String label({bool hi = false}) => switch (this) {
        VoicePhase.listening => hi ? 'सुन रही हूँ' : 'Listening',
        VoicePhase.thinking => hi ? 'सोच रही हूँ' : 'Thinking',
        VoicePhase.speaking => hi ? 'बोल रही हूँ' : 'Speaking',
        VoicePhase.idle => hi ? 'बोलने के लिए छुएँ' : 'Tap to speak',
      };

  String hint({bool hi = false}) => switch (this) {
        VoicePhase.listening => hi ? 'बोलिए, फिर रुकिए' : 'Speak, then pause',
        VoicePhase.thinking => hi ? 'एक पल' : 'One moment',
        VoicePhase.speaking => hi ? 'रोकने के लिए छुएँ' : 'Tap to stop',
        VoicePhase.idle => '',
      };
}

/// The living voice orb.
class VoiceOrb extends StatefulWidget {
  const VoiceOrb({
    super.key,
    required this.phase,
    this.level = 0,
    this.onTap,
    this.size = 148,
    this.showLabel = true,
    this.hindi = false,
    this.onDark = false,
    this.rings = true,
  });

  final VoicePhase phase;

  /// Microphone level 0..1 while listening.
  final double level;
  final VoidCallback? onTap;
  final double size;
  final bool showLabel;
  final bool hindi;
  final bool onDark;
  final bool rings;

  @override
  State<VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<VoiceOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _t =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.phase;
    final s = widget.size;
    final level = widget.level.clamp(0.0, 1.0);
    final speed = switch (p) { VoicePhase.thinking => 3.0, VoicePhase.speaking => 1.6, VoicePhase.listening => 1.2, _ => 0.6 };
    return Semantics(
      button: widget.onTap != null,
      label: '${p.label()}. ${p.hint()}',
      liveRegion: true,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          onTap: widget.onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: s * 1.5,
            height: s * 1.5,
            child: AnimatedBuilder(
              animation: _t,
              builder: (context, _) {
                final t = _t.value;
                final breathe = (math.sin(t * 2 * math.pi * 3) + 1) / 2;
                final pulse = switch (p) {
                  VoicePhase.listening => level,
                  VoicePhase.speaking => breathe * 0.7,
                  VoicePhase.thinking => breathe * 0.25,
                  VoicePhase.idle => breathe * 0.15,
                };
                final ringColor = widget.onDark ? Colors.white : p.color;
                return Stack(alignment: Alignment.center, children: [
                  if (widget.rings) ...[
                    _ring(s * (1.18 + 0.28 * pulse), ringColor.withValues(alpha: widget.onDark ? 0.22 : 0.18)),
                    _ring(s * (1.38 + 0.34 * pulse), ringColor.withValues(alpha: widget.onDark ? 0.12 : 0.10)),
                  ],
                  Transform.scale(
                    scale: 1 + 0.05 * pulse,
                    child: Container(
                      width: s,
                      height: s,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: p.glow, blurRadius: s * 0.45, spreadRadius: s * 0.02)],
                        gradient: SweepGradient(
                          colors: p.colors,
                          transform: GradientRotation(t * 2 * math.pi * speed),
                        ),
                      ),
                      child: Stack(alignment: Alignment.center, children: [
                        // glossy highlight, like light on a glass marble
                        Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              center: Alignment(-0.35, -0.45),
                              radius: 0.75,
                              colors: [Color(0xF2FFFFFF), Color(0x40FFFFFF), Color(0x00FFFFFF)],
                              stops: [0, 0.45, 1],
                            ),
                          ),
                        ),
                        if (p.icon != null) Icon(p.icon, color: Colors.white, size: s * 0.34),
                      ]),
                    ),
                  ),
                ]);
              },
            ),
          ),
        ),
        if (widget.showLabel) ...[
          const SizedBox(height: Space.xs),
          AnimatedSwitcher(
            duration: Motion.quick,
            child: _StatePill(key: ValueKey(p), phase: p, hindi: widget.hindi, onDark: widget.onDark),
          ),
        ],
      ]),
    );
  }

  Widget _ring(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: 2)),
      );
}

class _StatePill extends StatelessWidget {
  const _StatePill({super.key, required this.phase, required this.hindi, required this.onDark});
  final VoicePhase phase;
  final bool hindi;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final fg = onDark ? Colors.white : phase.color;
    return Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
        decoration: BoxDecoration(
          color: onDark ? Colors.white.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: onDark ? Colors.white24 : AppColors.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(shape: BoxShape.circle, color: phase.colors[phase == VoicePhase.speaking ? 0 : 1])),
          const SizedBox(width: Space.s),
          Text(phase.label(hi: hindi), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: fg)),
        ]),
      ),
      if (phase.hint(hi: hindi).isNotEmpty) ...[
        const SizedBox(height: Space.xs),
        Text(phase.hint(hi: hindi),
            style: TextStyle(fontSize: 15, color: onDark ? Colors.white70 : AppColors.secondary)),
      ],
    ]);
  }
}

/// Small orb used as the app's avatar next to its chat bubbles.
class OrbAvatar extends StatelessWidget {
  const OrbAvatar({super.key, this.size = 40, this.phase = VoicePhase.idle});
  final double size;
  final VoicePhase phase;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(colors: phase.colors),
          boxShadow: [BoxShadow(color: phase.glow, blurRadius: 16)],
        ),
        child: Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
                center: Alignment(-0.35, -0.45), radius: 0.75, colors: [Color(0xE6FFFFFF), Color(0x00FFFFFF)]),
          ),
        ),
      );
}
