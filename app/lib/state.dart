import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Brightness;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kDebugMode;
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;

import 'content.dart';
import 'reminder.dart';
import 'voice.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_KEY');

/// Friends and challenges are finished but switched off for the first release.
/// Add "FRIENDS": true to config.json to bring them back.
const friendsOn = bool.fromEnvironment('FRIENDS');
const _link = 'com.hanora.app://login-callback'; // also in tool/setup.dart and in Supabase
const siteUrl = String.fromEnvironment('SITE_URL'); // privacy policy and support pages

final app = AppState();

/// How long until a word comes back, by box. Same steps as in the database.
const _steps = [
  Duration(minutes: 10), Duration(days: 1), Duration(days: 3), Duration(days: 7),
  Duration(days: 16), Duration(days: 35), Duration(days: 90),
];

class WordState {
  WordState(this.box, this.due);
  int box;
  DateTime due;
}

class RankRow {
  RankRow(Map j)
      : rank = (j['rank'] as num).toInt(),
        username = j['username'],
        country = j['country'],
        points = (j['points'] as num).toInt(),
        isMe = j['is_me'] == true;
  final int rank;
  final String username;
  final String country;
  final int points;
  final bool isMe;
}

class MyRank {
  MyRank(Map j)
      : category = j['category'],
        points = (j['points'] as num).toInt(),
        globalRank = (j['global_rank'] as num).toInt(),
        globalTotal = (j['global_total'] as num).toInt(),
        countryRank = (j['country_rank'] as num).toInt(),
        countryTotal = (j['country_total'] as num).toInt();
  final String category;
  final int points, globalRank, globalTotal, countryRank, countryTotal;
}

/// Something to reach: a daily quest or a badge. [zh] is the character on it.
class Goal {
  const Goal(this.id, this.zh, this.have, this.need);
  final String id, zh;
  final int have, need;
  bool get done => have >= need;
  double get share => (have / need).clamp(0.0, 1.0);
}

class Partner {
  Partner(Map j)
      : id = j['id'],
        username = j['username'],
        country = j['country'],
        level = (j['level'] as num).toInt(),
        points = (j['points'] as num).toInt(),
        weekMinutes = (j['week_minutes'] as num).toInt(),
        state = j['state'] ?? '';
  final String id, username, country, state; // friends, incoming, sent
  final int level, points, weekMinutes;
}

class Challenge {
  Challenge(Map j)
      : id = j['id'],
        username = j['username'],
        country = j['country'],
        game = j['game'],
        words = [for (final w in j['words'] as List) '$w'],
        mine = j['mine'] == true,
        played = j['played'] == true,
        myCorrect = (j['my_correct'] as num?)?.toInt(),
        myMs = (j['my_ms'] as num?)?.toInt(),
        theirCorrect = (j['their_correct'] as num?)?.toInt(),
        theirMs = (j['their_ms'] as num?)?.toInt();
  final String id, username, country, game;
  final List<String> words;
  final bool mine, played;
  final int? myCorrect, myMs, theirCorrect, theirMs;
  bool get waitsForMe => !mine && !played;

  /// 1 I won, 0 draw, -1 the friend won. More right answers win, then speed.
  int get outcome => duel(myCorrect ?? 0, myMs ?? 0, theirCorrect ?? 0, theirMs ?? 0);
}

int duel(int correct, int ms, int theirCorrect, int theirMs) =>
    correct != theirCorrect ? (correct > theirCorrect ? 1 : -1) : theirMs.compareTo(ms);

/// The one place that holds what the user has done. Everything is saved on the
/// phone first, then sent to Supabase, so learning works without internet.
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  late SharedPreferences _prefs;
  final content = Content();
  final voice = Voice();
  final _reminder = Reminder();

  String lang = 'en';
  String country = 'XX';
  String username = '';
  bool onboarded = false;
  int level = 1; // the HSK level I am learning
  bool discoverable = false; // others may find me as a partner
  int? reminderAt; // minutes after midnight, -1 = off, null = never asked
  int news = 0; // requests and challenges waiting for me
  String look = 'system'; // system, light or dark
  final Map<String, WordState> words = {};
  Set<String> done = {}; // finished lessons, e.g. "greet:0"
  Map<String, int> seconds = {}; // day -> seconds studied
  Set<String> favourites = {};
  Set<String> readStories = {};
  bool storyChinese = false; // show stories in Chinese
  bool storyPinyin = true;
  Map<String, int> _tally = {}; // today: lessons, games, correct, reviews
  String _tallyDay = '';
  Map<String, int> _total = {}; // the same, all time, plus perfect and passed
  List<Goal> justEarned = []; // badges won by the last result
  List<dynamic> _queue = [];
  bool _flushing = false;

  DateTime _lastTouch = DateTime.now();
  bool _visible = true;

  bool get online => _url.startsWith('https://') && _key.isNotEmpty;
  SupabaseClient get _db => Supabase.instance.client;
  bool _ready = false;
  User? get user => _ready ? _db.auth.currentUser : null;
  bool get signedIn => user != null;
  bool get isGuest => user?.isAnonymous ?? true;

  // ---------- start ----------
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    lang = _prefs.getString('lang') ?? 'en';
    country = _prefs.getString('country') ?? 'XX';
    username = _prefs.getString('username') ?? '';
    onboarded = _prefs.getBool('onboarded') ?? false;
    level = _prefs.getInt('level') ?? 1;
    reminderAt = _prefs.getInt('reminder');
    look = _prefs.getString('look') ?? 'system';
    done = (_prefs.getStringList('done') ?? []).toSet();
    seconds = (jsonDecode(_prefs.getString('seconds') ?? '{}') as Map)
        .map((k, v) => MapEntry('$k', (v as num).toInt()));
    favourites = (_prefs.getStringList('fav') ?? []).toSet();
    readStories = (_prefs.getStringList('stories') ?? []).toSet();
    _logins = (_prefs.getStringList('logins') ?? []).toSet();
    storyChinese = _prefs.getBool('story_zh') ?? false;
    storyPinyin = _prefs.getBool('story_py') ?? true;
    _tally = _counts('tally');
    _tallyDay = _prefs.getString('tally_day') ?? '';
    _total = _counts('total');
    _queue = jsonDecode(_prefs.getString('queue') ?? '[]') as List;
    (jsonDecode(_prefs.getString('words') ?? '{}') as Map).forEach((k, v) {
      words['$k'] = WordState(v[0] as int, DateTime.fromMillisecondsSinceEpoch(v[1] as int));
    });

    // This app brings newer content than anything saved by an older version.
    if ((_prefs.getInt('bundle') ?? 0) < Content.bundle) {
      for (final p in Content.packs) {
        await _prefs.remove('pack_$p');
        if ((_prefs.getInt('pack_v_$p') ?? 0) < Content.bundle) await _prefs.setInt('pack_v_$p', Content.bundle);
      }
      await _prefs.setInt('bundle', Content.bundle);
    }
    for (final p in Content.packs) {
      final saved = _prefs.getString('pack_$p');
      try {
        content.apply(p, saved ?? await Content.bundled(p));
      } catch (e) {
        debugPrint('Saved pack $p is broken, using the built-in one: $e');
        content.apply(p, await Content.bundled(p));
      }
    }
    await voice.init();
    unawaited(_planReminder());
    WidgetsBinding.instance.addObserver(this);
    Timer.periodic(const Duration(seconds: 30), (_) => _beat());

    if (online) {
      try {
        await Supabase.initialize(url: _url, anonKey: _key);
        _ready = true;
        _userId = user?.id;
        _db.auth.onAuthStateChange.listen((s) {
          if (s.event == AuthChangeEvent.signedIn) unawaited(_entered());
        }, onError: (Object e) {
          debugPrint('Login failed: $e');
          loginFailed = true;
          notifyListeners();
        });
        unawaited(_syncAll());
        unawaited(loadLogins());
      } catch (e) {
        debugPrint('Supabase did not start: $e');
      }
    }
  }

  Map<String, int> _counts(String key) => (jsonDecode(_prefs.getString(key) ?? '{}') as Map)
      .map((k, v) => MapEntry('$k', (v as num).toInt()));

  Future<void> _syncAll() async {
    await _updateContent();
    if (signedIn) {
      await _claimGuest();
      await _flush();
      await _pull();
      await checkNews();
    }
  }

  // ---------- language ----------
  String t(String key) {
    final s = content.ui[key];
    return s?[lang] ?? s?['en'] ?? key;
  }

  String tr(Tr m) => m[lang] ?? m['en'] ?? '';

  Future<void> setLang(String code) async {
    lang = code;
    await _prefs.setString('lang', code);
    notifyListeners();
    unawaited(_planReminder());
    await _saveProfile({'lang': code});
  }

  bool get dark => switch (look) {
        'dark' => true,
        'light' => false,
        _ => WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark,
      };

  Future<void> setLook(String value) async {
    look = value;
    await _prefs.setString('look', value);
    notifyListeners();
  }

  @override
  void didChangePlatformBrightness() {
    if (look == 'system') notifyListeners();
  }

  Future<void> setLevel(int value) async {
    level = value;
    await _prefs.setInt('level', value);
    notifyListeners();
    await _saveProfile({'target_level': value});
  }

  Future<void> setCountry(String code) async {
    country = code;
    await _prefs.setString('country', code);
    notifyListeners();
    await _saveProfile({'country': code});
  }

  Future<void> finishOnboarding() async {
    onboarded = true;
    await _prefs.setBool('onboarded', true);
    notifyListeners();
  }

  // ---------- account ----------
  String? _userId; // whose data is on this phone now
  bool loginFailed = false; // the browser came back without a login
  String get email => user?.email ?? '';
  Set<String> _logins = {}; // google and apple, when they are switched on in Supabase

  /// Released apps show only the logins that work. While you test, both buttons
  /// are always there and say when one is not switched on yet.
  bool loginWorks(String name) => _logins.contains(name);
  bool showLogin(String name) => kDebugMode || loginWorks(name);

  /// Asks Supabase which logins are switched on, so no new release is needed.
  Future<void> loadLogins() async {
    if (!online) return;
    try {
      final r = await http
          .get(Uri.parse('$_url/auth/v1/settings'), headers: {'apikey': _key})
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) throw Exception('status ${r.statusCode}');
      final on = (jsonDecode(r.body) as Map)['external'] as Map;
      _logins = {
        for (final name in ['google', 'apple'])
          if (on[name] == true) name
      };
      await _prefs.setStringList('logins', _logins.toList());
      notifyListeners();
    } catch (e) {
      debugPrint('Logins not checked: $e');
    }
  }

  Future<void> startAsGuest() async {
    if (online && !signedIn) {
      try {
        await _db.auth.signInAnonymously();
        await _entered();
      } catch (e) {
        debugPrint('Guest account not created, continuing on this phone only: $e');
      }
    }
  }

  /// Before a guest signs in: get the token that moves the progress along.
  Future<void> _keepGuest() async {
    loginFailed = false;
    if (!signedIn || !isGuest) return;
    try {
      await _flush();
      await _prefs.setString('claim', '${await _db.rpc('guest_token')}');
    } catch (e) {
      debugPrint('No guest token: $e');
    }
  }

  /// Opens the browser. The app hears about the login through [_link].
  Future<void> signInWithGoogle() async {
    await _keepGuest();
    await _db.auth.signInWithOAuth(OAuthProvider.google,
        redirectTo: _link,
        authScreenLaunchMode: LaunchMode.externalApplication,
        queryParams: {'prompt': 'select_account'});
  }

  /// Face ID or Touch ID on iPhone, Apple's page in the browser on Android.
  /// False when the user closes the window.
  Future<bool> signInWithApple() async {
    await _keepGuest();
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return _db.auth.signInWithOAuth(OAuthProvider.apple,
          redirectTo: _link, authScreenLaunchMode: LaunchMode.externalApplication);
    }
    final nonce = _db.auth.generateRawNonce();
    final AuthorizationCredentialAppleID id;
    try {
      id = await SignInWithApple.getAppleIDCredential(
          scopes: [AppleIDAuthorizationScopes.email],
          nonce: sha256.convert(utf8.encode(nonce)).toString());
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return false;
      rethrow;
    }
    final token = id.identityToken;
    if (token == null) throw const AuthException('Apple sent no token');
    await _db.auth.signInWithIdToken(provider: OAuthProvider.apple, idToken: token, nonce: nonce);
    await _entered();
    return true;
  }

  /// New and old users alike: a code by email, no password.
  Future<void> sendCode(String email) async {
    await _keepGuest();
    await _db.auth.signInWithOtp(email: email);
  }

  Future<void> enterCode(String email, String code) async {
    await _db.auth.verifyOTP(email: email, token: code, type: OtpType.email);
    await _entered();
  }

  /// Only for accounts made with a password, such as the one for store reviewers.
  Future<void> signInWithPassword(String email, String password) async {
    await _keepGuest();
    await _db.auth.signInWithPassword(email: email, password: password);
    await _entered();
  }

  /// Runs once after every login, whichever way it came.
  Future<void> _entered() async {
    final u = user;
    if (u == null || u.id == _userId) return;
    _userId = u.id;
    try {
      final me = await _db.from('profiles').select('country').eq('id', u.id).single();
      if (me['country'] == 'XX') {
        await _saveProfile({'country': country, 'lang': lang, 'target_level': level});
      }
    } catch (e) {
      debugPrint('New profile not filled in: $e');
    }
    if (!u.isAnonymous && !onboarded) await finishOnboarding();
    await _syncAll();
    notifyListeners();
  }

  Future<void> _claimGuest() async {
    final token = _prefs.getString('claim');
    if (token == null || !canPartner) return;
    try {
      await _db.rpc('claim_guest', params: {'p_token': token});
      await _prefs.remove('claim');
    } catch (e) {
      debugPrint('Guest progress will be moved later: $e');
    }
  }

  Future<void> signOut() async {
    await _db.auth.signOut();
    await _clearLocal();
  }

  /// Apple wants its login cancelled too. It needs a fresh confirmation from the
  /// user, so closing Apple's window stops the deletion. Any other problem does
  /// not: people must always be able to delete their account.
  Future<bool> _cancelApple() async {
    final providers = user?.appMetadata['providers'];
    if (providers is! List || !providers.contains('apple')) return true;
    if (defaultTargetPlatform != TargetPlatform.iOS) return true;
    try {
      final id = await SignInWithApple.getAppleIDCredential(scopes: []);
      await _db.functions.invoke('revoke-apple', body: {'code': id.authorizationCode});
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return false;
      debugPrint('Apple login not cancelled: $e');
    } catch (e) {
      debugPrint('Apple login not cancelled: $e');
    }
    return true;
  }

  Future<void> deleteAccount() async {
    if (signedIn) {
      if (!await _cancelApple()) return;
      await _db.rpc('delete_account');
      try {
        await _db.auth.signOut(scope: SignOutScope.local);
      } catch (_) {}
    }
    await _clearLocal();
  }

  Future<void> _clearLocal() async {
    words.clear();
    done = {};
    seconds = {};
    favourites = {};
    readStories = {};
    _tally = {};
    _total = {};
    _queue = [];
    username = '';
    discoverable = false;
    news = 0;
    _userId = null;
    onboarded = false;
    for (final k in ['words', 'done', 'seconds', 'queue', 'username', 'onboarded', 'fav', 'stories', 'tally', 'total', 'claim']) {
      await _prefs.remove(k);
    }
    notifyListeners();
  }

  /// Returns false when the phone does not allow notifications.
  Future<bool> setReminder(int minutes) async {
    final ok = minutes < 0 || await _reminder.allow();
    reminderAt = ok ? minutes : -1;
    await _prefs.setInt('reminder', reminderAt!);
    notifyListeners();
    await _planReminder();
    return ok;
  }

  Future<void> _planReminder() async {
    final at = reminderAt;
    if (at == null) return;
    await _reminder.plan(at, [for (var i = 0; i < 4; i++) t('reminder_$i')], skipToday: _today('lessons') > 0);
  }

  /// Throws when the name is taken or not allowed.
  Future<void> setUsername(String name) async {
    await _db.from('profiles').update({'username': name}).eq('id', user!.id);
    username = name;
    await _prefs.setString('username', name);
    notifyListeners();
  }

  Future<void> _saveProfile(Map<String, dynamic> values) async {
    if (!signedIn) return;
    try {
      await _db.from('profiles').update(values).eq('id', user!.id);
    } catch (e) {
      debugPrint('Profile not saved: $e');
    }
  }

  // ---------- learning ----------
  List<Word> get dueWords {
    final now = DateTime.now();
    final due = words.entries.where((e) => e.value.due.isBefore(now)).toList()
      ..sort((a, b) => a.value.due.compareTo(b.value.due));
    return [
      for (final e in due)
        if (content.words[e.key] != null) content.words[e.key]!
    ];
  }

  int get learnedWords => words.values.where((w) => w.box >= 1).length;

  int doneIn(Unit u) => [
        for (var i = 0; i < u.lessons; i++)
          if (done.contains('${u.id}:$i')) i
      ].length;

  /// Saves the result of a lesson, game or test.
  /// [answers]: word id -> remembered or not.
  Future<void> finish(String kind, String ref, int correct, int total,
      {Map<String, bool> answers = const {}}) async {
    final now = DateTime.now();
    answers.forEach((id, ok) {
      final w = words.putIfAbsent(id, () => WordState(0, now));
      if (ok) {
        if (!w.due.isAfter(now)) {
          w.box = w.box < 6 ? w.box + 1 : 6;
          w.due = now.add(_steps[w.box]);
        }
      } else {
        w.box = w.box > 2 ? w.box - 2 : 0;
        w.due = now.add(_steps[0]);
      }
    });
    final before = badges.where((b) => b.done).map((b) => b.id).toSet();
    if (kind == 'unit' || kind == 'grammar') done.add(ref);
    _count(kind, correct, total);
    justEarned = badges.where((b) => b.done && !before.contains(b.id)).toList();
    await _saveProgress();
    unawaited(_planReminder());

    if (kind != 'review' && total > 0) {
      _queue.add({
        'fn': 'submit_result',
        'p': {'p_kind': kind, 'p_ref': ref, 'p_correct': correct, 'p_total': total}
      });
    }
    if (answers.isNotEmpty) {
      _queue.add({
        'fn': 'review_words',
        'p': {
          'p_items': [for (final e in answers.entries) {'id': e.key, 'ok': e.value}]
        }
      });
    }
    if (_queue.length > 300) _queue = _queue.sublist(_queue.length - 300);
    await _prefs.setString('queue', jsonEncode(_queue));
    notifyListeners();
    unawaited(_flush());
  }

  /// The best scores of a mock exam: listen, read, write -> 0 to 100.
  Map<String, int> mockBest(int level, [int paper = 1]) => _counts(_mockKey(level, paper));
  String _mockKey(int level, int paper) => paper == 1 ? 'mock_$level' : 'mock_${level}_$paper';

  Future<void> saveMock(int level, int paper, Map<String, int> scores) async {
    final best = mockBest(level, paper);
    scores.forEach((k, v) => best[k] = v > (best[k] ?? -1) ? v : best[k]!);
    await _prefs.setString(_mockKey(level, paper), jsonEncode(best));
    notifyListeners();
  }

  // ---------- quests and badges ----------
  void _count(String kind, int correct, int total) {
    final today = day(DateTime.now());
    if (_tallyDay != today) {
      _tallyDay = today;
      _tally = {};
    }
    void add(String key, [int n = 1]) {
      _tally[key] = (_tally[key] ?? 0) + n;
      _total[key] = (_total[key] ?? 0) + n;
    }

    add('correct', correct);
    if (kind == 'unit' || kind == 'grammar') add('lessons');
    if (kind == 'game') add('games');
    if (kind == 'review') add('reviews');
    if (total >= 5 && correct == total) add('perfect');
    if (kind == 'test' && correct * 10 >= total * 6) add('passed');
  }

  int _today(String key) => _tallyDay == day(DateTime.now()) ? _tally[key] ?? 0 : 0;

  /// Three small quests a day. The third one changes with the day of the week.
  List<Goal> get quests => [
        Goal('lessons', '课', _today('lessons'), 1),
        Goal('correct', '对', _today('correct'), 25),
        switch (DateTime.now().weekday % 3) {
          0 => Goal('games', '玩', _today('games'), 2),
          1 => Goal('minutes', '时', minutesToday, 10),
          _ => Goal('perfect', '满', _today('perfect'), 1),
        },
      ];

  List<Goal> get badges {
    int all(String k) => _total[k] ?? 0;
    final grammarDone = done.where((d) => d.startsWith('grammar:')).length;
    return [
      Goal('first', '一', done.length, 1),
      Goal('words50', '字', learnedWords, 50),
      Goal('words300', '词', learnedWords, 300),
      Goal('words900', '典', learnedWords, 900),
      Goal('words1800', '千', learnedWords, 1800),
      Goal('streak3', '火', streak, 3),
      Goal('streak7', '周', streak, 7),
      Goal('streak30', '月', streak, 30),
      Goal('grammar10', '法', grammarDone, 10),
      Goal('grammar50', '文', grammarDone, content.grammar.isEmpty ? 1 : content.grammar.length),
      Goal('games25', '玩', all('games'), 25),
      Goal('perfect10', '满', all('perfect'), 10),
      Goal('exam', '考', all('passed'), 1),
      Goal('hours10', '勤', totalMinutes, 600),
      Goal('hours100', '师', totalMinutes, 6000),
    ];
  }

  Future<void> toggleFavourite(String id) async {
    if (!favourites.remove(id)) favourites.add(id);
    notifyListeners();
    await _prefs.setStringList('fav', favourites.toList());
  }

  Future<void> markStory(String id) async {
    if (!readStories.add(id)) return;
    notifyListeners();
    await _prefs.setStringList('stories', readStories.toList());
  }

  Future<void> setStoryView({bool? chinese, bool? pinyin}) async {
    storyChinese = chinese ?? storyChinese;
    storyPinyin = pinyin ?? storyPinyin;
    notifyListeners();
    await _prefs.setBool('story_zh', storyChinese);
    await _prefs.setBool('story_py', storyPinyin);
  }

  Future<void> _saveProgress() async {
    await _prefs.setString('tally', jsonEncode(_tally));
    await _prefs.setString('tally_day', _tallyDay);
    await _prefs.setString('total', jsonEncode(_total));
    await _prefs.setString('words',
        jsonEncode(words.map((k, v) => MapEntry(k, [v.box, v.due.millisecondsSinceEpoch]))));
    await _prefs.setStringList('done', done.toList());
  }

  /// Sends saved results. Stops at the first network problem and tries later;
  /// drops a result only when the server itself refuses it.
  Future<void> _flush() async {
    if (_flushing || !signedIn) return;
    _flushing = true;
    try {
      while (_queue.isNotEmpty) {
        final item = _queue.first as Map;
        try {
          await _db.rpc(item['fn'], params: Map<String, dynamic>.from(item['p'] as Map));
        } on PostgrestException catch (e) {
          // Too many at once (for example after a long time offline): keep it for later.
          if (e.message.contains('slow down')) return;
          debugPrint('Server refused ${item['fn']}: ${e.message}');
        }
        if (_queue.isNotEmpty) _queue.removeAt(0);
        await _prefs.setString('queue', jsonEncode(_queue));
      }
    } catch (e) {
      debugPrint('Offline, will send later: $e');
    } finally {
      _flushing = false;
    }
  }

  /// Brings progress from the server, for example on a new phone.
  Future<void> _pull() async {
    try {
      final me = await _db.from('profiles').select().eq('id', user!.id).single();
      username = me['username'];
      level = me['target_level'] as int;
      discoverable = me['discoverable'] == true;
      await _prefs.setInt('level', level);
      await _prefs.setString('username', username);
      if (me['country'] != 'XX') {
        country = me['country'];
        await _prefs.setString('country', country);
      }
      for (var from = 0;; from += 1000) {
        final rows = await _db
            .from('word_progress')
            .select('word_id, box, due_at')
            .order('word_id')
            .range(from, from + 999);
        for (final r in rows) {
          final box = r['box'] as int;
          final mine = words[r['word_id']];
          if (mine == null || box > mine.box) {
            words[r['word_id']] = WordState(box, DateTime.parse(r['due_at']).toLocal());
          }
        }
        if (rows.length < 1000) break;
      }
      final res = await _db.from('results').select('ref_id').inFilter('kind', ['unit', 'grammar']).limit(1000);
      done.addAll(res.map((r) => '${r['ref_id']}'));
      final days = await _db.from('study_days').select().order('day', ascending: false).limit(120);
      for (final d in days) {
        final s = d['seconds'] as int;
        if (s > (seconds[d['day']] ?? 0)) seconds['${d['day']}'] = s;
      }
      await _saveProgress();
      notifyListeners();
    } catch (e) {
      debugPrint('Could not read progress: $e');
    }
  }

  Future<void> _updateContent() async {
    try {
      final rows = await _db.from('content_packs').select('name, version').inFilter('name', Content.packs);
      for (final r in rows) {
        final String name = r['name'];
        final version = r['version'] as int;
        if (version <= (_prefs.getInt('pack_v_$name') ?? Content.bundle)) continue;
        final full = await _db.from('content_packs').select('data').eq('name', name).single();
        final source = jsonEncode(full['data']);
        content.apply(name, source);
        await _prefs.setString('pack_$name', source);
        await _prefs.setInt('pack_v_$name', version);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('No content update: $e');
    }
  }

  // ---------- study time ----------
  void touched() => _lastTouch = DateTime.now();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    if (_visible) {
      touched();
      unawaited(_flush());
      unawaited(checkNews());
    }
  }

  static String day(DateTime d) => d.toIso8601String().substring(0, 10);

  /// Counts only when the app is open and was touched in the last 90 seconds.
  Future<void> _beat() async {
    if (!_visible || !onboarded || DateTime.now().difference(_lastTouch).inSeconds > 90) return;
    final d = day(DateTime.now());
    seconds[d] = (seconds[d] ?? 0) + 30;
    await _prefs.setString('seconds', jsonEncode(seconds));
    notifyListeners();
    if (signedIn) {
      try {
        await _db.rpc('heartbeat');
      } catch (e) {
        debugPrint('Study time not sent: $e');
      }
    }
  }

  int get minutesToday => (seconds[day(DateTime.now())] ?? 0) ~/ 60;
  int get totalMinutes => seconds.values.fold(0, (a, b) => a + b) ~/ 60;

  int get streak {
    final now = DateTime.now();
    var n = 0;
    for (var i = 0; i < 400; i++) {
      final studied = (seconds[day(DateTime(now.year, now.month, now.day - i))] ?? 0) > 0;
      if (studied) {
        n++;
      } else if (i > 0) {
        break; // today may still be empty
      }
    }
    return n;
  }

  // ---------- rankings ----------
  Future<List<RankRow>> leaderboard(String category, bool local) async {
    final r = await _db.rpc('leaderboard', params: {'p_category': category, 'p_local': local});
    return (r as List).map((e) => RankRow(e as Map)).toList();
  }

  Future<Map<String, MyRank>> myRanks() async {
    await _flush();
    final r = await _db.rpc('my_ranks');
    return {for (final e in r as List) '${e['category']}': MyRank(e as Map)};
  }

  // ---------- partners ----------
  bool get canPartner => signedIn && !isGuest;

  Future<void> setDiscoverable(bool value) async {
    await _db.from('profiles').update({'discoverable': value}).eq('id', user!.id);
    discoverable = value;
    notifyListeners();
  }

  Future<List<Partner>> partners() async =>
      [for (final e in await _db.rpc('my_partners') as List) Partner(e as Map)];

  Future<List<Partner>> findPartners(int level, bool local) async => [
        for (final e in await _db.rpc('find_partners', params: {'p_level': level, 'p_local': local}) as List)
          Partner(e as Map)
      ];

  Future<List<Challenge>> challenges() async =>
      [for (final e in await _db.rpc('my_challenges') as List) Challenge(e as Map)];

  /// Returns "sent" or "friends".
  Future<String> askPartner(String id) async => '${await _db.rpc('ask_partner', params: {'p_user': id})}';
  Future<String> askByName(String name) async =>
      '${await _db.rpc('ask_by_name', params: {'p_username': name})}';
  Future<void> answerPartner(String id, bool yes) async =>
      await _db.rpc('answer_partner', params: {'p_user': id, 'p_yes': yes});
  Future<void> blockUser(String id) async =>
      await _db.rpc('block_user', params: {'p_user': id});
  Future<void> unblockUser(String id) async =>
      await _db.rpc('unblock_user', params: {'p_user': id});
  Future<void> reportUser(String id, String reason) async =>
      await _db.rpc('report_user', params: {'p_user': id, 'p_reason': reason});
  Future<Map<String, String>> blocked() async =>
      {for (final e in await _db.rpc('my_blocks') as List) '${e['id']}': '${e['username']}'};

  Future<void> sendChallenge(String id, String game, List<String> words, int correct, int ms) async =>
      await _db.rpc('send_challenge',
          params: {'p_user': id, 'p_game': game, 'p_words': words, 'p_correct': correct, 'p_ms': ms});

  /// Sends my result and returns the friend's: correct answers and time.
  Future<(int, int)> playChallenge(String id, int correct, int ms) async {
    final r = await _db.rpc('play_challenge', params: {'p_id': id, 'p_correct': correct, 'p_ms': ms}) as List;
    final row = r.first as Map;
    return ((row['their_correct'] as num).toInt(), (row['their_ms'] as num).toInt());
  }

  Future<void> checkNews() async {
    if (!friendsOn || !canPartner) return;
    try {
      final asks = (await partners()).where((p) => p.state == 'incoming').length;
      final duels = (await challenges()).where((c) => c.waitsForMe).length;
      if (asks + duels != news) {
        news = asks + duels;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Partners not available: $e');
    }
  }

  /// Photo for a China article: upload `<id>.jpg` to the "china" bucket.
  String? photo(String id) => online ? '$_url/storage/v1/object/public/china/$id.jpg' : null;
}
