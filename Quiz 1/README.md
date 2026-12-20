# Quiz 1 — Basic Flutter UI Widgets

**Course:** CSC303 Mobile Application Development
**Student Name:** Rahim Ahmad
**Registration No:** SP24-BCS-143
**Program / Semester / Section:** BSCS, Semester 6th, Section A
**University:** COMSATS University Vehari Campus

## Project Description

A simple **Student Registration Form** built with basic Flutter UI widgets
only (no fancy styling). The form is built with `Center` + `Column` and is
wrapped in a `SingleChildScrollView` so it scrolls instead of overflowing
on small screens.

## Features / Widgets Used

- `Center` + `Column` layout (scrollable to avoid overflow)
- Heading text: **Student Registration Form**
- `TextField` for student name (pre-filled: Rahim Ahmad)
- `TextField` for registration number (pre-filled: SP24-BCS-143)
- `RadioListTile` for gender: Male / Female (only one selection)
- `CheckboxListTile` for hobbies: Reading / Sports (multiple selections)
- **Option List** using `ChoiceChip`: On Campus / Online / Hybrid
  (only one selection)
- **Selection List** using selectable `ListTile`s with a check mark:
  Mobile Application Development, Database Systems,
  Artificial Intelligence (multiple selections)
- `DropdownButtonFormField` for department: CS / IT / SE / AI
- Simple `ElevatedButton` (**Click Me**) that shows a `SnackBar`
- **Submit** button that shows all entered values in an `AlertDialog`

## Project Structure

```
Quiz 1/
├── lib/
│   └── main.dart        # Complete app code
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

This project is uploaded in the `Quiz 1` folder of the shared repository
`CSC303-MAD-Rahim-Ahmad-SP24-BCS-143`:

```
https://github.com/rahimahamdd-png/CSC303-MAD-Rahim-Ahmad-SP24-BCS-143/tree/main/Quiz%201
```

## Screenshots

The images in the `screenshots/` folder are **preview screenshots**
that show how the app screens look. After running the app on your own
device/emulator, replace them with real device screenshots before
final submission.

## Viva Points

1. **Stateless vs Stateful:** `MyApp` is a `StatelessWidget`, while the
   form page is a `StatefulWidget` because its values change when the
   user taps radio buttons, checkboxes, chips, list tiles and the
   dropdown. `setState()` rebuilds the UI with the new values.
2. **Radio vs Checkbox:** Radio buttons allow only **one** selection
   from a group (gender), while checkboxes allow **multiple**
   selections at the same time (hobbies).
3. **TextEditingController:** Controllers read the text typed in the
   `TextField`s. They are created with initial text and disposed in
   `dispose()` to free resources.
4. **Avoiding overflow:** A plain `Column` overflows if its children are
   taller than the screen, so the `Center` + `Column` is wrapped in a
   `SingleChildScrollView` to make the form scrollable.
5. **SnackBar vs Dialog:** The simple button shows a `SnackBar` (small
   temporary message at the bottom), while the Submit button opens an
   `AlertDialog` that displays all the entered form values.
