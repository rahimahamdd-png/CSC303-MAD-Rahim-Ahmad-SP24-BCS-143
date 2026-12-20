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

## Project Structure

```
Lab Assignment 2/
├── lib/
│   └── main.dart        (complete app: Registration, Login, Home, AuthGate)
├── screenshots/         (preview screenshots — replace with real ones)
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
> The app shows a "Supabase Setup Required" screen until you paste
> your own Project URL and anon key in step 5.

## How to Run

If the `android/`, `ios/` etc. platform folders are missing (this
submission contains the Dart code), generate them once:

```bash
cd "Lab Assignment 2"
flutter create .
flutter pub get
flutter run
```

`flutter create .` DOES overwrite `lib/main.dart` (and may regenerate
`pubspec.yaml`). Back up `lib/` and `pubspec.yaml` first, run it, then
restore the backed-up files before `flutter pub get`. After pasting your Supabase keys, stop the app
completely and run it again (hot reload is not enough for the
Supabase initialization).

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

The `screenshots/` folder contains **preview screenshots** that show
how each screen looks. **Replace them with real screenshots from your
own phone/emulator after running the app.** The Supabase backend
screenshot must be from your own Supabase project.

Take these 5 screenshots:

1. **Registration screen** (with fields filled)
2. **Login screen**
3. **Home screen** (showing your email and User ID after login)
4. **Email Confirmation** (the confirmation email in your inbox, or the
   "check your email" success message — skip only if you disabled
   email confirmation, and mention that in your report)
5. **Supabase Auth table** (Supabase Dashboard -> Authentication ->
   Users, showing your registered email)

## Viva Points

- Supabase Authentication stores users securely; passwords are hashed
  by Supabase, never stored in the app.
- `signUp()` registers a user, `signInWithPassword()` logs in,
  `signOut()` logs out.
- `currentSession` checks the saved session on startup;
  `onAuthStateChange` listens for login/logout events and switches
  screens automatically.
- The anon key is safe to use in a client app because access is
  controlled by Supabase Auth and Row Level Security; the
  `service_role` key bypasses security and must never be shared.
