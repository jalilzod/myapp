import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../content.dart';
import '../countries.dart';
import '../exercises.dart';
import '../fun.dart';
import '../state.dart';
import '../theme.dart';
import 'account.dart';
import 'me.dart';
import 'runner.dart';

const _games = {'meaning': '意', 'listen': '听', 'tone': '声', 'character': '字'};

/// Friends, people to find, and challenges. There is no chat on purpose.
class PartnersScreen extends StatefulWidget {
  const PartnersScreen({super.key});
  @override
  State<PartnersScreen> createState() => _PartnersScreenState();
}

class _PartnersScreenState extends State<PartnersScreen> {
  String tab = 'friends';
  late int level = app.level;
  bool local = false, busy = false;
  final name = TextEditingController();
  Future<(List<Partner>, List<Challenge>, List<Partner>)>? data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void _load() {
    if (!app.canPartner) return;
    data = () async {
      final friends = await app.partners();
      final duels = await app.challenges();
      final found = app.discoverable ? await app.findPartners(level, local) : <Partner>[];
      return (friends, duels, found);
    }();
    app.checkNews();
  }

  /// Runs one action, explains a problem in plain words, then reloads.
  Future<void> _do(Future<Object?> Function() action, [String? done]) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
      if (mounted && done != null) toast(context, app.t(done));
    } on PostgrestException catch (e) {
      final key = e.message.contains('too many')
          ? 'too_many'
          : e.message.contains('not found')
              ? 'person_not_found'
              : 'something_wrong';
      if (mounted) toast(context, app.t(key));
    } catch (_) {
      if (mounted) toast(context, app.t('no_internet'));
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      _load();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(app.t('partners'), style: h2), actions: [
          if (app.canPartner)
            IconButton(
                tooltip: app.t('blocked_people'),
                onPressed: () => push(context, const BlockedScreen()),
                icon: Icon(Icons.shield_outlined, color: brand)),
          const SizedBox(width: 6),
        ]),
        body: !app.canPartner
            ? _needAccount()
            : FutureBuilder(
                future: data,
                builder: (context, snap) => Column(children: [
                  _tabs(snap.data?.$1 ?? [], snap.data?.$2 ?? []),
                  Expanded(
                    child: snap.hasData
                        ? RefreshIndicator(
                            onRefresh: () async {
                              setState(_load);
                              try {
                                await data;
                              } catch (_) {}
                            },
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: switch (tab) {
                                'friends' => _friends(snap.data!.$1),
                                'find' => _find(snap.data!.$3),
                                _ => _duels(snap.data!.$2),
                              },
                            ),
                          )
                        : snap.hasError
                            ? _empty('oops', app.t('no_internet'),
                                button: QuietButton(app.t('again'), onPressed: () => setState(_load)))
                            : const Center(child: CircularProgressIndicator()),
                  ),
                ]),
              ),
      );

  Widget _tabs(List<Partner> friends, List<Challenge> duels) {
    final asks = friends.where((f) => f.state == 'incoming').length;
    final waiting = duels.where((d) => d.waitsForMe).length;
    String label(String key, int n) => n == 0 ? app.t(key) : '${app.t(key)} ($n)';
    return PillBar(children: [
      Pill(label('friends', asks), on: tab == 'friends', onTap: () => setState(() => tab = 'friends')),
      Pill(label('challenges', waiting), on: tab == 'duels', onTap: () => setState(() => tab = 'duels')),
      Pill(app.t('find_people'), on: tab == 'find', onTap: () => setState(() => tab = 'find')),
    ]);
  }

  Widget _empty(String mood, String text, {Widget? button}) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(26),
          child: Column(children: [
            Cub(mood, size: 170),
            const SizedBox(height: 12),
            Text(text, style: body, textAlign: TextAlign.center),
            if (button != null) ...[const SizedBox(height: 18), button],
          ]),
        ),
      );

  Widget _needAccount() => _empty(
        'hi',
        app.t('partners_account'),
        button: !app.online
            ? null
            : BigButton(app.t('create_or_sign_in'), onPressed: () async {
                await push<bool>(context, const AccountScreen());
                if (mounted) setState(_load);
              }),
      );

  // ---------- friends ----------
  List<Widget> _friends(List<Partner> all) {
    List<Partner> by(String s) => all.where((p) => p.state == s).toList();
    return [
      if (app.username.startsWith('learner_')) ...[
        Panel(
          color: noticePale,
          onTap: () async {
            await editUsername(context);
            if (mounted) setState(() {});
          },
          child: Row(children: [
            Icon(Icons.badge_outlined, color: brand),
            const SizedBox(width: 12),
            Expanded(child: Text(app.t('choose_name'), style: body)),
          ]),
        ),
        const SizedBox(height: 12),
      ],
      Row(children: [
        Expanded(
          child: TextField(
            controller: name,
            autocorrect: false,
            style: body,
            decoration: InputDecoration(hintText: app.t('friend_name')),
            onSubmitted: (_) => _addByName(),
          ),
        ),
        const SizedBox(width: 10),
        Press(
          onTap: busy ? null : _addByName,
          face: accent,
          edge: Color.lerp(accent, Colors.black, .28)!,
          radius: 16,
          padding: const EdgeInsets.all(14),
          child: Semantics(label: app.t('add_friend'), child: Icon(Icons.person_add_alt_1_rounded, color: onAccent)),
        ),
      ]),
      const SizedBox(height: 18),
      for (final p in by('incoming'))
        _person(p, note: app.t('wants_friend'), below: Row(children: [
          Expanded(child: BigButton(app.t('accept'), onPressed: () => _do(() => app.answerPartner(p.id, true)))),
          const SizedBox(width: 10),
          Expanded(child: QuietButton(app.t('decline'), onPressed: () => _do(() => app.answerPartner(p.id, false)))),
        ])),
      for (final p in by('friends'))
        _person(p,
            note: '${app.t('this_week')}: ${p.weekMinutes} ${app.t('min')}',
            below: SizedBox(
                width: double.infinity,
                child: BigButton(app.t('challenge'), icon: Icons.bolt_rounded, onPressed: () => _pickGame(p)))),
      for (final p in by('sent')) _person(p, note: app.t('request_sent')),
      if (all.isEmpty) _empty('sleep', app.t('no_friends')),
    ];
  }

  void _addByName() {
    final n = name.text.trim();
    if (n.isEmpty) return;
    FocusScope.of(context).unfocus();
    _do(() async {
      await app.askByName(n);
      name.clear();
    }, 'request_sent');
  }

  Widget _person(Partner p, {required String note, Widget? below}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Panel(
          padding: const EdgeInsets.fromLTRB(16, 10, 6, 14),
          child: Column(children: [
            Row(children: [
              Text(flag(p.country), style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.username, style: h2, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('${hskName(p.level)}  ·  $note', style: soft),
              ])),
              PopupMenuButton<String>(
                tooltip: app.t('more'),
                icon: Icon(Icons.more_vert_rounded, color: inkSoft),
                color: surface,
                onSelected: (v) => _menu(p, v),
                itemBuilder: (_) => [
                  if (p.state == 'friends' || p.state == 'sent')
                    PopupMenuItem(value: 'remove', child: Text(app.t('remove'), style: body)),
                  PopupMenuItem(value: 'block', child: Text(app.t('block'), style: body)),
                  PopupMenuItem(value: 'report', child: Text(app.t('report'), style: body)),
                ],
              ),
            ]),
            if (below != null) Padding(padding: const EdgeInsets.fromLTRB(0, 10, 10, 0), child: below),
          ]),
        ),
      );

  Future<void> _menu(Partner p, String what) async {
    if (what == 'remove') return _do(() => app.answerPartner(p.id, false));
    if (what == 'block') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${app.t('block')}: ${p.username}'),
          content: Text(app.t('block_about')),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(app.t('cancel'))),
            TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(app.t('block'))),
          ],
        ),
      );
      if (yes == true) await _do(() => app.blockUser(p.id));
      return;
    }
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${app.t('report')}: ${p.username}'),
        children: [
          for (final r in ['name', 'cheating', 'annoying', 'other'])
            SimpleDialogOption(
                onPressed: () => Navigator.of(context).pop(r),
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8), child: Text(app.t('report_$r'), style: body))),
        ],
      ),
    );
    if (reason != null) await _do(() => app.reportUser(p.id, reason), 'report_done');
  }

  // ---------- find ----------
  List<Widget> _find(List<Partner> found) {
    if (!app.discoverable) {
      return [
        _empty('hi', app.t('find_about'),
            button: BigButton(app.t('find_turn_on'),
                onPressed: () => _do(() async {
                      await app.setLevel(level);
                      await app.setDiscoverable(true);
                    }))),
      ];
    }
    return [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final l in app.content.levels)
          Pill(hskName(l), on: l == level, onTap: () => setState(() {
                level = l;
                _load();
              })),
        if (app.country != 'XX')
          Pill('${flag(app.country)} ${countryName(app.country)}', on: local, onTap: () => setState(() {
                local = !local;
                _load();
              })),
      ]),
      const SizedBox(height: 16),
      for (final p in found)
        _person(p,
            note: '${app.t('this_week')}: ${p.weekMinutes} ${app.t('min')}',
            below: SizedBox(
                width: double.infinity,
                child: QuietButton(app.t('add_friend'),
                    icon: Icons.person_add_alt_1_rounded,
                    onPressed: () => _do(() => app.askPartner(p.id), 'request_sent')))),
      if (found.isEmpty) _empty('sleep', app.t('nobody_found')),
      const SizedBox(height: 10),
      TextButton(
          onPressed: () => _do(() => app.setDiscoverable(false)),
          child: Text(app.t('find_turn_off'), style: soft, textAlign: TextAlign.center)),
    ];
  }

  // ---------- challenges ----------
  Ex _question(ExMaker mk, String game, Word w) => switch (game) {
        'listen' => mk.hear(w),
        'tone' => mk.tone(w),
        'character' => mk.character(w),
        _ => mk.meaning(w),
      };

  Future<void> _pickGame(Partner p) async {
    final game = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: surface,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${app.t('challenge')}: ${p.username}', style: h1.copyWith(fontSize: 24)),
            const SizedBox(height: 6),
            Text(app.t('challenge_about'), style: soft),
            const SizedBox(height: 14),
            for (final g in _games.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  onTap: () => Navigator.of(context).pop(g.key),
                  child: Row(children: [
                    Text(g.value, style: brush(34, color: brand)),
                    const SizedBox(width: 16),
                    Expanded(child: Text(app.t('duel_${g.key}'), style: h2)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
    if (game == null || !mounted) return;
    // Words both of you know: the lower of the two levels.
    final lv = p.level < app.level ? p.level : app.level;
    final mk = ExMaker(lv);
    final words = (app.content.wordsUpTo(lv).where((w) => game != 'tone' || mk.canTone(w)).toList()..shuffle())
        .take(10)
        .toList();
    await push(
        context,
        Runner(
          title: p.username,
          kind: 'game',
          ref: 'duel',
          make: () => [for (final w in words) _question(mk, game, w)],
          onDuel: (correct, ms) async {
            await app.sendChallenge(p.id, game, [for (final w in words) w.id], correct, ms);
            return app.t('duel_sent');
          },
        ));
    if (mounted) {
      setState(() {
        tab = 'duels';
        _load();
      });
    }
  }

  Future<void> _play(Challenge c) async {
    final words = [for (final id in c.words) app.content.words[id]].whereType<Word>().toList();
    if (words.length != c.words.length) {
      toast(context, app.t('update_app'));
      return;
    }
    final mk = ExMaker(words.map((w) => w.level).reduce((a, b) => a > b ? a : b));
    await push(
        context,
        Runner(
          title: c.username,
          kind: 'game',
          ref: 'duel',
          make: () => [for (final w in words) _question(mk, c.game, w)],
          onDuel: (correct, ms) async {
            final (theirs, theirMs) = await app.playChallenge(c.id, correct, ms);
            final key = const {1: 'duel_won', 0: 'duel_draw', -1: 'duel_lost'}[duel(correct, ms, theirs, theirMs)]!;
            return '${app.t(key)}\n$correct : $theirs';
          },
        ));
    if (mounted) setState(_load);
  }

  String _time(int? ms) => ms == null ? '' : '${(ms / 1000).toStringAsFixed(1)} ${app.t('sec')}';

  List<Widget> _duels(List<Challenge> all) {
    if (all.isEmpty) return [_empty('read', app.t('no_challenges'))];
    final sorted = [...all.where((c) => c.waitsForMe), ...all.where((c) => !c.waitsForMe)];
    return [
      for (final c in sorted)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Panel(
            color: c.waitsForMe ? noticePale : null,
            child: Column(children: [
              Row(children: [
                Text(_games[c.game] ?? '？', style: brush(38, color: brand)),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${flag(c.country)} ${c.username}', style: h2, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(app.t('duel_${c.game}'), style: soft),
                ])),
                if (c.played)
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${c.myCorrect} : ${c.theirCorrect}',
                        style: h1.copyWith(
                            fontSize: 24, color: c.outcome > 0 ? right : c.outcome < 0 ? wrong : ink)),
                    Text(app.t(c.outcome > 0 ? 'duel_won' : c.outcome < 0 ? 'duel_lost' : 'duel_draw'),
                        style: soft.copyWith(fontWeight: FontWeight.w700)),
                  ])
                else if (c.mine)
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${c.myCorrect}/10', style: h2),
                    Text(_time(c.myMs), style: soft),
                  ]),
              ]),
              if (c.waitsForMe) ...[
                const SizedBox(height: 12),
                SizedBox(
                    width: double.infinity,
                    child: BigButton(app.t('play'), icon: Icons.play_arrow_rounded, onPressed: () => _play(c))),
              ] else if (!c.played)
                Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(app.t('duel_waiting'), style: soft))),
            ]),
          ),
        ),
    ];
  }
}

class BlockedScreen extends StatefulWidget {
  const BlockedScreen({super.key});
  @override
  State<BlockedScreen> createState() => _BlockedScreenState();
}

class _BlockedScreenState extends State<BlockedScreen> {
  late Future<Map<String, String>> data = app.blocked();

  Future<void> _unblock(String id) async {
    try {
      await app.unblockUser(id);
    } catch (_) {
      if (mounted) toast(context, app.t('no_internet'));
    }
    if (mounted) setState(() {
        data = app.blocked();
      });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(app.t('blocked_people'), style: h2)),
        body: FutureBuilder(
          future: data,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = snap.data ?? {};
            if (list.isEmpty) {
              return Center(
                  child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(app.t(snap.hasError ? 'no_internet' : 'nobody_blocked'),
                          style: body, textAlign: TextAlign.center)));
            }
            return ListView(padding: const EdgeInsets.all(18), children: [
              for (final e in list.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(e.value, style: body),
                  trailing: TextButton(onPressed: () => _unblock(e.key), child: Text(app.t('unblock'))),
                ),
            ]);
          },
        ),
      );
}
