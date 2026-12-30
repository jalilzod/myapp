import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'state.dart';
import 'theme.dart';

/// The look of the exam pages: photos of China from above, flat cards with
/// thin lines and quiet colours. It should feel like a serious test.

/// The photo of each level. The names are places of the lesson map.
const _places = ['changcheng', 'dunhuang', 'guilin', 'shenzhen', 'tiangong', 'yuanxiao'];
const _subjects = ['shanghai', 'gaotie', 'ciqi', 'suzhou', 'beidou'];
String examPhoto(int level) => level > 100
    ? 'assets/photos/map_${_subjects[level - 101]}.webp'
    : 'assets/photos/map_${_places[(level - 1).clamp(0, _places.length - 1)]}.webp';

const _numbers = [FontFeature.tabularFigures()];

/// Small wide letters above a title.
TextStyle capital(Color color, {double size = 12}) => TextStyle(
    fontSize: size, height: 1.3, letterSpacing: 1.6, fontWeight: FontWeight.w700, color: color);

/// A photo with a shade over it, so white text can be read.
class ShadedPhoto extends StatelessWidget {
  const ShadedPhoto(this.asset, {super.key, this.top = .35, this.bottom = .85, this.fadeTo});
  final String asset;
  final double top, bottom;
  final Color? fadeTo; // the photo melts into this colour at the end

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        Image.asset(asset, fit: BoxFit.cover, excludeFromSemantics: true),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: top),
                Colors.black.withValues(alpha: fadeTo == null ? top * .5 : .42),
                fadeTo ?? Colors.black.withValues(alpha: bottom),
              ],
              stops: fadeTo == null ? const [0, .4, 1] : const [0, .74, 1],
            ),
          ),
        ),
      ]);
}

/// The one important button of a page: flat and dark, or white on a photo.
class Solid extends StatelessWidget {
  const Solid(this.label, {super.key, required this.onPressed, this.onPhoto = false, this.quiet = false});
  final String label;
  final VoidCallback? onPressed;
  final bool onPhoto, quiet;

  @override
  Widget build(BuildContext context) {
    final face = quiet ? Colors.transparent : onPhoto ? Colors.white : ink;
    final text = quiet ? ink : onPhoto ? night : ground;
    return FilledButton(
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPressed!();
            },
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        backgroundColor: face,
        foregroundColor: text,
        elevation: 0,
        side: quiet ? BorderSide(color: line, width: 1.5) : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Text(label, textAlign: TextAlign.center, style: const TextStyle(height: 1.2)),
    );
  }
}

/// A flat card with a thin line.
class Flat extends StatelessWidget {
  const Flat({super.key, required this.child, this.onTap, this.on = false, this.face, this.edge,
      this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final VoidCallback? onTap;
  final bool on;
  final Color? face, edge;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: face ?? surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: edge ?? line, width: on ? 2 : 1),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            // The thicker line of a chosen card must not move the text.
            child: Padding(padding: (padding - EdgeInsets.all(on ? 1 : 0)).clamp(EdgeInsets.zero, EdgeInsetsGeometry.infinity), child: child),
          ),
        ),
      );
}

/// A thin line that fills up.
class Thread extends StatelessWidget {
  const Thread(this.share, {super.key, this.color, this.back, this.height = 3});
  final double share, height;
  final Color? color, back;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: share.clamp(0, 1)),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: LinearProgressIndicator(
              value: v, minHeight: height, color: color ?? brand, backgroundColor: back ?? line),
        ),
      );
}

/// The clock of an exam. It turns red in the last minute.
class ExamClock extends StatelessWidget {
  const ExamClock(this.left, {super.key});
  final int left;

  @override
  Widget build(BuildContext context) {
    final s = max(0, left), late = s < 60;
    return Container(
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
          color: late ? wrongPale : surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: late ? wrong : line)),
      child: Text('${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}',
          style: TextStyle(
              fontSize: 16, height: 1.2, fontWeight: FontWeight.w700, fontFeatures: _numbers, color: late ? wrong : ink)),
    );
  }
}

/// Moving sound bars while a recording plays. [share] is how far it is.
class SoundBars extends StatefulWidget {
  const SoundBars({super.key, required this.share, required this.playing});
  final double share;
  final bool playing;
  @override
  State<SoundBars> createState() => _SoundBarsState();
}

class _SoundBarsState extends State<SoundBars> with SingleTickerProviderStateMixin {
  late final wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  void _run() {
    final still = MediaQuery.disableAnimationsOf(context) || !widget.playing;
    still ? wave.stop() : wave.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(SoundBars old) {
    super.didUpdateWidget(old);
    if (old.playing != widget.playing) _run();
  }

  @override
  void dispose() {
    wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 44,
        width: double.infinity,
        child: CustomPaint(painter: _Wave(wave, widget.share, widget.playing, brand, line)),
      );
}

class _Wave extends CustomPainter {
  _Wave(this.time, this.share, this.playing, this.on, this.off) : super(repaint: time);
  final Animation<double> time;
  final double share;
  final bool playing;
  final Color on, off;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 7.0;
    final n = size.width ~/ step;
    final paint = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final a = .5 + .5 * sin(i * .9) * cos(i * .37 + 1);
      final move = playing ? .55 + .45 * sin(2 * pi * time.value + i * .55) : .75;
      final h = 3 + (size.height - 8) * a * move;
      final x = i * step + step / 2;
      paint.color = (i + .5) / n <= share ? on : off;
      canvas.drawLine(Offset(x, (size.height - h) / 2), Offset(x, (size.height + h) / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_Wave old) => old.share != share || old.playing != playing || old.on != on || old.off != off;
}

/// The score in a ring that closes when the page opens.
class ScoreRing extends StatelessWidget {
  const ScoreRing(this.score, this.full, {super.key, this.size = 200});
  final int score, full;
  final double size;

  @override
  Widget build(BuildContext context) {
    final share = full == 0 ? 0.0 : score / full;
    final color = share >= .6 ? right : accent;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: share),
      duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _Ring(v, color, line),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('${full == 0 ? 0 : (v * full).round()}',
                  style: TextStyle(
                      fontSize: size * .29, height: 1, fontWeight: FontWeight.w900, fontFeatures: _numbers, color: ink)),
              const SizedBox(height: 6),
              Text('/ $full', style: h2.copyWith(color: inkSoft, fontWeight: FontWeight.w500)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  _Ring(this.share, this.color, this.back);
  final double share;
  final Color color, back;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(7);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 9
      ..color = back;
    canvas.drawArc(box, 0, 2 * pi, false, paint);
    if (share > 0) canvas.drawArc(box, -pi / 2, 2 * pi * share, false, paint..color = color);
  }

  @override
  bool shouldRepaint(_Ring old) => old.share != share || old.color != color || old.back != back;
}

/// Name, small bar and points of one part.
class PartScore extends StatelessWidget {
  const PartScore({super.key, required this.name, required this.score, this.note});
  final String name;
  final int? score;
  final String? note;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Text(name, style: h2)),
          Text(score == null ? '—' : '$score',
              style: TextStyle(fontSize: 24, height: 1.1, fontWeight: FontWeight.w900, fontFeatures: _numbers, color: ink)),
        ]),
        const SizedBox(height: 10),
        if (score != null) Thread(score! / 100, height: 4, color: score! >= 60 ? right : accent),
        if (note != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(note!, style: soft)),
      ]);
}

/// White icons of the phone on a dark photo, dark ones on a light page.
class PhoneBar extends StatelessWidget {
  const PhoneBar({super.key, required this.child, this.light = true});
  final Widget child;
  final bool light;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: light || app.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark, child: child);
}
