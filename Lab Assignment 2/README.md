# Lab Assignment 2 — Registration & Login System (Supabase Authentication)

**Student:** Rahim Ahmad
**Roll Number:** SP24-BCS-143
**Program:** BSCS Semester 6th, Section A
**University:** COMSATS University Vehari Campus
**Course:** CSC303 Mobile Application Development

## Features

- Registration screen: Email, Password, Confirm Password
- Login screen: Email, Password
- Home screen: shows the logged-in user's **email** and **User ID**
- Full validation:
  - Empty fields are rejected
  - Invalid email format is rejected
  - Weak password (less than 6 characters) is rejected
  - Confirm password must match the password
- Success and error messages (SnackBars) for registration, login and logout
- Logout button on the Home screen
- Session check on app start using `currentSession` and `onAuthStateChange`:
  if the user is already logged in, the app opens the Home screen directly
- Show/hide password eye icons and loading indicators
- **Demo mode (before keys are added):** while the Supabase placeholders
  are unchanged, register / login / home / logout work **locally on the
  device** (`SharedPreferences`), with a yellow "Demo mode — add Supabase
  keys" banner on every screen. Demo accounts have no server, no email
  confirmation, and passwords are stored as plain text on the device —
  never use a real password in demo mode. Paste real keys (below) and
  the same screens use real Supabase Authentication, unchanged.

## Project Structure

```
Lab Assignment 2/
├── lib/
│   └── main.dart        (complete app: Registration, Login, Home, AuthGate,
│                         plus local demo auth used until keys are added)
├── android/             (Android platform folder, INTERNET permission set,
│                         app label "Registration & Login")
├── test/capture_test.dart (golden screenshot captures + demo-auth flow test)
├── screenshots/         (real captures of the app UI in demo mode)
├── pubspec.yaml
└── README.md
```

## Supabase Setup (do this first)

1. Go to https://supabase.com and sign in (free account is enough).
2. Click **New project**, give it a name (for example `mad-lab-assignment-2`),
   set a database password, choose a region, and click **Create new project**.
   Wait until the project finishes setting up.
3. In the left sidebar open **Settings -> API**.
4. Copy two values:
   - **Project URL**
   - **anon public** key (under Project API keys)
5. Open `lib/main.dart`. At the very top you will see:

   ```dart
   const String supabaseUrl = 'YOUR_SUPABASE_URL';
   const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
   ```

   Replace `YOUR_SUPABASE_URL` with your Project URL and
   `YOUR_SUPABASE_ANON_KEY` with your anon public key.
   **Use only the anon public key in the app. Never put the
   `service_role` key in a mobile app.**
6. Enable email authentication: in the Supabase dashboard open
   **Authentication -> Providers** and make sure **Email** is enabled
   (it is enabled by default).
7. Optional, for an easy lab demo: open
   **Authentication -> Providers -> Email** and turn **OFF**
   "Confirm email". Then a newly registered user can log in immediately
   without clicking a confirmation link in their inbox.
   If you keep confirmation ON, the app will tell the user to confirm
   the email first — that is also correct behaviour and gives you the
   Email Confirmation screenshot.
8. To see registered users, open **Authentication -> Users** in the
   Supabase dashboard. Every registered email appears there with its
   User ID — the same ID the Home screen shows.

> Important: no real Supabase keys are included in this project.
> Until you paste your own Project URL and anon key in step 5, the app
> runs in labelled **demo mode** with local on-device accounts only.

## How to Run

The `android/` platform folder **is included** (INTERNET permission
already set).

```bash
cd "Lab Assignment 2"
flutter pub get
flutter run          # demo mode works immediately, no keys needed
```

After pasting your Supabase keys, stop the app completely and run it
again (hot reload is not enough for the Supabase initialization). The
demo banner disappears and real Supabase Auth takes over.

Test flow:

1. Tap **New user? Create an account**, register with a real email and
   a password of at least 6 characters.
2. If email confirmation is ON, open your inbox and click the
   confirmation link, then log in.
3. The Home screen shows your email and User ID.
4. Tap **Logout**, then log in again with the same email/password.
5. Close and reopen the app while logged in — it should open the
   Home screen directly (session check).

## Screenshots Needed for Submission

The `screenshots/` folder contains **real captures of the actual app
UI**, rendered by golden tests (`test/capture_test.dart`, phone size
390×844) in demo mode, so the demo banner is visible:
`01-registration-screen`, `02-login-screen`, `03-home-screen`
(demo user `demo-user-001`), `04-demo-mode-note` (the honest
"no confirmation email in demo mode" dialog) and
`05-validation-errors`. Regenerate with `flutter test --update-goldens`.

**Still needed from you after pasting your own Supabase keys** (these
cannot be captured without your account and are deliberately not faked):

1. **Email Confirmation** — the confirmation email in your inbox, or the
   "check your email" message (skip only if you disabled email
   confirmation, and mention that in your report)
2. **Supabase Auth table** — Supabase Dashboard -> Authentication ->
   Users, showing your registered email
3. Fresh phone/emulator screenshots of Registration / Login / Home
   showing your real email and Supabase User ID

## Viva Points

- Supabase Authentication stores users securely; passwords are hashed
  by Supabase, never stored in the app.
- `signUp()` registers a user, `signInWithPassword()` logs in,
  `signOut()` logs out.
- `currentSession` checks the saved session on startup;
  `onAuthStateChange` listens for login/logout events and switches
  screens automatically.
- Demo mode vs real mode: demo accounts live only in
  `SharedPreferences` on the device (plain-text password, demo-only);
  Supabase Auth hashes passwords server-side. The switch is automatic:
  placeholder keys = demo, real keys = Supabase.
- The anon key is safe to use in a client app because access is
  controlled by Supabase Auth and Row Level Security; the
  `service_role` key bypasses security and must never be shared.
