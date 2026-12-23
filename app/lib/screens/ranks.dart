import 'package:flutter/material.dart';

import '../countries.dart';
import '../fun.dart';
import '../state.dart';
import '../theme.dart';

const _cats = ['vocabulary', 'grammar', 'games', 'tests', 'hours'];

class RanksScreen extends StatefulWidget {
  const RanksScreen({super.key});
  @override
  State<RanksScreen> createState() => _RanksScreenState();
}

class _RanksScreenState extends State<RanksScreen> {
  String cat = _cats.first;
  bool local = false;
  Future<(List<RankRow>, Map<String, MyRank>)>? data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    if (!app.signedIn) return;
    data = () async {
      final mine = await app.myRanks();
      final top = await app.leaderboard(cat, local);
      return (top, mine);
    }();
  }

  String _points(int p) => cat == 'hours'
      ? '${p ~/ 3600} ${app.t('h')} ${p % 3600 ~/ 60} ${app.t('min')}'
      : '$p';

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: data,
        builder: (context, snap) {
          final waiting = data != null && snap.connectionState != ConnectionState.done;
          final ready = !waiting && snap.hasData;
          final top = ready ? snap.data!.$1 : <RankRow>[];
          final mine = ready ? snap.data!.$2[cat] : null;
          final failed = data != null && !waiting && !ready;
          return Column(children: [
            Expanded(
              child: ListView(padding: EdgeInsets.zero, children: [
                _sky(context, top, waiting),
                if (data == null) _message(app.t('ranks_offline')),
                if (failed) ...[
                  _message(app.t('no_internet')),
                  Center(child: QuietButton(app.t('again'), onPressed: () => setState(_load))),
                ],
                for (final r in top.skip(3)) _row(r),
                const SizedBox(height: 16),
              ]),
            ),
            if (mine != null) _place(mine),
          ]);
        },
      );

  /// Night sky with the three best on their steps.
  Widget _sky(BuildContext context, List<RankRow> top, bool waiting) {
    final pad = MediaQuery.paddingOf(context).top;
    return Container(
      height: pad + 440,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(
          color: Color(0xFF101A4C),
          image: DecorationImage(
              image: AssetImage('assets/art/land_dark.png'), fit: BoxFit.cover, alignment: Alignment.topRight)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(height: pad + 18),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(app.t('ranks'), style: h1.copyWith(color: Colors.white))),
        const SizedBox(height: 12),
        PillBar(children: [
          for (final c in _cats)
            Pill(app.t('rank_$c'), on: c == cat, onDark: true, onTap: () => setState(() {
                  cat = c;
                  _load();
                })),
        ]),
        const SizedBox(height: 8),
        PillBar(children: [
          Pill(app.t('world'), on: !local, onDark: true, onTap: () => setState(() {
                local = false;
                _load();
              })),
          Pill('${flag(app.country)} ${app.country == 'XX' ? app.t('other_country') : countryName(app.country)}',
              on: local, onDark: true, onTap: () => setState(() {
                    local = true;
                    _load();
                  })),
        ]),
        Expanded(
          child: waiting
              ? const Center(child: CircularProgressIndicator(color: gold))
              : top.isEmpty
                  ? const Center(child: Cub('sleep', size: 170))
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Expanded(child: top.length > 1 ? _step(top[1], 1, 84, const Color(0xFFC9D3EE)) : const SizedBox()),
                        Expanded(child: _step(top[0], 0, 124, gold)),
                        Expanded(child: top.length > 2 ? _step(top[2], 2, 58, const Color(0xFFF0A27A)) : const SizedBox()),
                      ]),
                    ),
        ),
      ]),
    );
  }

  Widget _step(RankRow r, int i, double height, Color color) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(flag(r.country), style: const TextStyle(fontSize: 30)),
        Text(r.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w900, color: r.isMe ? gold : Colors.white)),
        Text(_points(r.points),
            maxLines: 1,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFFD5DEF4))),
        const SizedBox(height: 5),
        TweenAnimationBuilder<double>(
          key: ValueKey('$cat$local$i'),
          tween: Tween(begin: 0, end: height),
          duration: Duration(milliseconds: 500 + 180 * (2 - i)),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Container(
            height: v < 0 ? 0 : v,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
            child: child,
          ),
          child: OverflowBox(
            minHeight: 0,
            maxHeight: 90,
            alignment: Alignment.topCenter,
            child: Text(const ['一', '二', '三'][i], style: brush(50, color: night)),
          ),
        ),
      ]);

  Widget _row(RankRow r) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
            color: r.isMe ? brandPale : null, border: Border(bottom: BorderSide(color: line))),
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
        child: Row(children: [
          SizedBox(width: 48, child: Text('${r.rank}', style: body.copyWith(fontWeight: FontWeight.w900, color: inkSoft))),
          Text(flag(r.country), style: const TextStyle(fontSize: 21)),
          const SizedBox(width: 10),
          Expanded(
              child: Text(r.username,
                  style: body.copyWith(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
          Text(_points(r.points), style: body.copyWith(fontWeight: FontWeight.w900)),
        ]),
      );

  /// Always in view: where I am, even at place 9999.
  Widget _place(MyRank m) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: Press(
          face: brand,
          edge: brandDeep,
          depth: 5,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(children: [
            Text('#${local ? m.countryRank : m.globalRank}', style: h1.copyWith(color: onBrand)),
            const SizedBox(width: 14),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.t('your_place'), style: body.copyWith(color: onBrand, fontWeight: FontWeight.w700)),
              Text('${app.t('out_of')} ${local ? m.countryTotal : m.globalTotal}', style: soft.copyWith(color: onBrand)),
            ])),
            Text(_points(m.points), style: h2.copyWith(color: onBrand)),
          ]),
        ),
      );

  Widget _message(String text) =>
      Padding(padding: const EdgeInsets.all(28), child: Text(text, style: body, textAlign: TextAlign.center));
}
