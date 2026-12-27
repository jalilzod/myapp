import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../content.dart';
import '../state.dart';
import '../theme.dart';
import 'china.dart';

const _mail = 'mingyuan.cs98@gmail.com';

/// Who made Hanora, and why. Me > Settings > About the author.
class AuthorScreen extends StatelessWidget {
  const AuthorScreen({super.key});

  /// Opens the mail app. Without one, the address is copied.
  Future<void> _write(BuildContext context) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse('mailto:$_mail?subject=Hanora'), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && context.mounted) await _copy(context);
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: _mail));
    if (context.mounted) toast(context, app.t('author_copied'));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0),
        body: ListView(padding: EdgeInsets.zero, children: [
          _top(context),
          Padding(
            padding: EdgeInsets.fromLTRB(18, 22, 18, 30 + MediaQuery.paddingOf(context).bottom),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _step('2017', Icons.menu_book_rounded, const Color(0xFF12805C), app.t('author_2017')),
              _step('2022', Icons.school_rounded, const Color(0xFF1F63C8), app.t('author_2022')),
              _step('2026', Icons.rocket_launch_rounded, const Color(0xFFC2261A), app.t('author_2026'), last: true),
              const SizedBox(height: 14),
              Panel(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(app.t('author_letter'), style: h2),
                  for (final p in ['author_p1', 'author_p2', 'author_p3', 'author_p4']) ...[
                    const SizedBox(height: 12),
                    Text(app.t(p), style: body.copyWith(height: 1.55)),
                  ],
                  const SizedBox(height: 16),
                  Text('Qiyomiddin Jalilov', style: body.copyWith(fontWeight: FontWeight.w900, color: brand)),
                ]),
              ),
              const SizedBox(height: 16),
              _thanks(context),
              const SizedBox(height: 26),
              Text(app.t('author_write'), style: h2, textAlign: TextAlign.center),
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: () => _copy(context),
                icon: Icon(Icons.copy_rounded, size: 18, color: brand),
                label: Text(_mail, style: body.copyWith(color: brand)),
              ),
              const SizedBox(height: 8),
              BigButton(app.t('author_send'), icon: Icons.mail_rounded, onPressed: () => _write(context)),
            ]),
          ),
        ]),
      );

  Widget _top(BuildContext context) => SizedBox(
        height: MediaQuery.paddingOf(context).top + 330,
        child: Stack(children: [
          Positioned.fill(
            child: Image.asset('assets/photos/shanghai.webp',
                fit: BoxFit.cover,
                cacheWidth: 720,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => ColoredBox(color: brand)),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, .35, .8, 1],
                    colors: [const Color(0x990B1130), const Color(0x330B1130), const Color(0xD90B1130), ground]),
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 26,
            child: Column(children: [
              Container(
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                    color: const Color(0xFFC2261A),
                    shape: BoxShape.circle,
                    border: Border.all(color: gold, width: 4)),
                clipBehavior: Clip.antiAlias,
                // Put your own square photo here: app/assets/photos/author.jpg
                child: Image.asset('assets/photos/author.jpg',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) => Center(child: Text('学', style: brush(64, color: Colors.white)))),
              ),
              const SizedBox(height: 10),
              FittedBox(
                child: Text('Qiyomiddin Jalilov', style: h1.copyWith(color: Colors.white)),
              ),
              const SizedBox(height: 4),
              Text(app.t('author_hello'),
                  textAlign: TextAlign.center,
                  style: body.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
              Text('🇹🇯 🇨🇳  ${app.t('author_from')}',
                  textAlign: TextAlign.center, style: soft.copyWith(color: const Color(0xE6FFFFFF))),
            ]),
          ),
        ]),
      );

  /// One year of the way, joined to the next by a line.
  Widget _step(String year, IconData icon, Color color, String text, {bool last = false}) => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 52,
            child: Column(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              if (!last)
                Expanded(
                    child: Container(
                        width: 4, decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(2)))),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 6 : 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(year, style: h1.copyWith(fontSize: 24)),
                const SizedBox(height: 2),
                Text(text, style: body),
              ]),
            ),
          ),
        ]),
      );

  /// A thank-you in Chinese. Tap to read the story of the saying.
  Widget _thanks(BuildContext context) {
    Article? story;
    for (final a in app.content.articles) {
      if (a.id == 'yinshuisiyuan') story = a;
    }
    final s = story;
    return Press(
      face: const Color(0xFFC2261A),
      edge: const Color(0xFF7E1610),
      depth: 6,
      radius: 26,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      onTap: s == null ? null : () => push(context, ArticlePage(s)),
      child: Column(children: [
        FittedBox(child: Text('饮水思源', style: brush(54, color: Colors.white))),
        const SizedBox(height: 4),
        Text(app.t('author_thanks'),
            textAlign: TextAlign.center,
            style: body.copyWith(color: const Color(0xFFFFE3B0), fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Text('感谢中国，给了我学习和成长的机会。', textAlign: TextAlign.center, style: hanzi(19, color: Colors.white)),
      ]),
    );
  }
}
