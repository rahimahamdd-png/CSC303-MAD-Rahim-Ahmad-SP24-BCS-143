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
- Student image area using `CircleAvatar` with initials **RA**
  (no external asset needed; see `assets/README.txt` to add a
  real photo)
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
├── lib/
│   └── main.dart        # Complete app code
├── assets/
│   └── README.txt       # How to add a real student photo
├── pubspec.yaml
├── README.md
└── screenshots/         # Preview screenshots (see note below)
```

## How to Run

1. Open this folder in VS Code / Android Studio.
2. If the platform folders (android, ios, web, etc.) are missing,
   generate them first:

   ```
   flutter create .
   ```

   > Note: `flutter create .` overwrites `lib/main.dart` (and may regenerate
   > `pubspec.yaml`). Back up `lib/` and `pubspec.yaml` first, run it,
   > then restore the backed-up files before continuing.

3. Get the packages:

   ```
   flutter pub get
   ```

4. Run the app on a device or emulator:

   ```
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

The images in the `screenshots/` folder are **preview screenshots**
that show how the app screens look. After running the app on your own
device/emulator, replace them with real device screenshots before
final submission.

## Viva Points

1. **Container decoration:** The card is a `Container` with a
   `BoxDecoration` that provides the gradient (`LinearGradient`),
   rounded corners (`BorderRadius.circular`) and shadow
   (`BoxShadow`) in one place.
2. **CircleAvatar:** Used for the student image. It can show initials
   as a `Text` child, or a real photo using `backgroundImage` with an
   `AssetImage` from the assets folder (declared in `pubspec.yaml`).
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
