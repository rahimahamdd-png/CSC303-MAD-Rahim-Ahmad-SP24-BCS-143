# Assignment 2 — Student Card App

**Course:** CSC303 Mobile Application Development
**Student Name:** Rahim Ahmad
**Registration No:** SP24-BCS-143
**Program / Semester / Section:** BSCS, Semester 6th, Section A
**University:** COMSATS University Vehari Campus

## Project Description

An attractive **Student ID Card** app. The card shows the student's
photo area, name, registration number, department, program, semester,
section, email and campus in a neat gradient card design with icons
for every information row.

## Features

- Gradient student ID card (indigo to cyan) with rounded corners
  and shadow
- University name header: **COMSATS University, Vehari Campus**
- "STUDENT ID CARD" badge
- Real student photo (`assets/student.jpg`, declared in
  `pubspec.yaml`) shown in the circular avatar with `Image.asset`;
  if the photo cannot be loaded, initials **RA** are shown as a
  fallback (see `assets/README.txt`)
- Student name: **Rahim Ahmad**
- Registration number: **SP24-BCS-143**
- Information rows with icons:
  - Department: Computer Science
  - Program: BS Computer Science
  - Semester: 6th
  - Section: A
  - Registration No: SP24-BCS-143
  - Email: rahim.ahmad@student.comsats.edu.pk *(placeholder — replace
    with your real email if needed)*
  - Campus: COMSATS University Vehari Campus
- Scrollable layout, so the card fits on small screens too

## Project Structure

```
Assignment 2/
├── android/             # Android platform folder (app label:
│                        #   "Assignment 2 - Student Card")
├── lib/
│   └── main.dart        # Complete app code
├── assets/
│   ├── student.jpg      # Real student photo shown on the card
│   └── README.txt       # How to change the photo
├── test/
│   └── capture_test.dart # Golden test that captures the screenshots
├── pubspec.yaml
├── README.md
└── screenshots/         # Real app screenshots (see note below)
```

## How to Run

The `android/` platform folder is included, so the project runs
directly:

```
flutter pub get
flutter run
```

No extra packages are needed — the app only uses Flutter's built-in
material library.

## GitHub Upload

This project is uploaded in the `Assignment 2` folder of the shared repository
`CSC303-MAD-Rahim-Ahmad-SP24-BCS-143`:

```
https://github.com/rahimahamdd-png/CSC303-MAD-Rahim-Ahmad-SP24-BCS-143/tree/main/Assignment%202
```

## Screenshots

The images in the `screenshots/` folder are **real screenshots** of
the actual app UI (including the student photo), captured at phone
size (390x844) by the golden test in `test/capture_test.dart`.
Regenerate them any time with:

```
flutter test --update-goldens test/capture_test.dart
```

Note: the email on the card
(`rahim.ahmad@student.comsats.edu.pk`) is a **placeholder** — replace
it in `lib/main.dart` with the real email if needed.

## Viva Points

1. **Container decoration:** The card is a `Container` with a
   `BoxDecoration` that provides the gradient (`LinearGradient`),
   rounded corners (`BorderRadius.circular`) and shadow
   (`BoxShadow`) in one place.
2. **Student photo:** `Image.asset('assets/student.jpg')` inside a
   `ClipOval` shows the real photo (declared under `assets:` in
   `pubspec.yaml`); its `errorBuilder` falls back to a `CircleAvatar`
   with the initials **RA** if the photo cannot be loaded.
3. **Reusable widget:** The `_InfoRow` widget is written once and
   reused for every information row, which keeps the code short and
   consistent. It receives `icon`, `label` and `value` as parameters.
4. **Row layout:** Each info row is a `Row` with an `Icon`, a fixed
   width label (`SizedBox`) and an `Expanded` value text, so long
   values wrap instead of overflowing.
5. **StatelessWidget:** The whole page is stateless because nothing
   changes after the card is built — there is no user input, so no
   `setState()` is needed. The body is wrapped in a
   `SingleChildScrollView` so the card scrolls on small screens.
