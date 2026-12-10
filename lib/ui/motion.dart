import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Durate și curbe comune, după principiile de mișcare iOS: scurte, cu
/// decelerare lină, fără opriri bruște, și oprite complet când sistemul cere
/// „fără animații”.
abstract final class Motion {
  static const fast = Duration(milliseconds: 200);
  static const medium = Duration(milliseconds: 320);
  static const chart = Duration(milliseconds: 600);
  static const enter = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;

  /// O mică depășire, doar pentru elemente „jucăușe” (inelul de calorii).
  static const playful = Curves.easeOutBack;
}

/// Zero dacă utilizatorul a dezactivat animațiile în sistem.
Duration motionDuration(BuildContext context, Duration d) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : d;

/// Vibrație scurtă la o alegere (file, segmente, luni), doar pe telefon.
void selectionHaptic() {
  if (Platform.isAndroid || Platform.isIOS) HapticFeedback.selectionClick();
}

/// Se micșorează ușor cât e apăsat, ca butoanele de pe iPhone.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const PressScale({super.key, required this.child, this.onTap, this.scale = 0.97});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: motionDuration(context, Motion.fast),
          curve: Motion.enter,
          child: widget.child,
        ),
      );
}

/// Schimbă conținutul alunecând în direcția mișcării: +1 = vine din dreapta
/// (următorul), −1 = din stânga (anteriorul), 0 = doar estompare.
class DirectionalSwitcher extends StatelessWidget {
  final Widget child;
  final Object switchKey;
  final int direction;
  final double offset;
  const DirectionalSwitcher({
    super.key,
    required this.child,
    required this.switchKey,
    this.direction = 0,
    this.offset = 0.12,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: motionDuration(context, Motion.medium),
      switchInCurve: Motion.enter,
      switchOutCurve: Motion.exit,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, anim) {
        final incoming = child.key == ValueKey(switchKey);
        final dx = direction * offset * (incoming ? 1 : -1);
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(anim),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(key: ValueKey(switchKey), child: child),
    );
  }
}

/// Un număr care „se rostogolește” de la valoarea veche la cea nouă.
class AnimatedNumber extends StatelessWidget {
  final double value;
  final String Function(double) format;
  final TextStyle? style;
  final TextAlign? textAlign;
  const AnimatedNumber(
      {super.key, required this.value, required this.format, this.style, this.textAlign});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value),
        duration: motionDuration(context, Motion.chart),
        curve: Motion.enter,
        builder: (_, v, _) => Text(format(v), style: style, textAlign: textAlign),
      );
}

/// Intrare cu estompare și o mică alunecare în sus; [index] întârzie
/// elementele unei liste (doar primele 8, ca lista lungă să nu aștepte).
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int index;
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final d = motionDuration(context, Motion.medium);
    if (d == Duration.zero) return child;
    final delay = index.clamp(0, 8) * 0.06;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: d * (1 + delay * 3),
      curve: Interval(delay / (1 + delay), 1, curve: Motion.enter),
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: c),
      ),
      child: child,
    );
  }
}

/// Ca IndexedStack (păstrează starea filelor), dar fila aleasă apare cu
/// estompare și o ușoară mărire („fade through”).
class FadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;
  const FadeIndexedStack({super.key, required this.index, required this.children});

  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, value: 1);

  @override
  void didUpdateWidget(FadeIndexedStack old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _ctrl.duration = motionDuration(context, Motion.medium);
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final anim = CurvedAnimation(parent: _ctrl, curve: Motion.enter);
    return FadeTransition(
      opacity: anim,
      child: ScaleTransition(
        scale: Tween(begin: 0.98, end: 1.0).animate(anim),
        child: IndexedStack(index: widget.index, children: widget.children),
      ),
    );
  }
}

/// Dă graficelor un factor 0 → 1 la prima afișare și când se schimbă
/// [dataKey] (altă lună, altă perioadă): barele cresc, liniile se desenează.
class ChartReveal extends StatelessWidget {
  final Object? dataKey;
  final Widget Function(BuildContext context, double t) builder;
  const ChartReveal({super.key, this.dataKey, required this.builder});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        key: ValueKey(dataKey),
        tween: Tween(begin: 0, end: 1),
        duration: motionDuration(context, Motion.chart),
        curve: Motion.enter,
        builder: (context, t, _) => builder(context, t),
      );
}

/// Factorul pentru bara [i] din [n], ca barele să crească una după alta.
double staggered(double t, int i, int n) {
  if (n <= 1) return t;
  final start = 0.4 * i / (n - 1);
  return ((t - start) / (1 - start)).clamp(0.0, 1.0);
}
