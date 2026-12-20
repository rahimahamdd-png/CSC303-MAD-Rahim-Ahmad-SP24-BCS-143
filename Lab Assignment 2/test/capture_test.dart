// Real screenshot captures + demo-auth flow test — Lab Assignment 2
// Rahim Ahmad — SP24-BCS-143
//
// The golden tests render the REAL app widgets in demo mode (Supabase
// keys are still placeholders, so local demo auth is active) at phone
// size and write the PNGs in ../screenshots/. Regenerate with:
//   flutter test --update-goldens test/capture_test.dart
//
// NOTE: the Supabase Dashboard -> Authentication -> Users screenshot
// cannot be captured here; it must come from Rahim's own Supabase
// project after he pastes his keys. It is deliberately NOT faked.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab_assignment_2/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads real Roboto + MaterialIcons fonts so golden captures show real
/// text/icons instead of test placeholder boxes. Fonts come from the
/// local Flutter SDK (FLUTTER_ROOT) with a system-font fallback.
Future<void> loadRealFonts() async {
  Future<bool> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var added = false;
    for (final path in paths) {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
        added = true;
      }
    }
    if (added) await loader.load();
    return added;
  }

  final root = Platform.environment['FLUTTER_ROOT'];
  var robotoLoaded = false;
  if (root != null) {
    final fonts = '$root/bin/cache/artifacts/material_fonts';
    robotoLoaded = await load('Roboto', <String>[
      '$fonts/Roboto-Regular.ttf',
      '$fonts/Roboto-Medium.ttf',
      '$fonts/Roboto-Bold.ttf',
    ]);
    await load('MaterialIcons', <String>['$fonts/MaterialIcons-Regular.otf']);
  }
  if (!robotoLoaded) {
    await load('Roboto', <String>[
      '/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf',
      '/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    ]);
  }
}

/// Phone-sized surface: 390x844 logical points at devicePixelRatio 2.
void usePhoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

Future<void> capture(WidgetTester tester, String fileName) async {
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../screenshots/$fileName'),
  );
}

const String demoEmail = 'rahim.ahmad@example.com';
const String demoPassword = 'demo123';

Future<void> pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const LabAssignment2App());
  await tester.pumpAndSettle();
}

Future<void> goToRegistration(WidgetTester tester) async {
  await tester.tap(find.text('New user? Create an account'));
  await tester.pumpAndSettle();
}

Future<void> fillRegistration(
  WidgetTester tester, {
  String email = demoEmail,
  String password = demoPassword,
  String confirm = demoPassword,
}) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tester.enterText(find.byType(TextFormField).at(2), confirm);
  // Unfocus + settle so floating labels animate up before captures.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRealFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('demo auth flow: register, login, home, logout',
      (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    expect(find.textContaining('Demo mode'), findsOneWidget);

    await goToRegistration(tester);
    await fillRegistration(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Register'));
    await tester.pumpAndSettle();
    expect(find.text('Registered (Demo Mode)'), findsOneWidget);
    await tester.tap(find.text('Go to Login'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), demoEmail);
    await tester.enterText(find.byType(TextFormField).at(1), demoPassword);
    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();
    expect(find.text('Login Successful!'), findsOneWidget);
    expect(find.text(demoEmail), findsOneWidget);
    expect(find.text('demo-user-001'), findsOneWidget);

    // Let the "Login successful" SnackBar clear the Logout button.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('capture 01 registration screen', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    await goToRegistration(tester);
    await fillRegistration(tester);
    await capture(tester, '01-registration-screen.png');
  });

  testWidgets('capture 02 login screen', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    await tester.enterText(find.byType(TextFormField).at(0), demoEmail);
    await tester.enterText(find.byType(TextFormField).at(1), demoPassword);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await capture(tester, '02-login-screen.png');
  });

  testWidgets('capture 03 home screen (demo session)', (tester) async {
    usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{
      DemoAuth.usersKey: jsonEncode(<String, dynamic>{
        demoEmail: <String, String>{
          'password': demoPassword,
          'id': 'demo-user-001',
        },
      }),
      DemoAuth.sessionKey: demoEmail,
    });
    await pumpApp(tester);
    expect(find.text('Login Successful!'), findsOneWidget);
    await capture(tester, '03-home-screen.png');
  });

  testWidgets('capture 04 demo-mode note after registration',
      (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    await goToRegistration(tester);
    await fillRegistration(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Register'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No confirmation email was sent'),
        findsOneWidget);
    await capture(tester, '04-demo-mode-note.png');
  });

  testWidgets('capture 05 validation errors', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    await goToRegistration(tester);
    await fillRegistration(
      tester,
      email: 'rahim',
      password: '123',
      confirm: '456',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Register'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Weak password: use at least 6 characters'),
        findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
    await capture(tester, '05-validation-errors.png');
  });
}
