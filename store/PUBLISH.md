# Publishing Hanora: checklist

Store forms change. When a question looks different from this list, answer what is true for the app today.

## 1. Fill in and upload the website
1. The four lines at the top of `site/build.py` are filled in. Change them there if something changes.
2. Run `python site/build.py` and upload the folder `site/public` to Cloudflare Pages.
3. Put the address into `app/config.json` as `SITE_URL`, without a slash at the end.
4. Supabase > Authentication > URL Configuration > Site URL: `https://YOUR-SITE/confirmed.html`
5. Send a test email to hanora.app@gmail.com and check it every few days: deletion requests arrive there.

## 2. Supabase before real users
- Finish `SIGN_IN.md`: own SMTP sender, Google, Apple, and the Apple login cancellation.
- Turn on CAPTCHA protection for sign-ups if fake accounts appear.
- Check the `reports` table at least once a week.
- Make a backup plan: Project Settings > Database > Backups.

## 3. Privacy forms (same answers for Google "Data safety" and Apple "App Privacy")

| Data | Collected | Why | Linked to the user |
|---|---|---|---|
| Email address | Yes (accounts only) | Account | Yes |
| Name, picture address | Only with Google sign-in | Sent by Google, not used | Yes |
| User ID, username | Yes | Account, rankings | Yes |
| Country chosen by the user | Yes | Rankings | Yes |
| App activity: progress, scores, study time | Yes | App function | Yes |
| Precise location, contacts, photos, payments | No | | |
| Voice (Tone Check) | No: used on the phone only, never sent or saved | | |

- Shared with other companies: No (Supabase only works for you). Ads: No. Tracking: No.
- Encrypted in transit: Yes. Users can delete their data: Yes.
- Google account deletion link: `https://YOUR-SITE/delete.html`
- Privacy policy link: `https://YOUR-SITE/privacy.html`   Support link: `https://YOUR-SITE/support.html`

## 4. Age rating
- Users can interact: only usernames in the rankings. No friends, chat, shared photos or location in this version.
- Sex, drugs, gambling: No. (HSK words include beer, wine and cigarette as plain vocabulary.)
- Google target age: choose 13 and over. Choosing younger children brings the stricter Families rules.

## 5. Test account for the reviewers
Make an account with a password in Supabase (see the end of `SIGN_IN.md`), finish a few lessons with it, and write the
email and password into *App Review Information* (Apple) and *App access* (Google). Add this note:

> To sign in, tap Sign in, then "I have a password".
> Lessons work without an account; an account is needed for the rankings. Account deletion: Me > Delete account.

## 6. Icon and screenshots
- Icon in the app: `flutter pub get`, then `dart run flutter_launcher_icons` (after `flutter create` too).
- Screenshots of the real app, English and Russian: `flutter test test/store_shots.dart`. They appear in `store/shots`:
  `iphone_large` 1320 x 2868, `iphone_medium` 1206 x 2622, `android` 1080 x 1920. Look at every picture before you upload it.
- Google Play also needs `store/play_icon_512.png` and `store/play_feature_1024x500.png`.
- The first release is for iPhone only, so no iPad pictures are needed (`tool/setup.dart` sets this).

## Countries
Do not select China mainland in App Store Connect for the first release: it needs an ICP filing number and extra papers.
Google Play does not work in mainland China.

## Release build for Google Play
1. Make the upload key once (see the message or Flutter's "Build and release an Android app"). Keep the file and its passwords in two safe places.
2. `android/key.properties`: storeFile, storePassword, keyAlias=upload, keyPassword. Never put it on GitHub.
3. `dart run tool/setup.dart`, then `flutter build appbundle --release --dart-define-from-file=config.json`
4. Upload `build/app/outputs/bundle/release/app-release.aab`. For every new upload raise the number after + in `pubspec.yaml`.
