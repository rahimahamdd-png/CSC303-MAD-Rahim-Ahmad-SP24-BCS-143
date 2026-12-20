# Quiz 2 — Doctor App (CSC303)

**Student:** Rahim Ahmad
**Roll Number:** SP24-BCS-143
**Class:** BSCS Semester 6th, Section A
**University:** COMSATS University Vehari Campus
**Subject:** CSC303 Mobile Application Development
**GitHub upload folder name:** `Quiz 2`

A Flutter **Doctor App** for managing patient records efficiently,
with a clean, modern, doctor-friendly interface in an attractive
medical cyan/blue theme. All data is stored **offline in SQLite**.

## Features

- **Patient Management (CRUD)** — add, view, edit and delete patients
  (name, age, gender, phone, disease/condition, notes,
  appointment date)
- **Local Database** — SQLite (`sqflite`) offline storage; records
  persist after the app is closed
- **File Management** — attach a patient document (PDF/any file via
  `file_picker`) or image (gallery via `image_picker`); the file path
  is stored in SQLite and attached images are viewable in the app
- **Dashboard** — total patients and today's appointments counts
- **Search** patients by name, phone or disease
- **Patient detail screen** with all information and attachment
- **Form validation** — required fields, age 0–120, valid phone number
- **Delete confirmation** dialog and empty-state screen
- Modern UI: Material 3, gradient header, rounded cards, today's
  appointments highlighted in green

## Database Schema (SQLite — `doctor_app.db`)

Table: `patients`

| Column            | Type    | Description                              |
|-------------------|---------|------------------------------------------|
| `id`              | INTEGER | Primary key, auto-increment              |
| `name`            | TEXT    | Patient name (NOT NULL)                  |
| `age`             | INTEGER | Age in years (NOT NULL)                  |
| `gender`          | TEXT    | Male / Female / Other (NOT NULL)         |
| `phone`           | TEXT    | Phone number (NOT NULL)                  |
| `disease`         | TEXT    | Disease / condition (NOT NULL)           |
| `notes`           | TEXT    | Doctor notes (optional)                  |
| `appointmentDate` | TEXT    | Appointment date `yyyy-MM-dd` (NOT NULL) |
| `attachmentPath`  | TEXT    | Local path of attached document/image    |
| `attachmentName`  | TEXT    | Original file name for display           |

## Project Structure

```
Quiz 2/
├── android/                 # Android platform folder (app label:
│                            #   "Quiz 2 - Doctor App")
├── lib/
│   ├── main.dart            # UI screens (dashboard/list, detail, form)
│   ├── database_helper.dart # SQLite CRUD + dashboard counts
│   └── models.dart          # Patient model
├── test/
│   ├── capture_test.dart    # Golden test that captures the screenshots
│   └── sample_report.png    # Sample attachment image used in captures
├── pubspec.yaml
├── screenshots/
└── README.md
```

## How to Run

The `android/` platform folder is included, so the project runs
directly:

```bash
cd "Quiz 2"
flutter pub get
flutter run
```

Then test on an Android emulator or a physical device: add a patient,
attach a document/image, close the app, reopen it — the patient and
attachment are still there: the file is copied into app documents storage (`path_provider`) and its stored path is kept in SQLite. Tap an attachment on the patient detail screen to open it (`open_filex`); images also show a preview.


## Screenshots

The `screenshots/` folder contains **real screenshots** of the
actual app UI (dashboard/patient list, add patient, patient detail
with attachment, edit patient, delete confirmation), captured at
phone size (390x844) by the golden test in `test/capture_test.dart`.
The dashboard capture uses real SQLite data (sample patients seeded
through `DatabaseHelper`; `sqflite_common_ffi` is a dev-only
dependency used so SQLite also works in tests). Regenerate them
with:

```bash
flutter test --update-goldens test/capture_test.dart
```

Note: the captures show appointment dates relative to the capture
day, so re-running the golden test on a later date will show date
differences until the screenshots are regenerated.

## Viva Points

1. **SQLite** gives offline storage; the doctor can use the app
   without internet and data persists after closing the app.
2. `DatabaseHelper` (singleton) creates the `patients` table and
   provides insert, query (with search), update, delete and
   `COUNT(*)` dashboard queries.
3. **File management:** `file_picker` attaches any document and
   `image_picker` attaches images; only the file **path and name**
   are stored in SQLite, and images are displayed with `Image.file`.
4. Appointment date is stored as `yyyy-MM-dd` text, which makes
   sorting and "today's appointments" filtering easy with SQL.
5. The UI uses Material 3 with a medical color theme, form
   validation, search, and delete-confirmation dialogs for a clean,
   doctor-friendly experience.
