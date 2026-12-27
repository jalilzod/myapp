import 'content.dart';

/// A Chinese name that sounds a little like the user's own name.
class ChineseName {
  const ChineseName(this.family, this.familyPy, this.given, this.givenPy, this.t);
  final String family, familyPy, given;
  final List<String> givenPy;
  final Tr t; // what the given name means
  String get zh => '$family$given';
  List<String> get py => [familyPy, ...givenPy];
}

/// Real family names, by the first sound of the user's name.
const _families = <String, List<(String, String)>>{
  'a': [('安', 'Ān'), ('艾', 'Ài')],
  'b': [('白', 'Bái'), ('包', 'Bāo')],
  'c': [('陈', 'Chén'), ('程', 'Chéng')],
  'd': [('丁', 'Dīng'), ('杜', 'Dù')],
  'f': [('方', 'Fāng'), ('冯', 'Féng')],
  'g': [('高', 'Gāo'), ('顾', 'Gù')],
  'h': [('韩', 'Hán'), ('何', 'Hé')],
  'j': [('江', 'Jiāng'), ('金', 'Jīn')],
  'k': [('柯', 'Kē'), ('孔', 'Kǒng')],
  'l': [('李', 'Lǐ'), ('林', 'Lín')],
  'm': [('马', 'Mǎ'), ('孟', 'Mèng')],
  'n': [('倪', 'Ní'), ('宁', 'Níng')],
  'o': [('欧', 'Ōu'), ('吴', 'Wú')],
  'p': [('潘', 'Pān'), ('彭', 'Péng')],
  'q': [('秦', 'Qín'), ('钱', 'Qián')],
  'r': [('罗', 'Luó'), ('任', 'Rén')],
  's': [('孙', 'Sūn'), ('苏', 'Sū')],
  't': [('唐', 'Táng'), ('田', 'Tián')],
  'v': [('魏', 'Wèi'), ('温', 'Wēn')],
  'x': [('夏', 'Xià'), ('谢', 'Xiè')],
  'y': [('杨', 'Yáng'), ('叶', 'Yè')],
  'z': [('周', 'Zhōu'), ('张', 'Zhāng')],
};

// Given name | pinyin | sounds it fits | meaning in English, Russian, Tajik.
const _men = '''
安华|ān huá|an al ha|peaceful and splendid|спокойный и блистательный|ором ва дурахшон
博文|bó wén|bo be ba|wide learning|широкие знания|дониши васеъ
达明|dá míng|da di de do|bright and successful|светлый и успешный|равшан ва муваффақ
德伟|dé wěi|de di da|great and kind-hearted|великодушный и сильный|бузург ва накукор
凡星|fán xīng|fa fi fe|a star among people|звезда среди людей|ситора дар байни мардум
海峰|hǎi fēng|ha he hu ho|sea and mountain peak|море и горная вершина|баҳр ва қуллаи кӯҳ
浩然|hào rán|ho ha hu|wide as the sky|широкий, как небо|васеъ мисли осмон
嘉豪|jiā háo|ja je jo ge|excellent and generous|превосходный и щедрый|аъло ва саховатманд
家明|jiā míng|ja ji ge|light of the family|свет семьи|нури оила
俊杰|jùn jié|ju je jo gi|handsome and outstanding|красивый и выдающийся|зебо ва барҷаста
凯文|kǎi wén|ka ke ki ko|victory and learning|победа и учёность|ғалаба ва илм
乐天|lè tiān|le la lo ru|happy in every weather|радостный при любой погоде|хушҳол дар ҳар ҳол
力行|lì xíng|li le ri ra|strong in action|сильный в деле|қавӣ дар амал
明远|míng yuǎn|mi me ma mu|bright and far-seeing|мудрый и дальновидный|доно ва дурандеш
南山|nán shān|na ne ni no|southern mountain, long life|южная гора, долголетие|кӯҳи ҷанубӣ, умри дароз
鹏飞|péng fēi|pe pa po pi|flies like a great bird|летит как великая птица|мисли паррандаи бузург мепарад
瑞林|ruì lín|ru ro re ra ri|forest of good luck|лес удачи|ҷангали бахт
思远|sī yuǎn|si se sa so su|thinks far ahead|мыслит далеко вперёд|дур фикр мекунад
泰山|tài shān|ta te ti to|as steady as Mount Tai|прочный, как гора Тайшань|устувор мисли кӯҳи Тайшан
天佑|tiān yòu|ti ta te|protected by heaven|хранимый небом|дар паноҳи осмон
伟杰|wěi jié|vi ve va vo|great hero|великий герой|қаҳрамони бузург
文博|wén bó|ve vi vo|learned and wise|учёный и мудрый|донишманд ва хирадманд
晓东|xiǎo dōng|xi sh so|dawn in the east|рассвет на востоке|субҳ дар шарқ
雅各|yǎ gè|ya yo ia ja|elegant and unique|изящный и особенный|зебо ва беназир
永康|yǒng kāng|yu yo ye|healthy for ever|здоровый навсегда|ҳамеша солим
宇航|yǔ háng|yu iu ju|sails through space|плывёт сквозь космос|дар кайҳон шино мекунад
子轩|zǐ xuān|zi ze za zo|noble and open-minded|благородный и открытый|наҷиб ва кушодадил
志强|zhì qiáng|zh za ch|strong will|сильная воля|иродаи қавӣ''';

const _women = '''
安娜|ān nà|an al ha ha|peaceful and graceful|спокойная и грациозная|ором ва назокатманд
白雪|bái xuě|ba be bi|white as snow|белая, как снег|сафед мисли барф
春燕|chūn yàn|ch ca cu|swallow in spring|весенняя ласточка|фароштуруки баҳорӣ
丹丹|dān dān|da di de do|warm red like dawn|тёплая, как заря|гарм мисли субҳ
芳华|fāng huá|fa fe fi|flower in full bloom|цветок в расцвете|гули шукуфта
海伦|hǎi lún|he ha hu ho|as deep as the sea|глубокая, как море|амиқ мисли баҳр
嘉怡|jiā yí|ja je ju ge|joyful and good|радостная и добрая|хушҳол ва нек
佳丽|jiā lì|ju ji gu|beautiful and fine|красивая и прекрасная|зебо ва хушрӯй
可欣|kě xīn|ka ke ki kr|brings joy|приносит радость|шодӣ меорад
兰心|lán xīn|la le lo|heart like an orchid|сердце как орхидея|дил мисли орхидея
丽娜|lì nà|li le ly ri|beautiful and gentle|красивая и нежная|зебо ва нозанин
美玲|měi líng|me ma mi mu|beautiful, voice like jade bells|красивая, голос как яшмовые колокольчики|зебо, овоз мисли занги нефрит
梦瑶|mèng yáo|mo ma mu|dream of precious jade|мечта о драгоценной яшме|орзуи нефрити қиматбаҳо
娜娜|nà nà|na ne|graceful|грациозная|назокатманд
妮可|nī kě|ni ny no|lovely girl|милая девушка|духтари дилрабо
佩兰|pèi lán|pe pa po|wears an orchid|носит орхидею|орхидея мепӯшад
晴雨|qíng yǔ|qu ga gi|sunshine after rain|солнце после дождя|офтоб баъди борон
如意|rú yì|ru ro ra re|wishes come true|желания сбываются|орзуҳо иҷро мешаванд
诗雅|shī yǎ|sh se si|elegant as a poem|изящная, как стихи|зебо мисли шеър
思琪|sī qí|si sa so sv|thoughtful, like fine jade|вдумчивая, как чистая яшма|бофикр, мисли нефрити тоза
婷婷|tíng tíng|ti ta te to|slim and graceful|стройная и грациозная|қоматбаланд ва зебо
晚晴|wǎn qíng|va ve vi vo|clear sky in the evening|ясный вечер|осмони софи бегоҳ
小月|xiǎo yuè|xe ks so|little moon|маленькая луна|моҳи хурд
雅婷|yǎ tíng|ya ia ja|elegant and beautiful|изящная и красивая|нозанин ва зебо
雨晨|yǔ chén|yu iu ju ul|morning rain|утренний дождь|борони саҳар
玉兰|yù lán|ol el al il|magnolia flower|цветок магнолии|гули магнолия
子涵|zǐ hán|za ze zi zu|kind and full of wisdom|добрая и мудрая|меҳрубон ва доно
珍珠|zhēn zhū|zh ma gu|pearl|жемчужина|марворид''';

const _cyrillic = {
  'а': 'a', 'б': 'b', 'в': 'v', 'г': 'g', 'ғ': 'g', 'д': 'd', 'е': 'e', 'ё': 'yo', 'ж': 'zh', 'з': 'z',
  'и': 'i', 'ӣ': 'i', 'й': 'y', 'к': 'k', 'қ': 'k', 'л': 'l', 'м': 'm', 'н': 'n', 'о': 'o', 'п': 'p',
  'р': 'r', 'с': 's', 'т': 't', 'у': 'u', 'ӯ': 'u', 'ф': 'f', 'х': 'h', 'ҳ': 'h', 'ц': 'c', 'ч': 'ch',
  'ҷ': 'j', 'ш': 'sh', 'щ': 'sh', 'ъ': '', 'ы': 'i', 'ь': '', 'э': 'e', 'ю': 'yu', 'я': 'ya',
};

/// Letters a to z only, whatever alphabet the name was typed in.
String latinName(String name) {
  final s = name.trim().toLowerCase().split('').map((c) => _cyrillic[c] ?? c).join();
  return s.replaceAll(RegExp('[^a-z]'), '');
}

/// Three names, the best fit first. The same name always gives the same answer.
List<ChineseName> chineseNames(String name, {required bool woman}) {
  final n = latinName(name);
  if (n.isEmpty) return const [];
  final rows = (woman ? _women : _men).split('\n').where((l) => l.isNotEmpty).map((l) => l.split('|')).toList();
  final seed = n.codeUnits.fold(7, (a, c) => (a * 31 + c) % 99991);
  int fit(List<String> r) {
    final sounds = r[2].split(' ');
    var p = 0;
    for (final s in sounds) {
      if (n.startsWith(s)) p += 60;
      final at = n.indexOf(s, 1);
      if (at > 0) p += 24 - at;
    }
    if (r[1][0] == n[0]) p += 12;
    return p * 100 + (r[0].codeUnitAt(0) * 17 + seed) % 97;
  }

  final order = rows.toList()..sort((a, b) => fit(b).compareTo(fit(a)));
  const alike = {'e': 'y', 'i': 'y', 'u': 'o', 'w': 'v'};
  final list = _families[n[0]] ?? _families[alike[n[0]] ?? 'l']!;
  return [
    for (var i = 0; i < 3; i++)
      ChineseName(
        list[(seed + i) % list.length].$1,
        list[(seed + i) % list.length].$2,
        order[i][0],
        order[i][1].split(' '),
        {'en': order[i][3], 'ru': order[i][4], 'tg': order[i][5]},
      )
  ];
}
