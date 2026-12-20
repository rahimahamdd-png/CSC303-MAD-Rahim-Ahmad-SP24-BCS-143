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
| PDF-to-image / export | **Export library to CSV & share** in Settings exports documents + bookmarks + history to a CSV file and shares it via `share_plus`. The PDF/scanned file itself can also be shared from the library and reader. **Limitation:** true page-to-image rendering (rasterizing PDF pages to PNG) needs extra native rendering and is *not* implemented; CSV export + file sharing is implemented instead. |
| Theme customization | Light/dark theme toggle plus reading background (White / Sepia / Dark) behind the viewer, both persisted in the `preferences` table and restored on restart. |
| Local notifications | `flutter_local_notifications` is initialized in `main()`. Settings provides: show a reading reminder now, schedule a daily reading reminder (`periodicShow`), and cancel reminders. |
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
├── pubspec.yaml
├── README.md
├── screenshots/            # preview images (see note below)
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
`flutter_local_notifications`, `cupertino_icons`.

---

## How to run

1. If the platform folders (`android/`, `ios/`, …) are missing, generate them
   inside this folder first (this does not overwrite `lib/` or `pubspec.yaml`):

   ```bash
   flutter create .
   ```

   > If `flutter create .` regenerates `pubspec.yaml` or `lib/main.dart` on
   > your Flutter version, restore the versions from this repository before
   > continuing. (Using `flutter create --project-name pdf_reader_utility .`
   > keeps the package name consistent.)
2. Install dependencies:

   ```bash
   flutter pub get
   ```
3. Connect a device/emulator and run:

   ```bash
   flutter run
   ```

### Android permissions note

- **Camera / gallery:** `image_picker` uses the system camera/gallery intents,
  so no extra manifest permission is normally required for capture. If your
  generated project or device asks, allow camera access when prompted.
- **Notifications (Android 13+):** the app requests the notification
  permission at startup (`requestNotificationsPermission`). Allow it to see
  reading reminders. If reminders do not appear, check
  *Settings → Apps → PDF Reader → Notifications* on the device.
- Imported PDFs are copied into the app's private documents folder, so no
  broad storage permission is needed.

---

## Screenshots

The images in `screenshots/` are **preview mockups** showing the intended UI
(library, reader, bookmarks, scanner, settings/theme, search/favorites).
Replace them with real device screenshots after running the app:

1. `01-library.png` — library with imported PDFs and progress
2. `02-reader.png` — PDF reader with page/zoom controls
3. `03-bookmarks.png` — bookmarks list
4. `04-scanner.png` — scanner capture screen
5. `05-settings-theme.png` — settings, dark theme, reminders, export
6. `06-search-favorites.png` — search results with favorites filter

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
  `show()` for an immediate reminder and `periodicShow(RepeatInterval.daily)`
  for the daily reminder — chosen over `zonedSchedule` to avoid timezone /
  exact-alarm setup; trade-off is the reminder repeats ~every 24 hours from
  scheduling time rather than at an exact clock time.
- **Sharing/export:** `share_plus` `Share.shareXFiles([XFile(path)])` shares
  the PDF/image file and the generated CSV export.

---

## Honest limitations

- Scanner: capture + convert to one-page PDF + save + view. No automatic
  crop/edge detection, enhancement filters, OCR, or image-to-PDF conversion.
- PDF-to-image: not implemented (needs native page rasterization). CSV
  export of library/bookmarks/history + sharing the file itself is
  implemented instead.
- Daily reminder uses `periodicShow` (inexact, ~24 h cycle), not an exact
  clock-time alarm.
- Syncfusion PDF Viewer is a commercial component: fine for this academic
  project; production/commercial use requires a Syncfusion license
  (a free community license is available for qualifying users).
- `screenshots/` contains preview mockups, not real device captures —
  replace them after running the app.
- No cloud sync/accounts; everything is local to the device by design.
