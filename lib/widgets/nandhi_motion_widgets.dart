import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/nandhi_theme.dart';

/// 01 / 10 · TOGGLE SQUASH
/// Spring-physics toggle switch where the circular knob stretches horizontally into a pill
/// while sliding across the track, then squashes back into a crisp circle on landing.
class NandhiSquashToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color activeColor;

  const NandhiSquashToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = NandhiColors.nandhiRed,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: enabled ? () => onChanged!(!value) : null,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: value ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutBack,
        builder: (context, t, _) {
          final clamped = t.clamp(0.0, 1.0);
          final stretch = math.sin(clamped * math.pi);
          const trackW = 52.0;
          const trackH = 30.0;
          const baseKnob = 22.0;
          final knobW = baseKnob + (10.0 * stretch);
          final knobH = baseKnob - (2.0 * stretch);
          final maxTravel = trackW - knobW - 8.0;
          final left = 4.0 + (maxTravel * clamped);
          final trackColor = value
              ? (enabled ? activeColor : activeColor.withOpacity(0.45))
              : cs.surfaceContainerHighest;

          return Container(
            width: trackW,
            height: trackH,
            decoration: BoxDecoration(
              color: trackColor,
              borderRadius: BorderRadius.circular(trackH / 2),
              border: Border.all(
                color: value ? Colors.transparent : cs.outline.withOpacity(0.4),
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: left,
                  top: (trackH - knobH) / 2,
                  child: Container(
                    width: knobW,
                    height: knobH,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(knobH / 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.18),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// 02 / 10 · HOLD TO CONFIRM
/// Destructive button with smooth left-to-right progress fill while pressed;
/// releasing before 100% drains the fill smoothly back to 0%.
class NandhiHoldToConfirmButton extends StatefulWidget {
  final String label;
  final VoidCallback onConfirmed;
  final Duration holdDuration;
  final IconData icon;
  final Color fillColor;

  const NandhiHoldToConfirmButton({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.holdDuration = const Duration(milliseconds: 1100),
    this.icon = Icons.delete_forever_rounded,
    this.fillColor = NandhiColors.nandhiRed,
  });

  @override
  State<NandhiHoldToConfirmButton> createState() => _NandhiHoldToConfirmButtonState();
}

class _NandhiHoldToConfirmButtonState extends State<NandhiHoldToConfirmButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.holdDuration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _holding = false;
          widget.onConfirmed();
          _ctrl.value = 0;
        }
      });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _startHold() {
    setState(() => _holding = true);
    _ctrl.forward();
  }

  void _cancelHold() {
    if (!mounted) return;
    setState(() => _holding = false);
    if (_ctrl.value > 0) {
      _ctrl.animateBack(0, duration: const Duration(milliseconds: 240), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Screen-reader users cannot press-and-hold: expose a direct, clearly labelled confirm action.
    return Semantics(
      button: true,
      label: '${widget.label} (hold to confirm)',
      onTap: widget.onConfirmed,
      excludeSemantics: true,
      child: GestureDetector(
      onTapDown: (_) => _startHold(),
      onTapUp: (_) => _cancelHold(),
      onTapCancel: _cancelHold,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final pct = (_ctrl.value * 100).round();
          final overHalf = _ctrl.value > 0.45;
          return Container(
            height: 48,
            decoration: BoxDecoration(
              color: widget.fillColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.fillColor.withOpacity(0.4)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: _ctrl.value.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: Container(color: widget.fillColor),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.icon,
                      size: 18,
                      color: overHalf ? Colors.white : widget.fillColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _holding ? 'Hold... $pct%' : widget.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: overHalf ? Colors.white : widget.fillColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    ));
  }
}

/// 03 / 10 · MAGNETIC BUTTON
/// Primary CTA where button body leans toward cursor/touch offset while inner text
/// translates slightly further for 2-layer parallax.
class NandhiMagneticButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Widget? trailing;

  const NandhiMagneticButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.backgroundColor = NandhiColors.nandhiRed,
    this.foregroundColor = Colors.white,
    this.trailing,
  });

  @override
  State<NandhiMagneticButton> createState() => _NandhiMagneticButtonState();
}

class _NandhiMagneticButtonState extends State<NandhiMagneticButton> {
  Offset _offset = Offset.zero;
  bool _pressed = false;

  void _updateOffset(Offset localPos, Size size) {
    if (size.width <= 0 || size.height <= 0 || widget.onPressed == null) return;
    final dx = ((localPos.dx / size.width) - 0.5).clamp(-0.5, 0.5);
    final dy = ((localPos.dy / size.height) - 0.5).clamp(-0.5, 0.5);
    setState(() => _offset = Offset(dx * 10, dy * 6));
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth.isFinite ? constraints.maxWidth : 240, 50);
        return MouseRegion(
          onHover: (e) => _updateOffset(e.localPosition, size),
          onExit: (_) => setState(() => _offset = Offset.zero),
          child: GestureDetector(
            onTapDown: (d) {
              setState(() => _pressed = true);
              _updateOffset(d.localPosition, size);
            },
            onTapUp: (_) => setState(() {
              _pressed = false;
              _offset = Offset.zero;
            }),
            onTapCancel: () => setState(() {
              _pressed = false;
              _offset = Offset.zero;
            }),
            onTap: widget.onPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              height: 50,
              transform: Matrix4.identity()
                ..translate(_offset.dx, _offset.dy)
                ..scale(_pressed ? 0.97 : 1.0),
              transformAlignment: Alignment.center,
              decoration: BoxDecoration(
                color: enabled ? widget.backgroundColor : widget.backgroundColor.withOpacity(0.45),
                borderRadius: BorderRadius.circular(14),
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: widget.backgroundColor.withOpacity(0.28),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : null,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                transform: Matrix4.translationValues(_offset.dx * 0.45, _offset.dy * 0.45, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, color: widget.foregroundColor, size: 18),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.foregroundColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    if (widget.trailing != null) ...[
                      const SizedBox(width: 8),
                      widget.trailing!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 04 / 10 · TAB PILL GLIDE
/// Segmented tab bar where the leading edge accelerates forward first while the trailing edge
/// catches up with spring easing.
class NandhiGlideTabBar extends StatefulWidget {
  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final Color pillColor;

  const NandhiGlideTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelect,
    this.pillColor = NandhiColors.nandhiRed,
  });

  @override
  State<NandhiGlideTabBar> createState() => _NandhiGlideTabBarState();
}

class _NandhiGlideTabBarState extends State<NandhiGlideTabBar> {
  int _prevIndex = 0;

  @override
  void didUpdateWidget(covariant NandhiGlideTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _prevIndex = oldWidget.selectedIndex;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tabs.isEmpty) return const SizedBox.shrink();
    final safeIdx = widget.selectedIndex.clamp(0, widget.tabs.length - 1);
    final movingRight = safeIdx >= _prevIndex;
    final cs = Theme.of(context).colorScheme;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabW = constraints.maxWidth / widget.tabs.length;
          return Stack(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: safeIdx.toDouble()),
                duration: movingRight ? const Duration(milliseconds: 340) : const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                builder: (context, leftIdx, _) {
                  return TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: (safeIdx + 1).toDouble()),
                    duration: movingRight ? const Duration(milliseconds: 200) : const Duration(milliseconds: 340),
                    curve: Curves.easeOutCubic,
                    builder: (context, rightIdx, __) {
                      final startX = tabW * math.min(leftIdx, rightIdx);
                      final width = math.max(tabW * 0.65, tabW * (rightIdx - leftIdx).abs());
                      return Positioned(
                        left: startX,
                        top: 0,
                        bottom: 0,
                        width: width,
                        child: Container(
                          decoration: BoxDecoration(
                            color: widget.pillColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              Row(
                children: List.generate(widget.tabs.length, (i) {
                  final selected = i == safeIdx;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => widget.onSelect(i),
                      child: Center(
                        child: Text(
                          widget.tabs[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: selected ? Colors.white : cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 05 / 10 · SKELETON HANDOFF
/// Directional shimmer highlight wave that progressively reveals the live card underneath.
class NandhiSkeletonHandoff extends StatefulWidget {
  final bool isLoading;
  final double skeletonHeight;
  final Widget child;

  const NandhiSkeletonHandoff({
    super.key,
    required this.isLoading,
    this.skeletonHeight = 92,
    required this.child,
  });

  @override
  State<NandhiSkeletonHandoff> createState() => _NandhiSkeletonHandoffState();
}

class _NandhiSkeletonHandoffState extends State<NandhiSkeletonHandoff>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedCrossFade(
      duration: const Duration(milliseconds: 380),
      crossFadeState: widget.isLoading ? CrossFadeState.showFirst : CrossFadeState.showSecond,
      firstChild: AnimatedBuilder(
        animation: _waveCtrl,
        builder: (context, _) {
          final v = _waveCtrl.value * 2 - 0.5;
          return Container(
            height: widget.skeletonHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment(v - 0.6, -0.3),
                end: Alignment(v + 0.6, 0.3),
                colors: [
                  cs.surfaceContainerHighest,
                  cs.surfaceContainerHighest.withOpacity(0.45),
                  cs.surfaceContainerHighest,
                ],
              ),
            ),
          );
        },
      ),
      secondChild: widget.child,
    );
  }
}

/// 06 / 10 · BUTTON TO PROGRESS
/// Morphs a pill button vertically into a horizontal progress bar with live 0-100% counter,
/// then morphs back into a completion pill.
class NandhiProgressMorphButton extends StatelessWidget {
  final String idleLabel;
  final String completedLabel;
  final double progress;
  final bool isUploading;
  final bool isCompleted;
  final VoidCallback onStart;
  final VoidCallback onCompletedTap;

  const NandhiProgressMorphButton({
    super.key,
    required this.idleLabel,
    required this.completedLabel,
    required this.progress,
    required this.isUploading,
    required this.isCompleted,
    required this.onStart,
    required this.onCompletedTap,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (progress.clamp(0.0, 1.0) * 100).round();
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: isUploading ? null : (isCompleted ? onCompletedTap : onStart),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            height: isUploading ? 14 : 44,
            decoration: BoxDecoration(
              color: isCompleted
                  ? NandhiColors.emeraldGreen
                  : (isUploading ? cs.surfaceContainerHighest : NandhiColors.nandhiRed),
              borderRadius: BorderRadius.circular(22),
            ),
            clipBehavior: Clip.antiAlias,
            child: isUploading
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress.clamp(0.04, 1.0),
                      heightFactor: 1,
                      child: Container(color: NandhiColors.nandhiRed),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isCompleted ? Icons.file_open_rounded : Icons.upload_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isCompleted ? completedLabel : idleLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (isUploading) ...[
          const SizedBox(height: 4),
          Text(
            '$pct%',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: NandhiColors.nandhiRed,
            ),
          ),
        ],
      ],
    );
  }
}

/// 07 / 10 · ORIGIN-AWARE MENU
/// Scales smoothly out of the exact corner of the trigger button and collapses back into it.
class NandhiOriginMenu extends StatelessWidget {
  final bool expanded;
  final Alignment originAlignment;
  final Widget trigger;
  final Widget menuChild;

  const NandhiOriginMenu({
    super.key,
    required this.expanded,
    this.originAlignment = Alignment.topRight,
    required this.trigger,
    required this.menuChild,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        trigger,
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, anim) => ScaleTransition(
            scale: anim,
            alignment: originAlignment,
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: expanded
              ? Material(
                  key: const ValueKey('menu_open'),
                  elevation: 8,
                  borderRadius: BorderRadius.circular(14),
                  child: menuChild,
                )
              : const SizedBox.shrink(key: ValueKey('menu_closed')),
        ),
      ],
    );
  }
}

/// 08 / 10 · SEARCH EXPAND
/// Compact magnifying-glass button that unrolls smoothly into a full pill search input
/// with a shortcut badge while sliding the icon to the left edge.
class NandhiExpandingSearchPill extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hintText;
  final String shortcutHint;

  const NandhiExpandingSearchPill({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hintText = 'Search workshops, services...',
    this.shortcutHint = '⌘K',
  });

  @override
  State<NandhiExpandingSearchPill> createState() => _NandhiExpandingSearchPillState();
}

class _NandhiExpandingSearchPillState extends State<NandhiExpandingSearchPill> {
  late bool _expanded = widget.controller.text.isNotEmpty;
  final FocusNode _focus = FocusNode();
  bool _hadFocus = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _hadFocus = true;
      } else if (_hadFocus && widget.controller.text.isEmpty && mounted) {
        // abandoned while empty: roll back into the magnifier button
        setState(() {
          _expanded = false;
          _hadFocus = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 320.0;
        return Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
          onTap: _expanded ? null : () => setState(() => _expanded = true),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            width: _expanded ? maxW : 46,
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: cs.outline.withOpacity(0.35)),
            ),
            child: Row(
              children: [
                const Icon(Icons.search_rounded, color: NandhiColors.nandhiRed, size: 20),
                if (_expanded) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      autofocus: true,
                      onChanged: (v) {
                        setState(() {});
                        widget.onChanged(v);
                      },
                      decoration: InputDecoration(
                        hintText: widget.hintText,
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  if (widget.controller.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        widget.controller.clear();
                        widget.onChanged('');
                        setState(() {});
                      },
                      child: const Icon(Icons.close_rounded, size: 18),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: cs.outline.withOpacity(0.3)),
                      ),
                      child: Text(
                        widget.shortcutHint,
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ));
      },
    );
  }
}

/// 09 / 10 · VELOCITY TILT
/// Floating value tooltip bubble above slider thumb that tilts proportionally
/// to horizontal drag velocity and springs upright when stopped.
class NandhiVelocitySlider extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final String Function(double) labelBuilder;

  const NandhiVelocitySlider({
    super.key,
    required this.value,
    this.min = 0,
    this.max = 100,
    required this.onChanged,
    required this.labelBuilder,
  });

  @override
  State<NandhiVelocitySlider> createState() => _NandhiVelocitySliderState();
}

class _NandhiVelocitySliderState extends State<NandhiVelocitySlider> {
  double _velocity = 0;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final span = (widget.max - widget.min).clamp(0.001, double.infinity);
    final frac = ((widget.value - widget.min) / span).clamp(0.0, 1.0);
    final tiltRad = (_velocity * 0.015).clamp(-0.32, 0.32);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 280.0;
        final thumbX = (maxW - 24) * frac;
        return SizedBox(
          height: 64,
          child: Stack(
            children: [
              Positioned(
                left: thumbX,
                top: 0,
                child: AnimatedRotation(
                  turns: tiltRad / (2 * math.pi),
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOutBack,
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: NandhiColors.nandhiRed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      widget.labelBuilder(widget.value),
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) {
                    setState(() => _velocity = d.delta.dx);
                    final nextFrac = (frac + d.delta.dx / maxW).clamp(0.0, 1.0);
                    widget.onChanged(widget.min + nextFrac * span);
                    _resetTimer?.cancel();
                    _resetTimer = Timer(const Duration(milliseconds: 90), () {
                      if (mounted) setState(() => _velocity = 0);
                    });
                  },
                  onHorizontalDragEnd: (_) => setState(() => _velocity = 0),
                  child: SizedBox(
                    height: 30,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: frac,
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: NandhiColors.nandhiRed,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                        Positioned(
                          left: thumbX,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: NandhiColors.nandhiRed, width: 2.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 10 / 10 · LIQUID HEART
/// Favorite heart icon that fills from bottom to top like liquid with a subtle sloshing wave
/// before settling solid.
class NandhiLiquidHeartButton extends StatefulWidget {
  final bool isFavorite;
  final VoidCallback onToggle;
  final double size;
  final Color activeColor;

  const NandhiLiquidHeartButton({
    super.key,
    required this.isFavorite,
    required this.onToggle,
    this.size = 24,
    this.activeColor = NandhiColors.nandhiRed,
  });

  @override
  State<NandhiLiquidHeartButton> createState() => _NandhiLiquidHeartButtonState();
}

class _NandhiLiquidHeartButtonState extends State<NandhiLiquidHeartButton>
    with TickerProviderStateMixin {
  late final AnimationController _fillCtrl;
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _fillCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 580),
      value: widget.isFavorite ? 1.0 : 0.0,
    );
    _waveCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat();
  }

  @override
  void didUpdateWidget(covariant NandhiLiquidHeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) {
      if (widget.isFavorite) {
        _fillCtrl.forward();
      } else {
        _fillCtrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _fillCtrl.dispose();
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onToggle,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: AnimatedBuilder(
          animation: Listenable.merge([_fillCtrl, _waveCtrl]),
          builder: (context, _) {
            return CustomPaint(
              size: Size.square(widget.size),
              painter: _LiquidHeartPainter(
                fill: _fillCtrl.value,
                wavePhase: _waveCtrl.value * 2 * math.pi,
                activeColor: widget.activeColor,
                outlineColor: widget.isFavorite ? widget.activeColor : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LiquidHeartPainter extends CustomPainter {
  final double fill;
  final double wavePhase;
  final Color activeColor;
  final Color outlineColor;

  const _LiquidHeartPainter({
    required this.fill,
    required this.wavePhase,
    required this.activeColor,
    required this.outlineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final heart = Path()
      ..moveTo(w * 0.5, h * 0.88)
      ..cubicTo(w * 0.1, h * 0.62, 0, h * 0.34, w * 0.25, h * 0.18)
      ..cubicTo(w * 0.40, h * 0.08, w * 0.50, h * 0.20, w * 0.50, h * 0.28)
      ..cubicTo(w * 0.50, h * 0.20, w * 0.60, h * 0.08, w * 0.75, h * 0.18)
      ..cubicTo(w, h * 0.34, w * 0.90, h * 0.62, w * 0.50, h * 0.88)
      ..close();

    if (fill > 0.01) {
      canvas.save();
      canvas.clipPath(heart);
      final levelY = h * (1.0 - fill);
      final amp = (fill > 0.05 && fill < 0.95) ? h * 0.08 : 0.0;
      final liquid = Path()
        ..moveTo(0, h)
        ..lineTo(0, levelY);
      for (double x = 0; x <= w; x += 2) {
        final y = levelY + math.sin((x / w) * 2 * math.pi + wavePhase) * amp;
        liquid.lineTo(x, y);
      }
      liquid
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(liquid, Paint()..color = activeColor);
      canvas.restore();
    }

    canvas.drawPath(
      heart,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.08,
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidHeartPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.wavePhase != wavePhase || oldDelegate.outlineColor != outlineColor;
}
