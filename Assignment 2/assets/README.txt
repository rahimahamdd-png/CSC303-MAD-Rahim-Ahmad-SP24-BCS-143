Student Photo (Optional)
========================

The app currently shows a CircleAvatar with the initials "RA",
so no photo file is needed to run the project.

To use a real student photo instead:

1. Copy your photo into this assets folder and name it:
       student.jpg

2. Open pubspec.yaml and uncomment these two lines:
       assets:
         - assets/student.jpg

3. Open lib/main.dart, find the CircleAvatar, and add:
       backgroundImage: AssetImage('assets/student.jpg'),
   (You can then remove the "RA" Text child.)

4. Run:
       flutter pub get
       flutter run
