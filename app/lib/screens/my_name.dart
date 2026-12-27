import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../names.dart';
import '../state.dart';
import '../theme.dart';
import '../tones.dart';
import 'tone_check.dart';

/// Type your name, get a Chinese one, and share it as a picture.
class MyName extends StatefulWidget {
  const MyName({super.key});
  @override
  State<MyName> createState() => _MyNameState();
}

class _MyNameState extends State<MyName> {
  final input = TextEditingController();
  final card = GlobalKey();
  final shareButton = GlobalKey();
  bool woman = false, busy = false;
  List<ChineseName> names = const [];
  int pick = 0;

  @override
  void dispose() {
    input.dispose();
    app.voice.stop();
    super.dispose();
  }

  void _make() {
    final n = chineseNames(input.text, woman: woman);
    if (n.isEmpty) {
      toast(context, app.t('name_type'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      names = n;
      pick = 0;
    });
  }

  Future<void> _share() async {
    setState(() => busy = true);
    try {
      final box = card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final b = shareButton.currentContext?.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes!.buffer.asUint8List(), mimeType: 'image/png')],
        fileNameOverrides: const ['my-chinese-name.png'],
        text: '${app.t('name_mine')}: ${names[pick].zh}. Hanora',
        sharePositionOrigin: b == null ? null : b.localToGlobal(Offset.zero) & b.size,
      ));
    } catch (e) {
      debugPrint('Not shared: $e');
      if (mounted) toast(context, app.t('name_share_failed'));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 32), children: [
          Text(app.t('my_name'), style: h1),
          const SizedBox(height: 6),
          Text(app.t('my_name_about'), style: soft),
          const SizedBox(height: 16),
          TextField(
            controller: input,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            maxLength: 30,
            autocorrect: false,
            style: body.copyWith(fontSize: 18),
            decoration: InputDecoration(hintText: app.t('name_type'), counterText: ''),
            onSubmitted: (_) => _make(),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _choice('name_man', false)),
            const SizedBox(width: 10),
            Expanded(child: _choice('name_woman', true)),
          ]),
          const SizedBox(height: 14),
          BigButton(app.t('name_make'), onPressed: _make),
          if (names.isNotEmpty) ...[
            const SizedBox(height: 24),
            RepaintBoundary(key: card, child: NameCard(names[pick], own: input.text.trim())),
            const SizedBox(height: 14),
            Row(children: [
              for (var i = 0; i < names.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: Panel(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    color: i == pick ? brandPale : null,
                    border: i == pick ? brand : null,
                    onTap: () => setState(() => pick = i),
                    child: Column(children: [
                      FittedBox(child: Text(names[i].zh, style: hanzi(26))),
                      FittedBox(child: Text(names[i].py.join(' '), style: soft)),
                    ]),
                  ),
                ),
              ],
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                  child: QuietButton(app.t('listen'),
                      icon: Icons.volume_up_rounded, onPressed: () => app.voice.say(names[pick].zh))),
              const SizedBox(width: 10),
              Expanded(
                  child: QuietButton(app.t('tc_speak'),
                      icon: Icons.mic_rounded,
                      onPressed: () => push(
                          context, ToneCheck(only: ToSay(names[pick].zh, names[pick].py, names[pick].t))))),
            ]),
            const SizedBox(height: 12),
            BigButton(app.t('name_share'),
                key: shareButton, icon: Icons.ios_share_rounded, onPressed: busy ? null : _share),
            const SizedBox(height: 12),
            Text(app.t('name_note'), style: soft, textAlign: TextAlign.center),
          ],
        ]),
      );

  Widget _choice(String key, bool value) => Pill(app.t(key), on: woman == value, onTap: () {
        setState(() => woman = value);
        if (names.isNotEmpty) _make();
      });
}

/// The picture people share. Its colours do not depend on dark mode.
class NameCard extends StatelessWidget {
  const NameCard(this.name, {super.key, required this.own});
  final ChineseName name;
  final String own;

  static const _pictures = ['guilin', 'kongzhonglouge', 'yimingjingren', 'zhongqiu', 'xian'];

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 4 / 5,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(fit: StackFit.expand, children: [
            Image.asset('assets/photos/${_pictures[name.given.codeUnitAt(0) % _pictures.length]}.webp',
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => Image.asset('assets/art/land_dark.png', fit: BoxFit.cover)),
            const DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, .4, 1],
                        colors: [Color(0x8C0B1130), Color(0x730B1130), Color(0xE60B1130)]))),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(children: [
                Text(own,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: Colors.white)),
                Expanded(
                    child: FittedBox(
                        fit: BoxFit.scaleDown, child: Text(name.zh, style: brush(118, color: Colors.white)))),
                Wrap(spacing: 14, children: [
                  for (final p in name.py)
                    Text(p,
                        style: TextStyle(
                            fontSize: 25, fontWeight: FontWeight.w900, color: darkTones[toneOf(p.toLowerCase())])),
                ]),
                const SizedBox(height: 10),
                Text(app.tr(name.t),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 17, height: 1.35, fontWeight: FontWeight.w500, color: Colors.white)),
                const SizedBox(height: 18),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: Image.asset('assets/art/icon.png', width: 28, height: 28)),
                  const SizedBox(width: 9),
                  const Text('Hanora',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
                ]),
              ]),
            ),
          ]),
        ),
      );
}
