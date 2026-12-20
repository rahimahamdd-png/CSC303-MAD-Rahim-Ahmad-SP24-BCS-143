// Real screenshot captures + unit tests — Assignment 3 (Weather App)
// Rahim Ahmad — SP24-BCS-143
//
// The golden tests render the REAL app widgets (demo mode, because the
// API key is still the placeholder) at phone size and write the PNGs in
// ../screenshots/. Regenerate with:
//   flutter test --update-goldens test/capture_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app_rahim/main.dart';
import 'package:weather_app_rahim/weather_model.dart';
import 'package:weather_app_rahim/weather_service.dart';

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

Future<void> searchCity(WidgetTester tester, String city) async {
  await tester.enterText(find.byType(TextField), city);
  await tester.tap(find.byIcon(Icons.search));
  await tester.pump();
  // Demo mode pauses 600ms (loading state), then the gradient animates.
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump(const Duration(milliseconds: 800));
}

void main() {
  setUpAll(loadRealFonts);

  test('demo weather for Vehari is labelled sample data', () {
    final weather = DemoWeather.forCity('Vehari');
    expect(weather.isDemo, isTrue);
    expect(weather.cityName, 'Vehari');
    expect(weather.country, 'PK');
  });

  test('demo mode explains unknown cities instead of faking weather', () {
    expect(
      () => DemoWeather.forCity('Paris'),
      throwsA(isA<WeatherException>()),
    );
  });

  test('Weather.fromJson parses an OpenWeatherMap response', () {
    final weather = Weather.fromJson(<String, dynamic>{
      'name': 'Vehari',
      'sys': <String, dynamic>{'country': 'PK'},
      'main': <String, dynamic>{
        'temp': 30,
        'feels_like': 31.5,
        'temp_min': 28.0,
        'temp_max': 33.0,
        'humidity': 40,
        'pressure': 1010,
      },
      'wind': <String, dynamic>{'speed': 3.5},
      'weather': <dynamic>[
        <String, dynamic>{
          'main': 'Clear',
          'description': 'clear sky',
          'icon': '01d',
        },
      ],
    });
    expect(weather.temperature, 30.0);
    expect(weather.isDemo, isFalse);
    expect(weather.iconUrl, contains('01d@4x.png'));
  });

  testWidgets('capture 01 demo home (Vehari)', (tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(const WeatherApp());
    await tester.pump();
    expect(find.textContaining('Demo data'), findsOneWidget);
    expect(find.text('Vehari, PK'), findsOneWidget);
    await capture(tester, '01-home-vehari.png');
  });

  testWidgets('capture 02 search demo city (Lahore)', (tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(const WeatherApp());
    await tester.pump();
    await searchCity(tester, 'Lahore');
    expect(find.text('Lahore, PK'), findsOneWidget);
    await capture(tester, '02-search-city.png');
  });

  testWidgets('capture 03 rainy demo weather (London)', (tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(const WeatherApp());
    await tester.pump();
    await searchCity(tester, 'London');
    expect(find.text('London, GB'), findsOneWidget);
    expect(find.textContaining('Rain'), findsWidgets);
    await capture(tester, '03-rainy-weather.png');
  });

  testWidgets('capture 04 loading state', (tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(const WeatherApp());
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Karachi');
    await tester.tap(find.byIcon(Icons.search));
    await tester.pump(const Duration(milliseconds: 380));
    expect(find.text('Fetching weather...'), findsOneWidget);
    await capture(tester, '04-loading.png');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 800));
  });

  testWidgets('capture 05 city not in demo data', (tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(const WeatherApp());
    await tester.pump();
    await searchCity(tester, 'Paris');
    expect(find.textContaining('Demo mode only has sample data'),
        findsOneWidget);
    await capture(tester, '05-demo-city-not-available.png');
  });

  testWidgets('capture 06 empty search validation', (tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(const WeatherApp());
    await tester.pump();
    await tester.tap(find.byIcon(Icons.search));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Please enter a city name first.'), findsOneWidget);
    await capture(tester, '06-empty-search-validation.png');
    await tester.pump(const Duration(seconds: 5));
  });
}
