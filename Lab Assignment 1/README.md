# Lab Assignment 1 — SQLite CRUD App (CSC303)

**Student:** Rahim Ahmad
**Roll Number:** SP24-BCS-143
**Class:** BSCS Semester 6th, Section A
**University:** COMSATS University Vehari Campus
**Subject:** CSC303 Mobile Application Development
**GitHub upload folder name:** `Lab Assignment 1`

A Flutter app that performs full CRUD (Create, Read, Update, Delete)
operations on records containing an **image, name, email and age**.
Records are stored locally in an **SQLite database**, so the data
remains saved even after the app is closed.

## Features

- **Add Record** — insert a new record with image (gallery or camera),
  name, email and age
- **View Records** — clean card list with photo, name, email and age
- **Edit / Update** — edit button opens the form pre-filled; the
  **Update Record** button saves changes in SQLite
- **Delete** — delete button with a confirmation dialog
- **Search** records by name or email
- **Form validation** — required name, valid email format, age 1–120
- **Empty state** screen when no records exist
- Improved modern UI (Material 3, teal/blue theme, gradient header,
  rounded cards) beyond the sample app

## Database Schema (SQLite — `records.db`)

Table: `records`

| Column      | Type    | Description                          |
|-------------|---------|--------------------------------------|
| `id`        | INTEGER | Primary key, auto-increment          |
| `name`      | TEXT    | Full name (NOT NULL)                 |
| `email`     | TEXT    | Email address (NOT NULL)             |
| `age`       | INTEGER | Age in years (NOT NULL)              |
| `imagePath` | TEXT    | Local file path of the picked image  |

## Project Structure

```
Lab Assignment 1/
├── lib/
│   ├── main.dart            # UI screens (list, add/edit form)
│   ├── database_helper.dart # SQLite CRUD operations
│   └── models.dart          # PersonRecord model
├── pubspec.yaml
├── screenshots/
└── README.md
```

## How to Run

If the Android/iOS platform folders are missing, generate them first
(this keeps `lib/` and `pubspec.yaml` as they are):

```bash
cd "Lab Assignment 1"
flutter create .
flutter pub get
flutter run
```

Then test on an Android emulator or a physical device: add a record,
close the app, reopen it — the record is still there because it is
stored in SQLite.

> Note: if `flutter create .` overwrites `lib/main.dart`, restore it
> from this folder's copy before running.

## Screenshots

The `screenshots/` folder contains preview screenshots of the app
screens (records list, add record, edit/update, delete confirmation).
These are previews — after running the app on your emulator/device,
replace them with real device screenshots showing Add, Update and
Delete operations before uploading to GitHub.

## Viva Points

1. **SQLite** is a local, offline relational database; `sqflite`
   package is used to access it from Flutter.
2. `DatabaseHelper` is a singleton class that opens/creates the
   database and provides insert, query, update and delete methods.
3. The image itself is not stored in the database — only its **file
   path** is stored, and the image is loaded with `Image.file`.
4. `image_picker` is used to pick an image from gallery or camera.
5. Form validation uses `Form` + `TextFormField` validators; the list
   refreshes after every add/update/delete so UI and database stay in
   sync.
