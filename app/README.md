# Hanora 汉

Learn Chinese in English, Russian and Tajik. Flutter app + Supabase backend. Version 0.1.

## Start it (about 6 steps)

1. **Supabase:** create a **new** project (do not use the YAS Go one). In SQL Editor run
   `supabase/migrations/0001_hanora.sql`, then `supabase/seed.sql`.
2. **Supabase > Authentication:** turn on *Anonymous sign-ins*. While testing, turn off *Confirm email*.
3. Copy `app/config.example.json` to `app/config.json` and put in your project URL and anon (publishable) key.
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

Everything is plain text in `content/`: `words1.txt`, `words2.txt`, `grammar.txt`, `china.txt`, `ui.txt`.
After a change:

    pip install pypinyin
    python tools/build_content.py        # updates the app and seed.sql

**More words:** make `words3.txt` in the same format (`#topic`, words, `>sentences`).

**Update phones without a new release:** `python tools/build_content.py 2` (then 3, 4 …) and run the new `seed.sql`.

**New language:** in `ui.txt` add for example `@uz|Oʻzbekcha`, then add one more `|translation` to each line of
all files. In `grammar.txt` and `china.txt` also add a line that starts with the first letter of the code (`U:`).
Two languages with the same first letter need a small change in `blocks()`.
The script names every line that still lacks a translation. The app shows the new language by itself.

**Photos:** upload `<id>.jpg` to the Storage bucket `china`. The id is the second field in `china.txt`
(`beijing.jpg`, `cha.jpg`, `gongli.jpg`). Until then the app draws the name with its tones.
Use only photos you may use commercially, above all for living people.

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
Database tests: `supabase/tests/run.sh`, on a local Postgres only.
