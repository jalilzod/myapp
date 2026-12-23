# Sign-in setup

The app asks Supabase which logins are switched on, so the Google and Apple buttons work as soon as you finish a part.
While testing (`flutter run`) both buttons are always visible. The released app shows only the ones that work.
`YOUR-PROJECT` is the first part of the SUPABASE_URL in `config.json`.

## 1. Email code (needed)
New free Supabase projects cannot change the email text until they have their own email sender. So the order matters.
1. **App password:** sign in to Google as hanora.app@gmail.com. Turn on 2-Step Verification (myaccount.google.com/security),
   then open myaccount.google.com/apppasswords, make one named `Supabase` and copy it.
2. **Sender:** Supabase > Authentication > Emails > SMTP Settings > enable custom SMTP:
   sender email `hanora.app@gmail.com`, name `Hanora`, host `smtp.gmail.com`, port `465`, username `hanora.app@gmail.com`,
   password: the app password without spaces.
3. **Text:** Authentication > Emails > Templates: open **Confirm sign up** and **Magic link or OTP**. In both:
   subject `Hanora: {{ .Token }}`, and replace the whole body with `supabase/email_code.html`.
4. Authentication > Sign In / Providers: **Email** on, **Anonymous sign-ins** on.
5. SQL Editor: run `supabase/migrations/0003_guest_to_account.sql` if you have not yet.

A free Gmail account can send about 500 emails a day. When you have your own domain, change to a service such as Resend or Brevo.
Changing the Google password cancels the app password: make a new one then.

## 2. Google (free)
1. Supabase > Authentication > URL Configuration > Redirect URLs > add `com.hanora.app://login-callback`
2. console.cloud.google.com > new project `Hanora` > **Google Auth Platform**: app name Hanora, support email, Audience **External**.
3. Audience > **Publish app**.
4. Clients > Create client > **Web application** (also for Android and iPhone, because the login opens in the browser).
   Authorized redirect URI: `https://YOUR-PROJECT.supabase.co/auth/v1/callback`
5. Supabase > Authentication > Sign In / Providers > **Google**: switch it on, paste Client ID and Client Secret, save.

The Google page does not open in mainland China without a VPN. The email code is the way in for people there.

## 3. Apple (paid Apple Developer account)
Apple wants this button (or an equal private one) in iPhone apps that offer Google sign-in.
1. developer.apple.com > Certificates, Identifiers & Profiles > Identifiers > **App IDs**: your bundle ID
   (for example `com.hanora.hanora`), tick **Sign in with Apple**.
2. Identifiers > + > **Services IDs**: `com.hanora.web`. Open it, tick Sign in with Apple > Configure:
   primary App ID: Hanora, domain `YOUR-PROJECT.supabase.co`, return URL `https://YOUR-PROJECT.supabase.co/auth/v1/callback`
3. Keys > + > name `Hanora`, tick Sign in with Apple > Configure > your App ID > Register. Download the `.p8` file (only possible once).
4. Make the secret from the `.p8` with the tool on supabase.com/docs/guides/auth/social-login/auth-apple
   (it asks for Team ID, Services ID and Key ID). **It works for 6 months:** put a reminder in your calendar after 5.
5. Supabase > Authentication > Sign In / Providers > **Apple**: switch it on. Client IDs, in this order:
   `com.hanora.web,com.hanora.hanora`   Secret: from step 4.
6. Only for iPhone: Xcode > Runner > Signing & Capabilities > **+ Capability** > Sign in with Apple.

### Cancelling the Apple login (needed before the App Store release)
When someone deletes the account, Hanora asks Apple to cancel the login. For this:
1. developer.apple.com > Keys > **+** > name "Hanora", tick **Sign in with Apple** > Configure: choose your App ID >
   Register. Download the `.p8` file. Apple lets you download it only once, so keep it safe and out of GitHub.
2. Supabase > Edge Functions > deploy a new function in the editor, named exactly `revoke-apple`, and paste
   `supabase/functions/revoke-apple/index.ts`.
3. Supabase > Edge Functions > Secrets, add four:
   `APPLE_TEAM_ID` (developer.apple.com > Membership), `APPLE_KEY_ID` (shown next to the key),
   `APPLE_BUNDLE_ID` (your App ID from step 1), `APPLE_PRIVATE_KEY` (open the `.p8` file as text, paste everything).
4. Test it with an Apple login on an iPhone: Me > Delete account. Then look in iPhone Settings > your name >
   Sign in with Apple: Hanora should be gone.

## 4. If something does not work
- Still a link in the email: the template was not saved, or only one of the two was changed.
- No email: Supabase > Logs > Auth shows the reason. Usually it is the app password.
- `redirect_uri_mismatch`: the address in Google is not exactly the Supabase callback.
- The browser stays open after the login: the Redirect URL of part 2 step 1 is missing, or `dart run tool/setup.dart` was not run.

## For the store reviewers
They cannot read your email codes. Supabase > Authentication > Users > Add user: make one with email and password and
tick *Auto confirm*. In the app they choose "I have a password".
