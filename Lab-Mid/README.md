# Comprehensive PDF Reader & Utility Application

**CSC303 Mobile Application Development — Lab Mid (100 Marks)**

| | |
|---|---|
| **Student** | Rahim Ahmad |
| **Roll Number** | SP24-BCS-143 |
| **Program / Semester** | BSCS, Semester 6th, Section A |
| **University** | COMSATS University Vehari |
| **Course** | CSC303 Mobile Application Development |
| **GitHub folder** | `Lab-Mid` |

A Flutter application to import, organize, read and manage PDF documents on the
device, with bookmarks, favorites, reading history/progress, a document
scanner (camera capture), theme customization, local notifications and data
export. All data is stored locally in SQLite; imported files are copied into
the app's own documents folder so the library keeps working offline.

---

## Features mapped to the Lab Mid requirements

| Requirement | Implementation in this project |
|---|---|
| PDF library / import | **Import PDF** button uses `file_picker` (`.pdf` only), copies the file into the app documents directory (`path_provider`) and stores metadata in SQLite. List/grid view toggle in the app bar. |
| In-app PDF reading | Syncfusion `SfPdfViewer.file` with `PdfViewerController` (`reader_screen.dart`). |
| Page navigation | Previous/next buttons, tap **Page X / Y** for a jump-to-page dialog, zoom in/out buttons (`controller.zoomLevel`), current/total page display updated via `onPageChanged`. |
| Bookmarks | Bookmark icon toggles a bookmark for the current page; bookmarks list (bottom sheet) shows saved pages, tap to jump, delete per bookmark. Stored in the `bookmarks` table. |
| Favorites | Heart icon in library and reader; **Favorites** filter chip shows only favorites. |
| Recent / history / progress | Every open writes a `history` row and updates `last_opened_at`, `last_page` and `progress`. **Recent** filter is sorted by last opened. Reopening a PDF resumes from the last-read page. Progress % and progress bar are shown in the library and reader. History list is viewable/clearable in Settings. |
| Rename / edit metadata | Overflow menu → **Rename / Edit**: title, tags and description dialog, saved to SQLite. |
| Delete document | Overflow menu → **Delete** with confirmation; removes the database row (with its bookmarks/history) and deletes the stored file. |
| Search | Search field filters the library by title, tags or description (SQL `LIKE`). |
| Scanner | Scanner tab captures a page with the camera or picks from the gallery (`image_picker`), converts it to a one-page PDF (`pdf` package) in the app folder and saves it as a scanned document in the library (Library refreshes immediately); scanned PDFs open in the reader. **Limitation:** automatic crop/edge detection, image enhancement and OCR are *not* implemented. |
| PDF-to-image / export | In the reader, the **image icon** converts the **current page to a PNG image** (`printing` package `Printing.raster`, 200 dpi), saves it under `<app documents>/exports/` and opens the share sheet. **Export library to CSV & share** in Settings exports documents + bookmarks + history to a CSV file. The PDF file itself can also be shared/emailed from the library and reader (share sheet includes email apps). |
| Theme customization | Light/dark theme toggle plus reading background (White / Sepia / Dark) behind the viewer, both persisted in the `preferences` table and restored on restart. |
| Local notifications | `flutter_local_notifications` is initialized in `main()`. Settings provides: show a reading reminder now, schedule a daily reading reminder (`periodicallyShow`), and cancel reminders. |
| Local database | SQLite via `sqflite` + `path` — see schema below. Full CRUD for documents, bookmarks, history and preferences. |

No button in the app is decorative: every control performs the action above.

---

## Database schema (SQLite, `pdf_reader.db`)

**documents** — one row per imported PDF or scanned document

| Column | Type | Notes |
|---|---|---|
| id | INTEGER PK AUTOINCREMENT | |
| title | TEXT | editable (rename) |
| file_path | TEXT | path inside app documents folder |
| tags | TEXT | comma-separated, searchable |
| description | TEXT | editable |
| is_favorite | INTEGER 0/1 | |
| is_scanned | INTEGER 0/1 | 1 = camera/gallery capture |
| total_pages | INTEGER | filled when the PDF is opened |
| last_page | INTEGER | resume position |
| progress | REAL 0–1 | last_page / total_pages |
| created_at | TEXT (ISO-8601) | |
| last_opened_at | TEXT (ISO-8601) | drives Recent sorting |

**bookmarks** — `id`, `document_id` (FK → documents, ON DELETE CASCADE),
`page`, `note`, `created_at`

**history** — `id`, `document_id` (FK → documents), `opened_at`, `last_page`

**preferences** — `key` (PK), `value` — stores `theme_mode` and `reading_bg`

---

## Project structure

```
Lab-Mid/
├── android/                # Android platform project (included)
│   └── app/src/main/AndroidManifest.xml  # label, notification
│                                         # permissions + receivers
├── pubspec.yaml
├── README.md
├── screenshots/            # real captures + 1 preview (see below)
├── test/
│   ├── widget_test.dart    # model + real SQLite CRUD tests
│   └── capture_test.dart   # golden screenshot captures (opt-in)
└── lib/
    ├── main.dart                 # app, theme state, bottom-nav shell,
    │                             # notification initialization
    ├── models.dart               # PdfDocumentModel, BookmarkModel, HistoryEntry
    ├── database_helper.dart      # SQLite schema + all CRUD queries
    ├── notification_service.dart # local notifications wrapper
    ├── library_screen.dart       # import, search, filters, grid/list,
    │                             # rename/edit, delete, favorite, share
    ├── reader_screen.dart        # SfPdfViewer, navigation, zoom,
    │                             # bookmarks, resume, progress saving
    ├── scanner_screen.dart       # camera/gallery capture → library
    └── settings_screen.dart      # theme, reading background, reminders,
                                  # CSV export, history, about
```

**Packages:** `sqflite`, `path`, `path_provider`, `file_picker`,
`syncfusion_flutter_pdfviewer`, `image_picker`, `share_plus`, `pdf`,
`flutter_local_notifications`, `printing` (PDF page-to-image),
`cupertino_icons`. Dev-only: `sqflite_common_ffi` for tests.

> **Dependency override note:** `pubspec.yaml` pins `archive: 4.7.1`
> via `dependency_overrides`. `pdf` 3.12 pins `archive <4.1.0`, but
> `image` 4.11 (pulled in by `pdf`/`printing`) calls
> `ZLibDecoder.decodeLazy`, which that archive version does not have,
> so the app fails to compile without the override. Remove it once
> `pdf` and `syncfusion_flutter_pdfviewer` can both move to versions
> that agree on `xml`/`archive`.

---

## How to run

The `android/` platform folder is included, so no `flutter create`
step is needed:

1. Install dependencies:

   ```bash
   flutter pub get
   ```

2. Connect a device/emulator and run:

   ```bash
   flutter run
   ```

3. Run the tests (model + real SQLite CRUD through
   `sqflite_common_ffi` on the test machine):

   ```bash
   flutter test
   ```

   Screenshot capture tests are skipped in a normal run; regenerate
   the real screenshots with:

   ```bash
   flutter test --update-goldens --dart-define=CAPTURE_SCREENSHOTS=true test/capture_test.dart
   ```

### Android permissions (already in the included manifest)

- **Notifications:** `POST_NOTIFICATIONS` is declared and also
  requested at runtime (Android 13+). Allow it to see reading
  reminders.
- **Scheduled daily reminder:** `RECEIVE_BOOT_COMPLETED` plus the
  `ScheduledNotificationReceiver` /
  `ScheduledNotificationBootReceiver` receivers required by
  `flutter_local_notifications` are declared, so the daily reminder
  is rescheduled after a reboot. No `SCHEDULE_EXACT_ALARM` is used
  (inexact scheduling). Core library desugaring is enabled in
  `android/app/build.gradle.kts` as the plugin requires.
- **Camera / gallery:** no `CAMERA` permission is declared because
  `image_picker` delegates to the system camera/gallery apps via
  intents.
- Imported PDFs are copied into the app's private documents folder,
  so no broad storage permission is needed.

---

## Screenshots

Most images in `screenshots/` are **real captures of the actual app
screens**, generated by the golden tests in `test/capture_test.dart`
at 390x844 (devicePixelRatio 2) with sample documents seeded in a real
SQLite database. One is still a preview mockup, labelled honestly:

1. `01-library.png` — **real capture**: library with documents and progress
2. `02-reader.png` — **preview mockup** (not a real capture): the
   Syncfusion PDF viewer renders through a platform view and the PDF
   page does not rasterize inside a widget test, so a golden capture
   would show a blank page. Replace this one with a real device
   screenshot after running the app.
3. `03-bookmarks.png` — **real capture** of the bookmarks sheet (the
   PDF page behind it is blank in the test for the reason above)
4. `04-scanner.png` — **real capture**: scanner screen with a scanned document
5. `05-settings-theme.png` — **real capture**: settings in dark theme
6. `06-search-favorites.png` — **real capture**: search results (favorite document)

---

## Viva points

- **SQLite CRUD:** `DatabaseHelper` is a singleton; `openDatabase` with
  `onCreate` creates four tables. Insert/query/update/delete are used for
  documents (import, rename, favorite, delete), bookmarks (add/remove/list),
  history (insert on open, list, clear) and preferences (replace-on-conflict
  upsert). Search uses `LIKE` with `whereArgs` (parameterized, SQL-injection
  safe). History joins `documents` to show titles.
- **File handling:** `file_picker` returns a temporary path, so the file is
  copied with `dart:io File.copy` into `getApplicationDocumentsDirectory()`
  (`path_provider`); only the stored path goes into SQLite. Delete removes
  both the row and the file. Scanned images follow the same pattern.
- **State management:** plain `StatefulWidget` + `setState` (essentials-first);
  theme state lives in the root widget and is passed down with a callback;
  `IndexedStack` preserves tab state. Screens reload from SQLite after
  returning from the reader so progress/recent order stay correct.
- **Navigation:** bottom `NavigationBar` shell (Library/Scanner/Settings);
  reader is pushed with `Navigator.push` + `MaterialPageRoute`, passing the
  document model; dialogs (`showDialog`) and bottom sheets
  (`showModalBottomSheet`) handle jump-to-page, editing, bookmarks, history.
- **PDF viewer:** `PdfViewerController` drives `nextPage()`,
  `previousPage()`, `jumpToPage(n)` and `zoomLevel`; `onDocumentLoaded`
  gives the page count (`document.pages.count`) and triggers resume;
  `onPageChanged` saves progress.
- **Notifications:** plugin initialized in `main()` before `runApp`;
  `show()` for an immediate reminder and `periodicallyShow(RepeatInterval.daily)`
  for the daily reminder — chosen over `zonedSchedule` to avoid timezone /
  exact-alarm setup; trade-off is the reminder repeats ~every 24 hours from
  scheduling time rather than at an exact clock time.
- **Sharing/export:** `share_plus` `Share.shareXFiles([XFile(path)])` shares
  the PDF file, the generated CSV export, and the converted page PNG
  (share sheet includes email apps).
- **PDF-to-image:** the reader's image icon calls
  `Printing.raster(bytes, pages: [currentPage - 1], dpi: 200)` from
  the `printing` package (pages are 0-based there), converts the
  raster to PNG with `toPng()`, saves it in `<app documents>/exports/`
  and shares it. This rasterizes the real PDF page; it is not just
  extracting embedded images.

---

## Honest limitations

- Scanner: capture + convert to one-page PDF + save + view. No automatic
  crop/edge detection, enhancement filters, or OCR.
- PDF-to-image converts the **current page** to PNG (one page at a
  time, 200 dpi); converting all pages at once is not implemented.
- Daily reminder uses `periodicallyShow` (inexact, ~24 h cycle), not an
  exact clock-time alarm.
- Syncfusion PDF Viewer is a commercial component: fine for this academic
  project; production/commercial use requires a Syncfusion license
  (a free community license is available for qualifying users).
- `screenshots/02-reader.png` is a preview mockup, not a real capture
  (see Screenshots section); the other screenshots are real golden-test
  captures of the app UI with sample data, not device photographs.
- No cloud sync/accounts; everything is local to the device by design.
