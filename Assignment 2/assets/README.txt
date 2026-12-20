Student Photo
=============

A real student photo is included in this folder as:

    student.jpg

It is declared under "assets:" in pubspec.yaml and shown in the
card avatar in lib/main.dart using Image.asset. If the photo file
cannot be loaded, the app automatically falls back to a CircleAvatar
with the initials "RA".

To change the photo, replace student.jpg with another square photo
(same file name), then run:

    flutter pub get
    flutter run
