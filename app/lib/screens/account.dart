import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart' show SignInWithAppleButton, SignInWithAppleButtonStyle;
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../fun.dart';
import '../state.dart';
import '../theme.dart';

/// Sign in with Google, Apple or a code by email. The same page makes a new
/// account, so nobody has to know which one they need. Closes with true.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final email = TextEditingController(), secret = TextEditingController();
  String step = 'start'; // start, code or password
  bool busy = false, closed = false;
  int wait = 0; // seconds until a new code may be sent
  Timer? timer;
  String? message;

  @override
  void initState() {
    super.initState();
    app.addListener(_watch);
    app.loadLogins();
  }

  @override
  void dispose() {
    app.removeListener(_watch);
    timer?.cancel();
    email.dispose();
    secret.dispose();
    super.dispose();
  }

  /// Google comes back through the browser, so the login can arrive at any moment.
  void _watch() {
    if (!mounted || closed) return;
    setState(() {}); // a login may have been switched on
    if (app.canPartner) {
      closed = true;
      Navigator.of(context).pop(true);
    } else if (app.loginFailed) {
      app.loginFailed = false;
      setState(() => message = app.t('login_failed'));
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await action();
      _watch();
    } on AuthException catch (e) {
      debugPrint('Login: ${e.code} ${e.message}');
      if (mounted) setState(() => message = app.t(_reason(e)));
    } catch (e) {
      debugPrint('Login: $e');
      if (mounted) setState(() => message = app.t('no_internet'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _reason(AuthException e) {
    final code = e.code ?? '';
    if (code.contains('rate_limit')) return 'too_many_codes';
    if (code == 'otp_expired') return 'wrong_code';
    if (code == 'invalid_credentials') return 'wrong_password';
    if (code == 'email_address_invalid' || code == 'validation_failed') return 'check_email';
    if (e.statusCode == null) return 'no_internet';
    return 'login_failed';
  }

  /// Google or Apple.
  void _with(String name, Future<void> Function() login) {
    if (busy) return;
    if (!app.loginWorks(name)) {
      app.loadLogins();
      setState(() => message = app.t('login_off'));
      return;
    }
    _run(login);
  }

  Future<void> _send() async {
    final e = email.text.trim();
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(e)) {
      setState(() => message = app.t('check_email'));
      return;
    }
    await _run(() async {
      await app.sendCode(e);
      if (!mounted) return;
      timer?.cancel();
      setState(() {
        step = 'code';
        secret.clear();
        wait = 60;
      });
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (wait <= 1) t.cancel();
        if (mounted) setState(() => wait--);
      });
    });
  }

  void _go(String to) => setState(() {
        step = to;
        message = null;
        secret.clear();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), children: [
            Center(child: Cub(step == 'code' ? 'read' : 'hi', size: 150)),
            const SizedBox(height: 8),
            Text(app.t(step == 'code' ? 'code_title' : 'sign_in_title'), style: h1, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(step == 'code' ? '${app.t('code_sent')} ${email.text.trim()}' : app.t('sign_in_about'),
                style: body.copyWith(color: inkSoft), textAlign: TextAlign.center),
            const SizedBox(height: 22),
            ...switch (step) { 'code' => _code(), 'password' => _password(), _ => _start() },
            if (message != null) ...[
              const SizedBox(height: 14),
              Text(message!, style: body.copyWith(color: wrong), textAlign: TextAlign.center),
            ],
            if (busy) const Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator())),
          ]),
        ),
      );

  Widget _emailField() => TextField(
      controller: email,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      style: body,
      onSubmitted: step == 'start' && !busy ? (_) => _send() : null,
      decoration: InputDecoration(labelText: app.t('email')));

  List<Widget> _start() {
    final apple = app.showLogin('apple'), google = app.showLogin('google');
    return [
      if (apple) ...[
        SignInWithAppleButton(
          onPressed: () => _with('apple', () async => await app.signInWithApple()),
          text: app.t('with_apple'),
          height: 54,
          borderRadius: BorderRadius.circular(18),
          style: app.dark ? SignInWithAppleButtonStyle.white : SignInWithAppleButtonStyle.black,
        ),
        const SizedBox(height: 12),
      ],
      if (google) ...[
        QuietButton(app.t('with_google'), onPressed: busy ? null : () => _with('google', app.signInWithGoogle)),
        const SizedBox(height: 12),
      ],
      if (apple || google)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Expanded(child: Divider(color: line)),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(app.t('or_email'), style: soft)),
            Expanded(child: Divider(color: line)),
          ]),
        ),
      _emailField(),
      const SizedBox(height: 14),
      BigButton(app.t('send_code'), onPressed: busy ? null : _send),
      const SizedBox(height: 8),
      TextButton(onPressed: busy ? null : () => _go('password'), child: Text(app.t('have_password'), style: soft)),
    ];
  }

  List<Widget> _code() => [
        TextField(
            controller: secret,
            autofocus: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
            textAlign: TextAlign.center,
            style: h1.copyWith(fontSize: 34, letterSpacing: 8),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: '······', helperText: app.t('code_spam'), helperMaxLines: 3)),
        const SizedBox(height: 14),
        BigButton(app.t('sign_in'),
            onPressed: busy || secret.text.length < 6
                ? null
                : () => _run(() => app.enterCode(email.text.trim(), secret.text))),
        const SizedBox(height: 10),
        QuietButton(wait > 0 ? '${app.t('new_code')} ($wait)' : app.t('new_code'),
            onPressed: busy || wait > 0 ? null : _send),
        TextButton(onPressed: busy ? null : () => _go('start'), child: Text(app.t('other_email'), style: soft)),
      ];

  List<Widget> _password() => [
        _emailField(),
        const SizedBox(height: 12),
        TextField(
            controller: secret,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            style: body,
            decoration: InputDecoration(labelText: app.t('password'))),
        const SizedBox(height: 14),
        BigButton(app.t('sign_in'),
            onPressed: busy ? null : () => _run(() => app.signInWithPassword(email.text.trim(), secret.text))),
        TextButton(onPressed: busy ? null : () => _go('start'), child: Text(app.t('without_password'), style: soft)),
      ];
}
