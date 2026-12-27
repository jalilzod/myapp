import 'package:flutter/material.dart';

import '../countries.dart';
import '../state.dart';
import '../theme.dart';
import 'account.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int step = 0;
  bool busy = false;

  Future<void> _guest() async {
    setState(() => busy = true);
    await app.startAsGuest();
    await app.finishOnboarding();
  }

  Future<void> _account() async {
    final ok = await push<bool>(context, const AccountScreen());
    if (ok == true) await app.finishOnboarding();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          Positioned.fill(
              child: Image.asset('assets/photos/${const ['kongzhonglouge', 'yimingjingren', 'guilin'][step]}.webp',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, __, ___) => Image.asset('assets/art/land_dark.png', fit: BoxFit.cover))),
          const Positioned.fill(child: ColoredBox(color: Color(0x400B1130))),
          SafeArea(child: switch (step) { 0 => _language(), 1 => _country(), _ => _start() }),
        ]),
      );

  /// White sheet at the bottom, over the picture.
  Widget _sheet({required Widget above, required List<Widget> children}) => LayoutBuilder(
        builder: (_, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Padding(padding: const EdgeInsets.fromLTRB(24, 24, 24, 0), child: above),
              const SizedBox(height: 26),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                  decoration: BoxDecoration(color: ground, borderRadius: BorderRadius.circular(30)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                ),
              ),
            ]),
          ),
        ),
      );

  Widget _language() => _sheet(
        above: Column(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Image.asset('assets/art/icon.png', width: 108, height: 108, excludeFromSemantics: true)),
          const SizedBox(height: 14),
          Text('你好', style: brush(66, color: Colors.white)),
          Text('Hanora', style: h1.copyWith(fontSize: 42, color: Colors.white)),
        ]),
        children: [
          for (final l in app.content.languages.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                onTap: () async {
                  await app.setLang(l.key);
                  if (mounted) setState(() => step = 1);
                },
                child: Row(children: [
                  Expanded(child: Text(l.value, style: h2)),
                  Icon(Icons.chevron_right_rounded, color: brand),
                ]),
              ),
            ),
        ],
      );

  Widget _country() => Container(
        margin: const EdgeInsets.fromLTRB(14, 24, 14, 14),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
        decoration: BoxDecoration(color: ground, borderRadius: BorderRadius.circular(30)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(app.t('your_country'), style: h1),
          const SizedBox(height: 6),
          Text(app.t('country_why'), style: soft),
          const SizedBox(height: 10),
          Expanded(
            child: Material(
              color: ground,
              child: CountryList(onPick: (code) async {
                await app.setCountry(code);
                if (mounted) setState(() => step = 2);
              }),
            ),
          ),
        ]),
      );

  Widget _start() => _sheet(
        above: Text('加油', style: brush(80, color: Colors.white)),
        children: [
          Text(app.t('tagline'), style: h2, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(app.t('account_why'), style: body, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          if (app.online) ...[
            BigButton(app.t('create_or_sign_in'), onPressed: busy ? null : _account),
            const SizedBox(height: 10),
          ],
          QuietButton(app.t('start_now'), onPressed: busy ? null : _guest),
        ],
      );
}

class CountryList extends StatelessWidget {
  const CountryList({super.key, required this.onPick});
  final void Function(String code) onPick;

  @override
  Widget build(BuildContext context) => ListView(children: [
        for (final c in countries.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Text(flag(c.key), style: const TextStyle(fontSize: 26)),
            title: Text(c.value, style: body),
            onTap: () => onPick(c.key),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Text(flag('XX'), style: const TextStyle(fontSize: 26)),
          title: Text(app.t('other_country'), style: body),
          onTap: () => onPick('XX'),
        ),
      ]);
}
