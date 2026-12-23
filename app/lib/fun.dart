import 'dart:math';

import 'package:flutter/material.dart';

import 'state.dart';
import 'theme.dart';

/// Xiao Shi, the lion-dance cub. Moods: hi, joy, oops, sleep, read.
class Cub extends StatelessWidget {
  const Cub(this.mood, {super.key, this.size = 140, this.pop = true});
  final String mood;
  final double size;
  final bool pop;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset('assets/art/cub_$mood.png',
        width: size, height: size, excludeFromSemantics: true, cacheWidth: (size * 3).round());
    if (!pop || MediaQuery.disableAnimationsOf(context)) return image;
    return TweenAnimationBuilder<double>(
      key: ValueKey(mood),
      tween: Tween(begin: .6, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      builder: (_, v, child) => Transform.scale(scale: v, alignment: Alignment.bottomCenter, child: child),
      child: image,
    );
  }
}

/// Paper confetti that falls once over the whole screen.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));
  final List<List<double>> bits = () {
    final r = Random();
    return List.generate(90, (_) => List.generate(6, (_) => r.nextDouble()));
  }();

  @override
  void initState() {
    super.initState();
    c.forward();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? const SizedBox.shrink()
      : IgnorePointer(child: CustomPaint(size: Size.infinite, painter: _ConfettiPainter(c, bits)));
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.bits) : super(repaint: t);
  final Animation<double> t;
  final List<List<double>> bits;
  static const colors = [Color(0xFFF0503A), gold, Color(0xFF3D63EE), Color(0xFF1FA58C), Color(0xFFF0508A)];

  @override
  void paint(Canvas canvas, Size size) {
    if (t.value >= 1) return;
    for (var i = 0; i < bits.length; i++) {
      final b = bits[i];
      final time = t.value * 1.5 - b[0] * .4;
      if (time <= 0) continue;
      final x = size.width * b[1] + sin(time * 6 + b[2] * 6) * 26;
      final y = -30 + (size.height + 60) * time * (.7 + b[3] * .5);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(time * 7 * (b[4] - .5) * 2)
        ..scale(1, cos(time * 10 + b[5] * 6))
        ..drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset.zero, width: 9 + b[2] * 5, height: 13), const Radius.circular(2)),
            Paint()..color = colors[i % colors.length].withAlpha((255 * (1 - t.value * t.value)).round()))
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

/// How many things are waiting.
class NewsDot extends StatelessWidget {
  const NewsDot(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
        padding: const EdgeInsets.symmetric(horizontal: 7),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(13)),
        child: Text('$count', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: onAccent)),
      );
}

/// A ring that fills up, with something in the middle.
class Ring extends StatelessWidget {
  const Ring({super.key, required this.share, required this.child, this.size = 58, this.width = 8});
  final double share, size, width;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(fit: StackFit.expand, children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: share),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => CircularProgressIndicator(
                value: v, strokeWidth: width, strokeCap: StrokeCap.round, color: gold, backgroundColor: line),
          ),
          Center(child: child),
        ]),
      );
}

/// A round seal with a brush character: gold when earned, grey before.
class Seal extends StatelessWidget {
  const Seal(this.goal, {super.key, this.size = 64});
  final Goal goal;
  final double size;

  @override
  Widget build(BuildContext context) => Press(
        face: goal.done ? gold : surface,
        edge: goal.done ? goldDeep : line,
        border: goal.done ? null : line,
        radius: size,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(child: Text(goal.zh, style: brush(size * .56, color: goal.done ? night : inkSoft))),
        ),
      );
}

/// Today's three quests with their progress.
class QuestList extends StatelessWidget {
  const QuestList({super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final q in app.quests)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(children: [
              Icon(q.done ? Icons.check_circle_rounded : Icons.circle_outlined, color: q.done ? right : line, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(app.t('quest_${q.id}'), style: body.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Bar(q.share),
                ]),
              ),
              const SizedBox(width: 12),
              Text('${min(q.have, q.need)}/${q.need}', style: soft.copyWith(fontWeight: FontWeight.w700)),
            ]),
          ),
      ]);
}

class Bar extends StatelessWidget {
  const Bar(this.share, {super.key, this.height = 10});
  final double share, height;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(color: line, borderRadius: BorderRadius.circular(height)),
        alignment: Alignment.centerLeft,
        child: LayoutBuilder(
          builder: (_, c) => AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            width: c.maxWidth * share,
            decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(height)),
          ),
        ),
      );
}
