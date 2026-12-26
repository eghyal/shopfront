import 'package:paving_motion/paving_motion.dart';
import 'package:material_ui/material_ui.dart';

abstract final class ShopMotion {
  static const curve = MotionTokens.enterScreen;
  static const enter = MotionTokens.moderate;
  static const fast = MotionTokens.fast;
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true ||
      MediaQuery.maybeReduceMotionOf(context) == true;

  static Duration duration(BuildContext context, Duration normal) =>
      reduced(context) ? Duration.zero : normal;
}

class ShopTransitions extends PageTransitionsBuilder {
  const ShopTransitions();
  @override
  Duration get transitionDuration => MotionTokens.moderate;
  @override
  Duration get reverseTransitionDuration => MotionTokens.fast;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (ShopMotion.reduced(context)) return child;
    return LayeredPage(animation, secondaryAnimation, child);
  }
}

/// Animate once on insertion. No per-item timers, even when a list is disposed.
class ShopReveal extends StatelessWidget {
  const ShopReveal({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;
  @override
  Widget build(BuildContext context) {
    if (ShopMotion.reduced(context)) return child;
    final delay = index.clamp(0, 3) * MotionTokens.staggerStep.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ShopMotion.enter.inMilliseconds + delay),
      curve: Interval(
        delay / (ShopMotion.enter.inMilliseconds + delay),
        1,
        curve: ShopMotion.curve,
      ),
      child: child,
      builder: (_, t, content) => Transform.translate(
        offset: Offset(0, (1 - t) * 14),
        child: Opacity(opacity: .58 + .42 * t, child: content),
      ),
    );
  }
}

/// Listen without taking the tap or scroll gesture away from the child.
class ShopPress extends StatefulWidget {
  const ShopPress({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<ShopPress> createState() => _ShopPressState();
}

class _ShopPressState extends State<ShopPress> {
  static final _claimed = Expando<bool>();
  int? _pointer;
  Offset? _origin;
  void _release(PointerEvent event) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    if (_origin != null) setState(() => _origin = null);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) {
      final original = event.original ?? event;
      if (_claimed[original] == true || _pointer != null) return;
      _claimed[original] = true;
      if (widget.enabled && !ShopMotion.reduced(context)) {
        _pointer = event.pointer;
        setState(() => _origin = event.position);
      }
    },
    onPointerMove: (event) {
      if (_origin != null && (_origin! - event.position).distance > 10) {
        _release(event);
      }
    },
    onPointerCancel: _release,
    onPointerUp: _release,
    child: SpringValue(
      target: _origin != null && widget.enabled && !ShopMotion.reduced(context)
          ? MotionTokens.pressedScale
          : 1,
      builder: (_, value, child) =>
          Transform.scale(scale: value, transformHitTests: false, child: child),
      child: widget.child,
    ),
  );
}
