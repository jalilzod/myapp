"""Makes the Hanora website: python site/build.py   ->  site/public  (upload this folder to Cloudflare Pages)."""
import html, os, shutil
# ---------------- FILL IN THESE FOUR LINES ----------------
EMAIL = 'hanora.app@gmail.com'          # people write here for help and for deleting accounts
OWNER = 'Qiyomiddin Jalilov'   # the same name as in your store accounts
REGION = 'Germany'            # Supabase > Project Settings > General, for example: Frankfurt, Germany
DATE = '27.12.2026'                   # change it when you change the policy
APP_STORE = 'https://apps.apple.com/app/id6851204697'
# ----------------------------------------------------------
H = os.path.dirname(os.path.abspath(__file__)); OUT = f'{H}/public'; A = f'{H}/../app/assets'
LANG = {'en': 'English', 'ru': 'Русский', 'tg': 'Тоҷикӣ'}
P = {}
P['index'] = {
 'en': ('Learn Chinese in your own language', '''Hanora teaches Chinese step by step, in English, Russian and Tajik. Lessons take five minutes.
- 10,896 words, HSK 1 to HSK 7–9, with sound, tones and stroke order
- 89 grammar lessons with typical mistakes
- Twelve full mock exams in the style of the new HSK 3.0, five CSCA practice exams, and games
- China in 220 illustrated stories and guides, each also in easy Chinese'''),
 'ru': ('Китайский на твоём языке', '''Hanora учит китайскому шаг за шагом на русском, таджикском и английском. Урок занимает пять минут.
- 10 896 слов, от HSK 1 до HSK 7–9, со звуком, тонами и порядком черт
- 89 уроков грамматики с типичными ошибками
- Двенадцать полных пробных экзаменов в стиле нового HSK 3.0, пять пробных экзаменов CSCA и игры
- Китай в 220 историях и гидах с картинками, каждая и на простом китайском'''),
 'tg': ('Забони чиниро бо забони худат омӯз', '''Hanora забони чиниро қадам ба қадам бо тоҷикӣ, русӣ ва англисӣ меомӯзонад. Як дарс панҷ дақиқа аст.
- 10 896 калима, аз HSK 1 то HSK 7–9, бо овоз, оҳанг ва тартиби хатҳо
- 89 дарси грамматика бо хатоҳои маъмул
- Дувоздаҳ имтиҳони пурраи озмоишӣ ба тарзи HSK 3.0-и нав, панҷ имтиҳони озмоишии CSCA ва бозиҳо
- Чин дар 220 ҳикоя ва роҳнамои расмдор, ҳар кадом бо чинии содда ҳам''')}
P['privacy'] = {
 'en': ('Privacy policy', f'''Hanora is run by {OWNER}. Contact: {EMAIL}. Last change: {DATE}.
# In short
We keep only what the app needs to save your progress and show rankings. There are no ads, no advertising trackers, and we do not sell your data.
# What we keep
- Account: your email address. If you sign in with Google or Apple, they confirm your email to us, and Google may also send your name and picture address; the app does not use or show them. If you start without an account while online, we create an anonymous guest number instead.
- Profile: username, country, app language and HSK level.
- Learning: words you have learned, results of lessons, games and tests, points and study time.
- Technical: our hosting provider keeps short-term logs with IP addresses for security.
# What stays on your phone
Your saved words, the stories you have read, daily quests, badges, reminder time and appearance setting are not sent to us. Tone Check uses the microphone only while you say a word. The sound is analysed on your phone, then thrown away: it is never saved or sent.
# What other people see
Rankings show your username, country and points. Your email address is never shown.
# Where it is kept
Our database is run by Supabase in {REGION}. Supabase works for us and may use the data only to run the service. Our sign-in emails are sent through Google's Gmail.
# How long we keep it
Until you delete your account. In the app: Me, Delete account. It happens at once and removes your profile and progress. Security copies are removed later, on our provider's usual schedule.
# Your rights
You can see and change your profile in the app, delete everything yourself, or write to us to get a copy of your data.
# Children
Children can learn with Hanora. There is no chat and there are no ads. A child under 13, or under the age set in your country, should ask a parent before creating an account.
# Changes
If this policy changes in an important way, we will say so in the app or on this page.'''),
 'ru': ('Политика конфиденциальности', f'''Владелец Hanora: {OWNER}. Контакт: {EMAIL}. Последнее изменение: {DATE}.
# Коротко
Мы храним только то, что нужно для сохранения прогресса и рейтинга. Рекламы и рекламных трекеров нет, данные мы не продаём.
# Что мы храним
- Аккаунт: адрес эл. почты. При входе через Google или Apple они подтверждают нам вашу почту, а Google может передать также имя и адрес фото; приложение их не использует и не показывает. Если вы начали без аккаунта и есть интернет, вместо этого создаётся анонимный номер гостя.
- Профиль: имя пользователя, страна, язык приложения и уровень HSK.
- Учёба: выученные слова, результаты уроков, игр и тестов, очки и время занятий.
- Технические данные: наш хостинг недолго хранит журналы с IP-адресами для безопасности.
# Что остаётся на телефоне
Сохранённые слова, задания дня, награды, время напоминания и оформление нам не отправляются. «Проверка тонов» включает микрофон, только пока вы говорите слово. Звук анализируется на телефоне и сразу удаляется: он не сохраняется и не отправляется.
# Что видят другие
В рейтинге видны имя пользователя, страна и очки. Адрес почты не показывается никогда.
# Где хранятся данные
Нашу базу данных обслуживает Supabase, расположение: {REGION}. Supabase работает по нашему поручению и использует данные только для работы сервиса. Письма с кодом отправляются через Gmail (Google).
# Как долго
Пока вы не удалите аккаунт. В приложении: Профиль, Удалить аккаунт. Это происходит сразу: удаляются профиль и прогресс. Резервные копии удаляются позже, по обычному графику провайдера.
# Ваши права
Вы можете посмотреть и изменить профиль в приложении, сами всё удалить или написать нам и получить копию своих данных.
# Дети
Дети могут учиться с Hanora. Чата и рекламы нет. Ребёнку до 13 лет (или до возраста, установленного в вашей стране) нужно спросить родителей, прежде чем создавать аккаунт.
# Изменения
О важных изменениях мы сообщим в приложении или на этой странице.'''),
 'tg': ('Сиёсати махфият', f'''Соҳиби Hanora: {OWNER}. Тамос: {EMAIL}. Тағйири охирин: {DATE}.
# Мухтасар
Мо танҳо он чиро нигоҳ медорем, ки барои сабти пешрафт ва рейтинг лозим аст. Реклама ва пайгирии рекламавӣ нест, маълумотро намефурӯшем.
# Чиро нигоҳ медорем
- Ҳисоб: суроғаи почтаи электронӣ. Ҳангоми даромадан бо Google ё Apple онҳо почтаи шуморо ба мо тасдиқ мекунанд ва Google метавонад ному суроғаи аксро ҳам фиристад; барнома онҳоро истифода намебарад ва нишон намедиҳад. Агар бе ҳисоб сар кунед ва интернет бошад, ба ҷои он рақами беноми меҳмон сохта мешавад.
- Профил: номи корбар, кишвар, забони барнома ва сатҳи HSK.
- Омӯзиш: калимаҳои омӯхташуда, натиҷаи дарсҳо, бозиҳо ва санҷишҳо, холҳо ва вақти омӯзиш.
- Маълумоти техникӣ: хостинги мо барои амният сабтҳоро бо суроғаи IP муддати кӯтоҳ нигоҳ медорад.
# Чӣ дар телефон мемонад
Калимаҳои нигоҳдошта, вазифаҳои рӯз, нишонҳо, вақти ёдоварӣ ва намуди барнома ба мо фиристода намешаванд. «Санҷиши оҳанг» микрофонро танҳо ҳангоми гуфтани калима истифода мебарад. Овоз дар телефон таҳлил ва дарҳол нест мешавад: он нигоҳ дошта ва фиристода намешавад.
# Дигарон чиро мебинанд
Дар рейтинг номи корбар, кишвар ва холҳо намоёнанд. Почтаи шумо ҳеҷ гоҳ нишон дода намешавад.
# Дар куҷо нигоҳ дошта мешавад
Пойгоҳи додаҳои моро Supabase идора мекунад, ҷой: {REGION}. Supabase бо супориши мо кор мекунад ва маълумотро танҳо барои кори хизмат истифода мебарад. Мактубҳои рамздор тавассути Gmail (Google) фиристода мешаванд.
# То кай
То он даме ки ҳисобро нест кунед. Дар барнома: Профил, Нест кардани ҳисоб. Ин дарҳол мешавад: профил ва пешрафт нест мешаванд. Нусхаҳои эҳтиётӣ баъдтар, тибқи ҷадвали провайдер нест мешаванд.
# Ҳуқуқҳои шумо
Шумо метавонед профилро дар барнома бинед ва тағйир диҳед, худатон ҳама чизро нест кунед ё ба мо нависед ва нусхаи маълумоти худро гиред.
# Кӯдакон
Кӯдакон бо Hanora омӯхта метавонанд. Чат ва реклама нест. Кӯдаки то 13-сола (ё то синне, ки дар кишвари шумо муқаррар аст) пеш аз кушодани ҳисоб бояд аз волидайн пурсад.
# Тағйирот
Дар бораи тағйироти муҳим мо дар барнома ё дар ин саҳифа хабар медиҳем.''')}
P['delete'] = {
 'en': ('Delete your Hanora account', f'''# In the app (at once)
Open Hanora, then Me, then Delete account, and confirm.
# Without the app
Write to {EMAIL} from the email address of your account, with the subject “Delete my Hanora account”. We delete it within 30 days and send you a reply.
# What is deleted
Email, username, country, progress, points, study time. Security copies are removed later, on our provider's usual schedule.'''),
 'ru': ('Удалить аккаунт Hanora', f'''# В приложении (сразу)
Откройте Hanora, затем Профиль, затем «Удалить аккаунт» и подтвердите.
# Без приложения
Напишите на {EMAIL} с почты вашего аккаунта, тема «Удалить аккаунт Hanora». Мы удалим его в течение 30 дней и ответим вам.
# Что удаляется
Почта, имя пользователя, страна, прогресс, очки, время занятий. Резервные копии удаляются позже, по обычному графику провайдера.'''),
 'tg': ('Нест кардани ҳисоби Hanora', f'''# Дар барнома (дарҳол)
Hanora-ро кушоед, баъд Профил, баъд «Нест кардани ҳисоб» ва тасдиқ кунед.
# Бе барнома
Аз почтаи ҳисоби худ ба {EMAIL} нависед, мавзӯъ «Нест кардани ҳисоби Hanora». Мо онро дар давоми 30 рӯз нест карда, ба шумо ҷавоб медиҳем.
# Чӣ нест мешавад
Почта, номи корбар, кишвар, пешрафт, холҳо, вақти омӯзиш. Нусхаҳои эҳтиётӣ баъдтар, тибқи ҷадвали провайдер нест мешаванд.''')}
P['support'] = {
 'en': ('Help and contact', f'''Write to {EMAIL}. Please say which phone you have.
# There is no sound
Turn up the media volume and check your headphones. If it is still quiet, close the app, open it again, and install the newest version of Hanora.
# My progress is gone
Sign in the same way as before: Google, Apple or the same email. A guest's progress is lost when the app is removed, so create an account.
# Someone is bothering me
If a username in the rankings is offensive, send it to us and we will remove it.
# I found a mistake in a translation
Thank you! Send us the word and your correction.'''),
 'ru': ('Помощь и контакты', f'''Пишите на {EMAIL}. Укажите, пожалуйста, модель телефона.
# Нет звука
Прибавьте громкость мультимедиа и проверьте наушники. Если всё равно тихо, закройте и снова откройте приложение и установите последнюю версию Hanora.
# Пропал прогресс
Войдите тем же способом: Google, Apple или та же почта. Прогресс гостя теряется при удалении приложения, поэтому создайте аккаунт.
# Мне кто-то мешает
Если имя в рейтинге оскорбительное, пришлите его нам, и мы его удалим.
# Я нашёл ошибку в переводе
Спасибо! Пришлите нам слово и свой вариант.'''),
 'tg': ('Кӯмак ва тамос', f'''Ба {EMAIL} нависед. Лутфан модели телефонро гӯед.
# Овоз нест
Овози медиаро баланд кунед ва гӯшмонакро санҷед. Агар боз овоз набошад, барномаро пӯшида аз нав кушоед ва версияи навтарини Hanora-ро насб кунед.
# Пешрафт гум шуд
Бо ҳамон роҳ дароед: Google, Apple ё ҳамон почта. Пешрафти меҳмон ҳангоми нест кардани барнома гум мешавад, бинобар ин ҳисоб кушоед.
# Касе маро безор мекунад
Агар номе дар рейтинг таҳқиромез бошад, онро ба мо фиристед, мо нест мекунем.
# Ман дар тарҷума хато ёфтам
Раҳмат! Калима ва варианти худро ба мо фиристед.''')}
P['confirmed'] = {
 'en': ('Your email is confirmed', 'Go back to Hanora and sign in with your email.'),
 'ru': ('Почта подтверждена', 'Вернитесь в Hanora и войдите по почте.'),
 'tg': ('Почтаи шумо тасдиқ шуд', 'Ба Hanora баргардед ва бо почта дароед.')}
GET = {'en': 'Download on the App Store', 'ru': 'Скачать в App Store', 'tg': 'Аз App Store бор кунед'}
LINKS = {'privacy': {l: P['privacy'][l][0] for l in LANG}, 'delete': {l: P['delete'][l][0] for l in LANG}, 'support': {l: P['support'][l][0] for l in LANG}}
CUB = {'index': 'hi', 'privacy': 'read', 'delete': 'oops', 'support': 'hi', 'confirmed': 'joy'}
CSS = '''@font-face{font-family:Onest;src:url(Onest-500.ttf);font-weight:400 500;font-display:swap}@font-face{font-family:Onest;src:url(Onest-700.ttf);font-weight:700;font-display:swap}@font-face{font-family:Onest;src:url(Onest-900.ttf);font-weight:900;font-display:swap}
:root{--g:#f1f5fd;--s:#fff;--i:#141c3f;--o:#55608a;--l:#d5def4;--b:#2747c7;--on:#fff;--sky:url(land_light.png)}@media(prefers-color-scheme:dark){:root{--g:#0b1130;--s:#161f4c;--i:#eef2ff;--o:#a9b4e0;--l:#2c3875;--b:#7e9bff;--on:#0b1130;--sky:url(land_dark.png)}}
*{box-sizing:border-box}body{margin:0;background:var(--g);color:var(--i);font:500 17px/1.6 Onest,system-ui,sans-serif}
header{background:var(--sky) top right/cover;padding:20px 20px 0}.in{max-width:760px;margin:auto}.top{display:flex;gap:8px;align-items:center;flex-wrap:wrap}.logo{font-weight:900;font-size:22px;margin-right:auto;color:inherit;text-decoration:none}
button{font:700 14px Onest,system-ui;min-height:44px;padding:0 15px;border-radius:30px;border:1.5px solid var(--l);background:var(--s);color:var(--i);cursor:pointer}button[aria-pressed=true]{background:var(--b);color:var(--on);border-color:var(--b)}:focus-visible{outline:3px solid #ffc24b;outline-offset:2px}
@media(max-width:480px){.logo{flex-basis:100%}}.cub{display:block;width:190px;height:190px;margin:26px auto -14px;position:relative}main{background:var(--s);border-radius:28px;padding:34px 30px;margin:0 auto 30px;max-width:760px;border:1.5px solid var(--l);border-bottom-width:6px}.wrap{padding:0 14px}
h1{font-size:clamp(28px,6vw,40px);line-height:1.15;font-weight:900;margin:0 0 14px;text-wrap:balance}h2{font-size:20px;line-height:1.3;margin:28px 0 6px}p{margin:0 0 12px}ul{margin:0 0 12px;padding-left:22px}li{margin:6px 0}a{color:var(--b)}
.get{display:inline-block;margin-top:14px;padding:15px 28px;border-radius:18px;background:var(--b);color:var(--on);font-weight:700;font-size:18px;text-decoration:none}
footer{max-width:760px;margin:0 auto 40px;padding:0 20px;display:flex;gap:20px;flex-wrap:wrap}footer a{padding:10px 0}[hidden]{display:none!important}'''
JS = '''const L=["en","ru","tg"];function show(l){document.documentElement.lang=l;document.querySelectorAll("[data-l]").forEach(e=>e.hidden=e.dataset.l!==l);document.querySelectorAll("button").forEach(b=>b.setAttribute("aria-pressed",b.value===l));document.title=document.querySelector("section:not([hidden]) h1").textContent+" · Hanora";document.querySelectorAll("a[data-p]").forEach(a=>a.href=a.dataset.p+"?lang="+l)}
let q=new URLSearchParams(location.search).get("lang"),n=(navigator.language||"en").slice(0,2);show(L.includes(q)?q:L.includes(n)?n:"en");document.querySelectorAll("button").forEach(b=>b.onclick=()=>show(b.value))'''
def body(t):
    out, ul = '', False
    for l in t.split('\n'):
        x = html.escape(l.lstrip('#- ').strip()).replace(EMAIL, f'<a href="mailto:{EMAIL}">{EMAIL}</a>')
        if l.startswith('- ') != ul: out += '<ul>' if not ul else '</ul>'; ul = not ul
        out += f'<li>{x}</li>' if ul else f'<h2>{x}</h2>' if l.startswith('#') else f'<p>{x}</p>'
    return out + ('</ul>' if ul else '')
def get(page, l): return f'<p><a class="get" href="{APP_STORE}">{GET[l]}</a></p>' if page == 'index' else ''
shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
for f in ['art/land_light.png', 'art/land_dark.png'] + [f'fonts/Onest-{w}.ttf' for w in (500, 700, 900)]: shutil.copy(f'{A}/{f}', OUT)
for f in ['seal.png', 'icon.png']: shutil.copy(f'{H}/art/{f}', OUT)
for page, tr in P.items():
    sec = ''.join(f'<section data-l="{l}" lang="{l}"{"" if l == "en" else " hidden"}><h1>{html.escape(t)}</h1>{body(b)}{get(page, l)}</section>' for l, (t, b) in tr.items())
    foot = ''.join(f'<a data-p="{k}.html" href="{k}.html">' + ''.join(f'<span data-l="{l}"{"" if l == "en" else " hidden"}>{html.escape(n)}</span>' for l, n in v.items()) + '</a>' for k, v in LINKS.items())
    open(f'{OUT}/{page}.html', 'w', encoding='utf8').write(f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Hanora</title><link rel="icon" href="icon.png"><style>{CSS}</style></head><body><header><div class="in top"><a class="logo" data-p="index.html" href="index.html">Hanora</a>' + ''.join(f'<button value="{k}" aria-pressed="{str(k == "en").lower()}">{v}</button>' for k, v in LANG.items()) + f'</div><img class="cub" src="seal.png" alt=""></header><div class="wrap"><main>{sec}</main></div><footer>{foot}</footer><script>{JS}</script></body></html>')
left = [x for x in (EMAIL, OWNER, REGION) if x.isupper() and '-' in x]
print('Pages:', ', '.join(P), '\nSTILL TO FILL IN at the top of site/build.py: ' + ', '.join(left) if left else '\nReady to upload.')
