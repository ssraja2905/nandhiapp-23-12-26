import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'nandhi_motion_widgets.dart';

// Drop-in motion versions of Material widgets. They keep the call-site parameters of the originals, so
// adopting them is just a rename:  ElevatedButton( -> MotionElevatedButton(  SwitchListTile( -> MotionSwitchListTile(

// ---------------------------------------------------------------------------------------------------------
// 03 / 10 · MAGNETIC BUTTON (touch version of hover)
// ---------------------------------------------------------------------------------------------------------

/// While a finger is down the child leans toward the touch point; [builder] also receives the normalised
/// touch position so the label can travel slightly further than the body (2-layer parallax).
/// Pointer events are only observed, so taps, ripples and semantics are untouched.
class MagneticLean extends StatefulWidget {
  final bool enabled;
  final Widget Function(BuildContext context, double nx, double ny) builder;

  const MagneticLean({super.key, this.enabled = true, required this.builder});

  @override
  State<MagneticLean> createState() => _MagneticLeanState();
}

class _MagneticLeanState extends State<MagneticLean> {
  double _nx = 0;
  double _ny = 0;
  bool _down = false;

  void _track(PointerEvent e) {
    if (!widget.enabled) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.isEmpty) return;
    final size = box.size;
    setState(() {
      _down = true;
      _nx = ((e.localPosition.dx / size.width) - 0.5).clamp(-0.5, 0.5) * 2;
      _ny = ((e.localPosition.dy / size.height) - 0.5).clamp(-0.5, 0.5) * 2;
    });
  }

  void _release(PointerEvent e) {
    if (!_down && _nx == 0 && _ny == 0) return;
    setState(() {
      _down = false;
      _nx = 0;
      _ny = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _track,
      onPointerMove: _track,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: TweenAnimationBuilder<Offset>(
        tween: Tween<Offset>(end: Offset(_nx, _ny)),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutBack,
        builder: (ctx, v, _) {
          return Transform(
            alignment: Alignment.center,
            // body: subtle lean toward the touch point
            transform: Matrix4.translationValues(v.dx * 3.0, v.dy * 2.0, 0) *
                Matrix4.rotationZ(v.dx * 0.014) *
                Matrix4.diagonal3Values(_down ? 0.97 : 1.0, _down ? 0.97 : 1.0, 1),
            child: widget.builder(ctx, v.dx, v.dy),
          );
        },
      ),
    );
  }
}

Widget _parallax(double nx, double ny, Widget child) =>
    Transform.translate(offset: Offset(nx * 3.0, ny * 2.0), child: child); // label: travels further than the body

Widget _iconLabel(Widget icon, Widget label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [icon, const SizedBox(width: 8), Flexible(child: label)],
    );

class MotionElevatedButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final ButtonStyle? style;
  final Widget? child;
  final Widget? icon;
  final Widget? label;

  const MotionElevatedButton({super.key, required this.onPressed, this.style, required this.child})
      : icon = null,
        label = null;

  const MotionElevatedButton.icon({super.key, required this.onPressed, this.style, required this.icon, required this.label})
      : child = null;

  @override
  Widget build(BuildContext context) {
    return MagneticLean(
      enabled: onPressed != null,
      builder: (ctx, nx, ny) => ElevatedButton(
        onPressed: onPressed,
        style: style,
        child: _parallax(nx, ny, child ?? _iconLabel(icon!, label!)),
      ),
    );
  }
}

class MotionOutlinedButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final ButtonStyle? style;
  final Widget? child;
  final Widget? icon;
  final Widget? label;

  const MotionOutlinedButton({super.key, required this.onPressed, this.style, required this.child})
      : icon = null,
        label = null;

  const MotionOutlinedButton.icon({super.key, required this.onPressed, this.style, required this.icon, required this.label})
      : child = null;

  @override
  Widget build(BuildContext context) {
    return MagneticLean(
      enabled: onPressed != null,
      builder: (ctx, nx, ny) => OutlinedButton(
        onPressed: onPressed,
        style: style,
        child: _parallax(nx, ny, child ?? _iconLabel(icon!, label!)),
      ),
    );
  }
}

class MotionFilledTonalButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final ButtonStyle? style;
  final Widget child;

  const MotionFilledTonalButton({super.key, required this.onPressed, this.style, required this.child});

  @override
  Widget build(BuildContext context) {
    return MagneticLean(
      enabled: onPressed != null,
      builder: (ctx, nx, ny) => FilledButton.tonal(
        onPressed: onPressed,
        style: style,
        child: _parallax(nx, ny, child),
      ),
    );
  }
}

class MotionFilledButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final ButtonStyle? style;
  final Widget icon;
  final Widget label;

  const MotionFilledButton.icon({super.key, required this.onPressed, this.style, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return MagneticLean(
      enabled: onPressed != null,
      builder: (ctx, nx, ny) => FilledButton(
        onPressed: onPressed,
        style: style,
        child: _parallax(nx, ny, _iconLabel(icon, label)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------
// 01 / 10 · TOGGLE SQUASH  (SwitchListTile drop-in)
// ---------------------------------------------------------------------------------------------------------

class MotionSwitchListTile extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? title;
  final Widget? subtitle;
  final Widget? secondary;
  final EdgeInsetsGeometry? contentPadding;
  final bool? dense;
  final bool isThreeLine;

  const MotionSwitchListTile({
    super.key,
    required this.value,
    required this.onChanged,
    this.title,
    this.subtitle,
    this.secondary,
    this.contentPadding,
    this.dense,
    this.isThreeLine = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: contentPadding,
      dense: dense,
      isThreeLine: isThreeLine,
      leading: secondary,
      title: title,
      subtitle: subtitle,
      trailing: NandhiSquashToggle(value: value, onChanged: onChanged),
      onTap: onChanged == null ? null : () => onChanged!(!value),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------
// 04 / 10 · TAB PILL GLIDE  (TabBar drop-in)
// ---------------------------------------------------------------------------------------------------------

/// Indicator whose leading edge races forward first while the trailing edge catches up (spring-like stretch),
/// then contracts exactly onto the destination tab.
class GlideTabIndicator extends Decoration {
  final TabController controller;
  final Color color;

  const GlideTabIndicator({required this.controller, required this.color});

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _GlidePainter(controller, color, onChanged);
}

class _GlidePainter extends BoxPainter {
  final TabController controller;
  final Color color;

  _GlidePainter(this.controller, this.color, VoidCallback? onChanged) : super(onChanged);

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null) return;
    final rect = offset & size;
    final anim = controller.animation?.value ?? controller.index.toDouble();
    final from = controller.previousIndex.toDouble();
    final to = controller.index.toDouble();
    final t = (to == from) ? 1.0 : ((anim - from) / (to - from)).clamp(0.0, 1.0);
    final movingRight = to >= from;
    final stretch = math.sin(math.pi * t) * rect.width; // 0 at both ends, max mid-flight
    final leading = stretch * 0.75;
    final trailing = stretch * 0.05;
    final left = movingRight ? rect.left - trailing : rect.left - leading;
    final right = movingRight ? rect.right + leading : rect.right + trailing;
    final bar = RRect.fromLTRBAndCorners(
      left,
      rect.bottom - 3,
      right,
      rect.bottom,
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
    );
    canvas.drawRRect(bar, Paint()..color = color);
  }
}

class MotionTabBar extends StatelessWidget implements PreferredSizeWidget {
  final TabController? controller;
  final List<Widget> tabs;
  final bool isScrollable;
  final Color? indicatorColor;
  final Color? labelColor;
  final Color? unselectedLabelColor;
  final TextStyle? labelStyle;
  final TabAlignment? tabAlignment;

  const MotionTabBar({
    super.key,
    this.controller,
    required this.tabs,
    this.isScrollable = false,
    this.indicatorColor,
    this.labelColor,
    this.unselectedLabelColor,
    this.labelStyle,
    this.tabAlignment,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kTextTabBarHeight);

  @override
  Widget build(BuildContext context) {
    final c = controller ?? DefaultTabController.of(context);
    return TabBar(
      controller: c,
      tabs: tabs,
      isScrollable: isScrollable,
      labelColor: labelColor,
      unselectedLabelColor: unselectedLabelColor,
      labelStyle: labelStyle,
      tabAlignment: tabAlignment,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: GlideTabIndicator(
        controller: c,
        color: indicatorColor ?? Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------
// 07 / 10 · ORIGIN-AWARE MENU  (PopupMenuButton drop-in)
// ---------------------------------------------------------------------------------------------------------

/// Opens an overlay menu that scales out of the exact corner of the trigger and collapses back into it.
class MotionPopupMenuButton<T> extends StatelessWidget {
  final T? initialValue;
  final ValueChanged<T>? onSelected;
  final PopupMenuItemBuilder<T> itemBuilder;
  final Widget? child;
  final Widget? icon;
  final String? tooltip;

  const MotionPopupMenuButton({
    super.key,
    this.initialValue,
    this.onSelected,
    required this.itemBuilder,
    this.child,
    this.icon,
    this.tooltip,
  });

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox;
    final topLeft = box.localToGlobal(Offset.zero);
    final rect = topLeft & box.size;
    final screen = MediaQuery.of(context).size;
    final alignRight = rect.center.dx > screen.width / 2;
    final openUp = rect.bottom > screen.height * 0.62;
    final origin = Alignment(alignRight ? 1 : -1, openUp ? 1 : -1);
    final items = itemBuilder(context);

    final picked = await showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close menu',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, _, __) {
        return Stack(
          children: [
            Positioned(
              left: alignRight ? null : rect.left,
              right: alignRight ? screen.width - rect.right : null,
              top: openUp ? null : rect.bottom + 4,
              bottom: openUp ? screen.height - rect.top + 4 : null,
              child: Material(
                elevation: 10,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: IntrinsicWidth(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 168, maxWidth: 280),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: items),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      transitionBuilder: (ctx, anim, secondary, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic);
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: const Interval(0, 0.6)),
          child: ScaleTransition(scale: Tween<double>(begin: 0.72, end: 1).animate(curved), alignment: origin, child: child),
        );
      },
    );
    if (picked != null) onSelected?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (ctx) => Tooltip(
        message: tooltip ?? '',
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _open(ctx),
          child: child ?? Padding(padding: const EdgeInsets.all(8), child: icon ?? const Icon(Icons.more_vert)),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------
// 05 / 10 · SKELETON HANDOFF  (directional shimmer mask reveal)
// ---------------------------------------------------------------------------------------------------------

/// While [loading] a shimmer wave sweeps the skeleton. When loading ends, that wave becomes a mask that moves
/// across the card and progressively reveals the live [child] underneath instead of swapping instantly.
class ShimmerReveal extends StatefulWidget {
  final bool loading;
  final Widget skeleton;
  final Widget child;

  const ShimmerReveal({super.key, required this.loading, required this.skeleton, required this.child});

  @override
  State<ShimmerReveal> createState() => _ShimmerRevealState();
}

class _ShimmerRevealState extends State<ShimmerReveal> with TickerProviderStateMixin {
  late final AnimationController _idle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
    value: widget.loading ? 0 : 1,
  );

  @override
  void didUpdateWidget(covariant ShimmerReveal old) {
    super.didUpdateWidget(old);
    if (old.loading != widget.loading) {
      widget.loading ? _reveal.animateTo(0, duration: const Duration(milliseconds: 200)) : _reveal.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_idle, _reveal]),
      builder: (context, _) {
        final p = Curves.fastOutSlowIn.transform(_reveal.value);
        final showSkeleton = p < 1;
        final showContent = p > 0;
        return Stack(
          children: [
            if (showSkeleton)
              ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (rect) {
                  if (!widget.loading) return const LinearGradient(colors: [Colors.transparent, Colors.transparent]).createShader(rect);
                  final x = -0.3 + 1.6 * _idle.value;
                  return LinearGradient(
                    begin: Alignment(-1 + 2 * (x - 0.18), 0),
                    end: Alignment(-1 + 2 * (x + 0.18), 0.4),
                    colors: [Colors.transparent, Colors.white.withValues(alpha: 0.45), Colors.transparent],
                  ).createShader(rect);
                },
                child: widget.skeleton,
              ),
            if (showContent)
              ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) {
                  if (p >= 1) return const LinearGradient(colors: [Colors.black, Colors.black]).createShader(rect);
                  const soft = 0.22;
                  final edge = p * (1 + soft);
                  final solidTo = (edge - soft).clamp(0.0, 1.0);
                  final fadeTo = edge.clamp(solidTo, 1.0);
                  return LinearGradient(
                    colors: const [Colors.black, Colors.black, Colors.transparent, Colors.transparent],
                    stops: [0, solidTo, fadeTo, 1],
                  ).createShader(rect);
                },
                child: widget.child,
              ),
          ],
        );
      },
    );
  }
}
