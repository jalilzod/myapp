# Hanora 汉

Learn Chinese in English, Russian and Tajik. Flutter app + Supabase backend. Version 1.0.

## Start it (about 6 steps)

1. **Supabase:** create a **new** project (do not use the YAS Go one). In SQL Editor run
   `supabase/migrations/0001_hanora.sql`, `supabase/migrations/0002_partners.sql`, `supabase/migrations/0003_guest_to_account.sql`, then `supabase/seed.sql`.
2. **Supabase > Authentication:** follow `SIGN_IN.md`.
3. Copy `app/config.example.json` to `app/config.json` and put in your project URL and anon (publishable) key.
   `SITE_URL` can wait until the website is online.
   Never put the `service_role` key in the app.
4. In the `app` folder:

       flutter create . --org com.hanora --project-name hanora --platforms android,ios
       dart run tool/setup.dart
       flutter pub get

5. Check it: `flutter analyze` and `flutter test`
6. Run it: `flutter run --dart-define-from-file=config.json`

Without `config.json` the app still runs, only without accounts and rankings.
Use the same `--dart-define-from-file=config.json` for release builds.

## Change the content

Everything is plain text in `content/`: `words1.txt` to `words6.txt`, `grammar.txt`, `china.txt`, `stories.txt`, `ui.txt`.
After a change:

    pip install pypinyin jieba
    python tools/build_content.py        # updates the app and seed.sql

**More sentences:** add them to `sentences.txt` under the topic id. In `grammar.txt` a line `!wrong|right` shows a typical mistake.

**More words:** make `words7.txt` in the same format (`#topic`, words, `>sentences`).

**Update phones without a new release:** `python tools/build_content.py 2` (then 3, 4 …) and run the new `seed.sql`.

**Mock exams:** plain text in `content/exams/hsk1.txt` to `hsk6.txt`; the format is explained at the top of
`tools/build_exams.py`. Run `python tools/build_exams.py` after a change. Pictures are in `app/assets/exam`.

**New language:** in `ui.txt` add for example `@uz|Oʻzbekcha`, then add one more `|translation` to each line of
all files. In `grammar.txt` and `china.txt` also add a line that starts with the first letter of the code (`U:`).
Two languages with the same first letter need a small change in `blocks()`.
The script names every line that still lacks a translation. The app shows the new language by itself.

**Photos:** upload `<id>.jpg` to the Storage bucket `china`. The id is the second field in `china.txt`
(`beijing.jpg`, `cha.jpg`, `gongli.jpg`). Until then the app draws the name with its tones.
Use only photos you may use commercially, above all for living people.

## Website and stores

Website: `site/build.py`. Store texts: `store/LISTING.md`. Step by step: `store/PUBLISH.md`.

## Stories about China

`china.txt` has the short openings, `stories.txt` the longer text, new stories, facts (`e: r: t:`) and the Chinese version (`Z:`).
`//` starts a new paragraph. Every story needs a picture: `python design/stories.py <id>`.

## Friends and challenges

Switched off in version 1.0. Add `"FRIENDS": "true"` to `config.json` to bring them back, and put them back into the
privacy policy and store forms first.


Finding people is off until a user turns it on. There is no chat. Look at the `reports` table in Supabase
regularly: someone reported by 5 people is hidden from search by itself. To bring a person back, set `hidden` to
false in `profiles`.

## Look

All artwork is drawn by `design/art.py`, `design/kit.py` and `design/stories.py` (`pip install cairosvg pillow`), so any colour or shape can be changed there.
`design/fonts.py` cuts the fonts down to the characters in use. Run it after adding new words, with the folder that
holds `t_onest.ttf` (github.com/google/fonts, ofl/onest), `mashan.ttf` (ofl/mashanzheng) and `wenkai.ttf`
(github.com/lxgw/LxgwWenKai, Medium): `python design/fonts.py FOLDER`. A character missing from the font is still
shown, only in the phone's own font.
App icon: `dart run flutter_launcher_icons`

## How points work

| Ranking | Earned by |
|---|---|
| Vocabulary | lessons, and each word remembered when it is due |
| Grammar | grammar practice |
| Games | games |
| Tests | HSK practice tests |
| Study time | real minutes in the app, by the server clock |

2 points per correct answer, +5 for a perfect round, 3 per remembered word, at most 1000 per kind per day from rounds.
The server calculates points, but it trusts the number of correct answers the app reports. The limits keep cheating
small. Before giving prizes, move answer checking to the server.

## Sources

Word lists: complete-hsk-vocabulary (MIT), HSK syllabus of November 2025. Strokes: Hanzi Writer data
(Arphic Public License, included in `app/assets/content`).
Fonts: Onest, Ma Shan Zheng and a cut-down LXGW WenKai (renamed Hanora Kai), SIL Open Font License, in `app/assets/fonts`.
Database tests: `supabase/tests/run.sh`, on a local Postgres only.
