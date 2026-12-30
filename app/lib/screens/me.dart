import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:url_launcher/url_launcher.dart';

import '../content.dart';
import '../countries.dart';
import '../fun.dart';
import '../state.dart';
import '../theme.dart';
import 'account.dart';
import 'author.dart';
import 'onboarding.dart';

/// Asks for a username. Also used before looking for partners.
Future<void> editUsername(BuildContext context) async {
  final c = TextEditingController(text: app.username);
  final name = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(app.t('username')),
      content: TextField(
          controller: c, autofocus: true, maxLength: 20, decoration: InputDecoration(helperText: app.t('username_rule'))),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(app.t('cancel'))),
        FilledButton(onPressed: () => Navigator.of(context).pop(c.text.trim()), child: Text(app.t('save'))),
      ],
    ),
  );
  if (name == null || name == app.username) return;
  if (!RegExp(r'^[A-Za-z0-9_]{3,20}$').hasMatch(name)) {
    if (context.mounted) toast(context, app.t('username_rule'));
    return;
  }
  try {
    await app.setUsername(name);
  } on PostgrestException {
    if (context.mounted) toast(context, app.t('username_taken'));
  } catch (_) {
    if (context.mounted) toast(context, app.t('no_internet'));
  }
}

/// Choose the time of the daily reminder.
Future<void> pickReminder(BuildContext context) async {
  final at = app.reminderAt;
  final start = at == null || at < 0 ? 19 * 60 : at;
  final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60),
      helpText: app.t('reminder_when'),
      cancelText: app.t('cancel'),
      confirmText: app.t('save'));
  if (time == null) return;
  final ok = await app.setReminder(time.hour * 60 + time.minute);
  if (!ok && context.mounted) toast(context, app.t('reminder_blocked'));
}

String reminderText() {
  final at = app.reminderAt ?? -1;
  return at < 0
      ? app.t('off')
      : '${(at ~/ 60).toString().padLeft(2, '0')}:${(at % 60).toString().padLeft(2, '0')}';
}

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  Future<void> _open(String page) async {
    await launchUrl(Uri.parse('$siteUrl$page?lang=${app.lang}'), mode: LaunchMode.externalApplication);
  }

  void _pickLanguage(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final l in app.content.languages.entries)
              ListTile(
                title: Text(l.value, style: body),
                trailing: l.key == app.lang ? Icon(Icons.check, color: brand) : null,
                onTap: () {
                  Navigator.of(context).pop();
                  app.setLang(l.key);
                },
              ),
          ]),
        ),
      );

  static const _looks = {
    'system': Icons.brightness_auto_outlined,
    'light': Icons.light_mode_outlined,
    'dark': Icons.dark_mode_outlined,
  };

  void _pickLook(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final l in _looks.entries)
              ListTile(
                leading: Icon(l.value, color: brand),
                title: Text(app.t('look_${l.key}'), style: body),
                trailing: l.key == app.look ? Icon(Icons.check, color: brand) : null,
                onTap: () {
                  Navigator.of(context).pop();
                  app.setLook(l.key);
                },
              ),
          ]),
        ),
      );

  void _pickLevel(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final l in app.content.levels)
              ListTile(
                title: Text(hskName(l), style: body),
                trailing: l == app.level ? Icon(Icons.check, color: brand) : null,
                onTap: () {
                  Navigator.of(context).pop();
                  app.setLevel(l);
                },
              ),
          ]),
        ),
      );

  void _pickCountry(BuildContext context) => push(
      context,
      Builder(
          builder: (context) => Scaffold(
                appBar: AppBar(title: Text(app.t('your_country'))),
                body: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: CountryList(onPick: (code) {
                    app.setCountry(code);
                    Navigator.of(context).pop();
                  }),
                ),
              )));

  Future<void> _confirm(BuildContext context, String title, String text, Future<void> Function() action) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(app.t('cancel'))),
          TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(title, style: TextStyle(color: wrong))),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await action();
    } catch (_) {
      if (context.mounted) toast(context, app.t('no_internet'));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final badges = app.badges;
          return ListView(
              padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 18, 18, 28),
              children: [
                _card(),
                const SizedBox(height: 14),
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(child: _stat('${app.learnedWords}', app.t('words_learned'))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _stat(
                            '${app.totalMinutes ~/ 60}:${(app.totalMinutes % 60).toString().padLeft(2, '0')}',
                            app.t('study_time'))),
                    const SizedBox(width: 10),
                    Expanded(child: _stat('${app.streak}', app.t('days_in_row'))),
                  ]),
                ),
                if (app.online && (!app.signedIn || app.isGuest)) ...[
                  const SizedBox(height: 14),
                  Panel(
                    color: noticePale,
                    onTap: () => push(context, const AccountScreen()),
                    child: Row(children: [
                      Icon(Icons.cloud_upload_outlined, color: brand),
                      const SizedBox(width: 12),
                      Expanded(child: Text(app.t('save_progress'), style: body)),
                      Icon(Icons.chevron_right_rounded, color: brand),
                    ]),
                  ),
                ],
                const SizedBox(height: 26),
                Text(app.t('calendar'), style: h2),
                const SizedBox(height: 10),
                Panel(child: _calendar()),
                const SizedBox(height: 26),
                Text('${app.t('badges')}  ${badges.where((b) => b.done).length}/${badges.length}', style: h2),
                const SizedBox(height: 12),
                for (var i = 0; i < badges.length; i += 3)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (final b in badges.skip(i).take(3)) Expanded(child: _badge(b)),
                    ]),
                  ),
                const SizedBox(height: 12),
                Text(app.t('settings'), style: h2),
                const SizedBox(height: 4),
                if (app.signedIn) _row(Icons.badge_outlined, app.t('username'), app.username, () => editUsername(context)),
                _row(Icons.translate, app.t('language'), app.content.languages[app.lang] ?? '', () => _pickLanguage(context)),
                _row(Icons.school_outlined, app.t('my_level'), hskName(app.level), () => _pickLevel(context)),
                _row(Icons.notifications_outlined, app.t('reminder'), reminderText(), () => pickReminder(context)),
                if ((app.reminderAt ?? -1) >= 0)
                  _row(Icons.notifications_off_outlined, app.t('reminder_off'), '', () => app.setReminder(-1)),
                _row(_looks[app.look] ?? Icons.brightness_auto_outlined, app.t('look'), app.t('look_${app.look}'), () => _pickLook(context)),
                _row(Icons.flag_outlined, app.t('your_country'), countryName(app.country), () => _pickCountry(context)),
                _row(Icons.auto_awesome_rounded, app.t('author'), 'Qiyomiddin Jalilov', () => push(context, const AuthorScreen())),
                if (siteUrl.startsWith('https://')) ...[
                  _row(Icons.privacy_tip_outlined, app.t('privacy'), '', () => _open('/privacy.html')),
                  _row(Icons.help_outline_rounded, app.t('support'), '', () => _open('/support.html')),
                ],
                _row(Icons.description_outlined, app.t('licenses'), '',
                    () => showLicensePage(context: context, applicationName: 'Hanora', applicationLegalese: app.t('credits'))),
                if (app.signedIn && !app.isGuest)
                  _row(Icons.logout, app.t('sign_out'), app.email,
                      () => _confirm(context, app.t('sign_out'), app.t('sign_out_about'), app.signOut)),
                _row(Icons.delete_outline, app.t('delete_account'), '',
                    () => _confirm(context, app.t('delete_account'), app.t('delete_about'), app.deleteAccount)),
              ]);
        },
      );

  Widget _card() => Press(
        face: brand,
        edge: brandDeep,
        depth: 6,
        radius: 28,
        child: SizedBox(
          height: 136,
          child: Stack(children: [
            Positioned(right: -8, top: -22, child: Text('学', style: brush(150, color: onBrand.withAlpha(40)))),
            const Positioned(left: 8, bottom: -14, child: Cub('read', size: 142)),
            Positioned(
              left: 156,
              right: 16,
              top: 0,
              bottom: 0,
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.username.isEmpty ? 'Hanora' : app.username,
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: h2.copyWith(fontSize: 21, color: onBrand)),
                    const SizedBox(height: 4),
                    Text(flag(app.country), style: const TextStyle(fontSize: 26)),
                  ]),
            ),
          ]),
        ),
      );

  /// The last five weeks. The more you studied, the stronger the blue.
  Widget _calendar() {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day - (now.weekday - 1) - 28);
    return Column(children: [
      for (var week = 0; week < 5; week++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            for (var d = 0; d < 7; d++)
              Expanded(child: () {
                final date = DateTime(first.year, first.month, first.day + week * 7 + d);
                final minutes = (app.seconds[AppState.day(date)] ?? 0) / 60;
                final future = date.isAfter(now);
                final share = minutes <= 0 ? 0.0 : (.3 + minutes / 20 * .7).clamp(0.0, 1.0);
                final strong = share > .6;
                return Center(
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: future ? null : Color.lerp(ghost, brand, share),
                        borderRadius: BorderRadius.circular(11),
                        border: AppState.day(date) == AppState.day(now) ? Border.all(color: gold, width: 3) : null),
                    child: Text('${date.day}',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: strong ? onBrand : future ? line : inkSoft)),
                  ),
                );
              }()),
          ]),
        ),
    ]);
  }

  Widget _badge(Goal b) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(children: [
          Seal(b, size: 66),
          const SizedBox(height: 6),
          Text(app.t('badge_${b.id}'),
              textAlign: TextAlign.center,
              style: soft.copyWith(fontSize: 13, height: 1.2, color: ink, fontWeight: FontWeight.w700)),
          if (!b.done) Text('${b.have}/${b.need}', style: soft.copyWith(fontSize: 12)),
        ]),
      );

  Widget _stat(String value, String label) => Panel(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(children: [
          FittedBox(child: Text(value, style: h1)),
          Text(label, style: soft.copyWith(fontSize: 12.5), textAlign: TextAlign.center),
        ]),
      );

  Widget _row(IconData icon, String label, String value, VoidCallback onTap) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: Icon(icon, color: brand),
        title: Text(label, style: body),
        subtitle: value.isEmpty ? null : Text(value, style: soft),
        trailing: Icon(Icons.chevron_right, color: inkSoft),
        onTap: onTap,
      );
}
