# Assignment 4 — Student Record Management System (SQLite + Supabase Sync)

**Student:** Rahim Ahmad
**Roll Number:** SP24-BCS-143
**Program:** BSCS Semester 6th, Section A
**University:** COMSATS University Vehari Campus
**Course:** CSC303 Mobile Application Development

## Features

- **Add** student records: Name, Roll Number, Registration Number,
  Contact, Department, Semester (dropdown 1st–8th)
- **View** all records in a clean, responsive list
- **Search** by name, roll number, registration number or department
- **Update** any record (tap a record to edit it)
- **Delete** any record (long-press a record, or use the delete icon
  on the Edit screen) with a confirmation dialog
- **Local SQLite database first** — the app is fully functional
  offline; every change is saved on the device immediately
- **Cloud integration with Supabase** (table name: `students`)
- **Automatic foreground sync (upload only)** while the app is open and internet is available:
  - sync runs on app start
  - `connectivity_plus` listener syncs again when internet returns
  - manual **Sync** button (app bar and sync status card)
- **Sync status** per record (Pending / Syncing / Synced / Failed chip
  on every record) and overall (sync status card with pending/failed
  counts)
- **No data loss, no duplication:**
  - every record gets a device-generated **UUID** primary key
  - uploads use Supabase **upsert**, so re-syncing updates the same
    cloud row instead of creating duplicates
  - `updated_at` timestamp records the last change
  - deletes use a **soft-delete flag** (`is_deleted`) until the delete
    reaches Supabase, then the local row is removed
  - a record is marked Synced only after Supabase accepts it; failed
    records stay on the device and retry automatically
- **Validation:** all fields required, contact number must contain
  10–15 digits
- **Local / offline mode banner:** while the Supabase placeholders are
  unchanged, a yellow banner at the top of the list says records save in
  SQLite on this device and stay **Pending** until keys are pasted —
  sync status is never shown as Synced before data reaches Supabase

## Project Structure

```
Assignment 4/
├── lib/
│   ├── main.dart             (UI: list, search, add/edit form, sync card)
│   ├── database_helper.dart  (Student model + local SQLite database)
│   └── sync_service.dart     (connectivity listener + Supabase upsert sync)
├── android/                  (Android platform folder, INTERNET permission
│                              set, app label "Student Records")
├── test/capture_test.dart    (golden screenshot captures; uses the
│                              test-only sqflite_common_ffi package)
├── screenshots/              (real captures of the app UI, local mode)
├── pubspec.yaml
└── README.md
```

## Supabase Setup (do this first)

1. Go to https://supabase.com and sign in (free account is enough).
2. Click **New project**, name it (for example `mad-assignment-4`),
   set a database password, choose a region, click
   **Create new project**, and wait for setup to finish.
   (You may reuse the same Supabase project as Lab Assignment 2.)
3. Create the `students` table: open **SQL Editor** in the left
   sidebar, click **New query**, paste the SQL below and click **Run**:

   ```sql
   create table public.students (
     id uuid primary key,
     name text not null,
     roll_number text not null,
     registration_number text not null,
     contact text not null,
     department text not null,
     semester text not null,
     is_deleted boolean not null default false,
     updated_at timestamptz not null default now()
   );

   -- Lab demo only: allow the app (anon key) to read/write this table.
   -- For a real production app, use authenticated users and stricter policies.
   alter table public.students enable row level security;

   create policy "Allow anon full access for lab demo"
     on public.students
     for all
     to anon
     using (true)
     with check (true);
   ```

4. Open **Settings -> API** and copy:
   - **Project URL**
   - **anon public** key
5. Open `lib/main.dart`. At the very top you will see:

   ```dart
   const String supabaseUrl = 'YOUR_SUPABASE_URL';
   const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
   ```

   Replace both placeholders with your own values.
   **Never put the `service_role` key in the app.**
6. Stop the app completely and run it again. The yellow local-mode
   banner disappears, the sync status card changes from "Keys not added
   yet" to Synced/Pending, and records you add will appear in Supabase
   under **Table Editor -> students**.

> Important: no real Supabase keys are included in this project.
> Until you paste your own keys, the app still works fully offline
> with SQLite and every record simply stays **Pending**.

## How Sync Works (sync flow)

> Honest scope: sync is **upload-only** (device → Supabase) and runs in the
> **foreground** while the app is open (on start, on reconnect, or via the
> Sync button). It does not download other devices' records and does not run
> after the app is closed. Records left in `Syncing` if the app is killed
> mid-sync are retried on the next sync.


1. Add / edit / delete → the change is written to **SQLite first**
   with `sync_status = 'pending'` and a fresh `updated_at`.
   The UI updates instantly, with or without internet.
2. The sync service checks connectivity (`connectivity_plus`).
   - **Offline:** records stay Pending; nothing is lost.
   - **Online:** each pending record is marked Syncing and sent to
     Supabase with `upsert` (insert-or-update by UUID).
3. Supabase accepts the row → record becomes **Synced**.
   A soft-deleted record is then removed from the local database.
4. Any error → record becomes **Failed**, stays safely on the device,
   and is retried on the next automatic or manual sync.
5. Sync triggers: **app start**, **internet reconnecting**
   (connectivity listener), **after saving a record**, and the
   manual **Sync button**.

Because the UUID never changes and upsert is idempotent, syncing the
same record many times can never create duplicate cloud rows.

## How to Run

The `android/` platform folder **is included** (INTERNET permission
already set).

```bash
cd "Assignment 4"
flutter pub get
flutter run          # local/offline mode works immediately, no keys needed
```

After pasting your Supabase keys, stop the app completely and run it
again so cloud sync starts.

Test flow for the demo/viva:

1. Turn **off** Wi-Fi/mobile data. Add 2–3 students — they save
   instantly with orange **Pending** chips.
2. Search, edit one record, delete one record — everything works
   offline.
3. Turn internet **on** — records sync automatically while the app is open and chips turn
   green **Synced** (or tap the Sync button).
4. Open Supabase **Table Editor -> students** and show the same
   records in the cloud, including `is_deleted = true` for the
   deleted one.
5. Add another student while online — it syncs right away.

## Screenshots Needed for Submission

The `screenshots/` folder contains **real captures of the actual app
UI**, rendered by golden tests (`test/capture_test.dart`, phone size
390×844) against a real SQLite database seeded by the test with sample
records (the app itself starts empty), in local/offline mode:
`01-student-list-local-mode`, `02-add-student-form`,
`03-search-student`, `04-offline-pending-sync`, `05-edit-student`,
`06-delete-confirmation`. Regenerate with
`flutter test --update-goldens`.

**Still needed from you after pasting your own Supabase keys** (cannot
be captured without your account, deliberately not faked):

1. **Synced records** (green Synced chips, internet on)
2. **Supabase `students` table** (Table Editor showing synced rows)
3. Fresh phone/emulator screenshots for the final submission

## Viva Points

- **Offline-first:** SQLite is the source of truth on the device;
  Supabase is the cloud copy. The app never blocks on the network.
- **UUID primary keys** let the device create records offline without
  ID collisions with the server.
- **Upsert** = insert if the UUID is new, update if it already
  exists — this is what prevents duplicates during re-sync.
- **Soft delete** (`is_deleted`) makes sure a delete made offline is
  not forgotten; it syncs like any other change.
- **connectivity_plus** notifies the app when internet returns, which
  triggers automatic sync while the app is open; the manual Sync button covers
  the case where the user wants to force it.
- `updated_at` supports last-write-wins if the same record is edited
  in two places.
- The anon key plus a Row Level Security policy controls what the app
  may do; the demo policy above is intentionally open for the lab and
  would be tightened (authenticated users only) in production.
