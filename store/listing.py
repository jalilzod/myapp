"""Store texts. python store/listing.py checks the length limits and writes store/LISTING.md"""
import os
T = {
 'en': dict(
  title='Hanora: Learn Chinese', subtitle='HSK words, tones and games',
  short='Learn Chinese in English, Russian or Tajik: HSK words, tones, games and tests.',
  keywords='chinese,mandarin,hsk,hanzi,pinyin,tones,vocabulary,grammar,characters,writing,dictionary,china',
  promo='New: 5 CSCA practice exams for studying in China! Plus the whole HSK 3.0 word list with 10,896 words and 12 HSK mock exams.',
  full='''Learn Chinese in your own language. Hanora explains everything in English, Russian and Tajik, in lessons of about five minutes.

SEE THE TONES
Every tone has its own colour and line, everywhere in the app. You see the melody of a word, hear it, and train it in the Tone Master game. In Tone Check you say the word yourself and see your own tones. Your voice stays on your phone.

HSK 1 TO HSK 7–9, STEP BY STEP
• 10,896 words: the whole new HSK 3.0 word list
• A lesson map that takes you across China, from Beijing to the space station
• Sound for every word and sentence, also slowly
• Animated stroke order, and writing with your finger
• 89 grammar lessons (HSK 1–6), with typical mistakes and the right way to say it

WORDS THAT STAY
Hanora brings each word back just before you forget it. Lessons, games and the dictionary work without internet.

PLAY AND COMPETE
• 7 games: tones, pairs, listening, sentences, speed, writing and chengyu
• Rankings for vocabulary, grammar, games, tests and study time, in your country and worldwide
• Daily quests and badges with Xiao Shi, the lion cub

GET READY FOR HSK
Twelve full mock exams, two for each level from HSK 1 to HSK 6, with the parts and times of the new HSK 3.0: listening with two voices, reading and writing. At the end you see your score, every right answer and the text of the recordings. Quick tests with new questions every time.

CSCA PRACTICE FOR UNIVERSITY
Five practice exams with the number of questions and the time of the CSCA: mathematics, physics, chemistry, Chinese for humanities and Chinese for science. Maths, physics and chemistry in Chinese and English, with a short solution for every question.

DISCOVER CHINA
220 illustrated stories and guides: festivals, cities, old dynasties, modern success stories, chengyu, great people, technology.
20 universities and a guide to studying in China. Chinese for real life: market, factory, taxi, hospital, bank, airport.
Read each one in your language or in easy Chinese with pinyin. Tap a word to hear it and see its meaning.

SAFE
No ads. No chat.

Two natural voices, made with AI, read every word, sentence and story. They work without internet.

Hanora is an independent app. It is not connected with the organisers of the HSK or CSCA exams.'''),
 'ru': dict(
  title='Hanora: китайский язык', subtitle='Слова HSK, тоны и игры',
  short='Китайский на русском и таджикском: слова HSK, тоны, иероглифы, игры и тесты.',
  keywords='китайский,hsk,иероглифы,пиньинь,тоны,слова,грамматика,словарь,путунхуа,учить,китай,прописи',
  promo='Новое: 5 пробных экзаменов CSCA для учёбы в Китае! А ещё весь список HSK 3.0: 10 896 слов и 12 пробных экзаменов HSK.',
  full='''Учите китайский на своём языке. Hanora объясняет всё на русском, таджикском и английском, урок занимает около пяти минут.

ТОНЫ МОЖНО УВИДЕТЬ
У каждого тона свой цвет и линия во всём приложении. Вы видите мелодию слова, слышите её и тренируете в игре «Мастер тонов». В «Проверке тонов» вы сами говорите слово и видите свои тоны. Голос остаётся на вашем телефоне.

ОТ HSK 1 ДО HSK 7–9 ШАГ ЗА ШАГОМ
• 10 896 слов: весь новый список HSK 3.0
• Карта уроков через весь Китай: от Пекина до космической станции
• Озвучка каждого слова и предложения, в том числе медленная
• Анимация порядка черт и письмо пальцем
• 89 уроков грамматики (HSK 1–6) с типичными ошибками и правильным вариантом

СЛОВА ОСТАЮТСЯ В ПАМЯТИ
Hanora возвращает слово как раз перед тем, как вы его забудете. Уроки, игры и словарь работают без интернета.

ИГРАЙТЕ И СОРЕВНУЙТЕСЬ
• 7 игр: тоны, пары, аудирование, фразы, скорость, письмо и чэнъюй
• Рейтинги по словам, грамматике, играм, тестам и времени учёбы: в вашей стране и в мире
• Задания дня и награды вместе с львёнком Сяо Ши

ПОДГОТОВКА К HSK
Двенадцать полных пробных экзаменов, по два на каждый уровень от HSK 1 до HSK 6, с частями и временем нового HSK 3.0: аудирование на два голоса, чтение и письмо. В конце вы видите баллы, правильные ответы и текст записей. Быстрые тесты каждый раз с новыми вопросами.

ПОДГОТОВКА К CSCA ДЛЯ ВУЗОВ
Пять тренировочных экзаменов, где столько же вопросов и времени, как в CSCA: математика, физика, химия, китайский для гуманитариев и китайский для точных наук. Математика, физика и химия на китайском и английском, с коротким решением каждого вопроса.

ОТКРОЙТЕ КИТАЙ
220 историй и гидов с картинками: праздники, города, древние династии, успехи современности, чэнъюй, великие люди, технологии.
20 университетов и гид по учёбе в Китае. Китайский для жизни: рынок, фабрика, такси, больница, банк, аэропорт.
Читайте на своём языке или на простом китайском с пиньинем. Нажмите на слово, чтобы услышать его и узнать значение.

БЕЗОПАСНО
Без рекламы. Без чата.

Два естественных голоса, созданных с помощью ИИ, читают каждое слово, предложение и историю. Они работают без интернета.

Hanora — независимое приложение. Оно не связано с организаторами экзаменов HSK и CSCA.'''),
 'tg': dict(
  title='Hanora: забони чинӣ', subtitle='Калимаҳои HSK ва бозиҳо',
  short='Забони чинӣ бо тоҷикӣ: калимаҳои HSK, оҳангҳо, иероглифҳо ва бозиҳо.',
  keywords='', promo='Нав: 5 имтиҳони озмоишии CSCA барои таҳсил дар Чин! Инчунин 10 896 калимаи HSK 3.0 ва 12 имтиҳони озмоишии HSK.',
  full='''Забони чиниро бо забони худат омӯз. Hanora ҳама чизро бо тоҷикӣ, русӣ ва англисӣ мефаҳмонад, як дарс қариб панҷ дақиқа аст.

ОҲАНГҲОРО ДИДАН МУМКИН
Дар барнома ҳар оҳанг ранг ва хати худро дорад. Шумо оҳанги калимаро мебинед, мешунавед ва дар бозии «Устоди оҳангҳо» машқ мекунед.

АЗ HSK 1 ТО HSK 7–9 ҚАДАМ БА ҚАДАМ
• 10 896 калима: тамоми рӯйхати нави HSK 3.0
• Овози ҳар калима ва ҷумла, оҳиста ҳам
• Тартиби хатҳо ва навиштан бо ангушт
• 89 дарси грамматика бо хатоҳои маъмул ва шакли дуруст

БОЗӢ ВА МУСОБИҚА
• 7 бозии шавқовар
• Рейтинг дар кишвари шумо ва дар ҷаҳон
• Вазифаҳои рӯз ва нишонҳо бо шербача Сяо Ши

ЧИНРО КАШФ КУНЕД
220 ҳикоя ва роҳнамои расмдор: идҳо, шаҳрҳо, сулолаҳои қадим, муваффақиятҳои имрӯз, чэнюй, бузургон, технология.
Бо забони худ ё бо чинии содда бо пинйин хонед. Калимаро пахш кунед, то онро шунавед ва маънояшро бинед.

БЕХАТАР
Бе реклама. Бе чат.

Hanora барномаи мустақил аст ва бо ташкилкунандагони имтиҳонҳои HSK ва CSCA алоқа надорад.''')}
LIMIT = dict(title=30, subtitle=30, short=80, keywords=100, promo=170, full=4000)
NAME = dict(title='Name (both stores)', subtitle='Subtitle (App Store)', short='Short description (Google Play)', keywords='Keywords (App Store)', promo='Promotional text (App Store)', full='Full description (both stores)')
out = '# Hanora store texts\n\nLengths are checked against the limits of both stores.\n'
for l, d in T.items():
    out += f"\n## {dict(en='English', ru='Русский', tg='Тоҷикӣ (for your website and social media)')[l]}\n"
    for k, v in d.items():
        assert len(v) <= LIMIT[k], (l, k, len(v)); 
        if v: out += f'\n**{NAME[k]}** ({len(v)}/{LIMIT[k]})\n\n```\n{v}\n```\n'
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'LISTING.md'), 'w', encoding='utf8').write(out); print('All lengths OK')
