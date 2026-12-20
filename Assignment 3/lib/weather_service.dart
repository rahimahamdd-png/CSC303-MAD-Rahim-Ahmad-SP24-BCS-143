import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'weather_model.dart';

/// A user-friendly error that the UI can show directly in a SnackBar/card.
class WeatherException implements Exception {
  final String message;
  const WeatherException(this.message);

  @override
  String toString() => message;
}

/// Service layer: talks to the OpenWeatherMap API over HTTP.
///
/// Keeping networking here (instead of inside the widget) is clean
/// architecture: the UI only calls [fetchWeather] and reacts to the result.
class WeatherService {
  final String apiKey;

  const WeatherService(this.apiKey);

  static const String _baseUrl =
      'https://api.openweathermap.org/data/2.5/weather';

  /// Fetches real-time weather for [city] in metric units (Celsius).
  ///
  /// Throws a [WeatherException] with a friendly message for:
  ///  - invalid city name (HTTP 404)
  ///  - invalid / not-yet-activated API key (HTTP 401)
  ///  - no internet / network failure ([SocketException])
  ///  - slow connection ([TimeoutException])
  ///  - any other unexpected response
  Future<Weather> fetchWeather(String city) async {
    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: <String, String>{
        'q': city,
        'appid': apiKey,
        'units': 'metric',
      },
    );

    http.Response response;
    try {
      response = await http.get(uri).timeout(const Duration(seconds: 15));
    } on SocketException {
      throw const WeatherException(
        'No internet connection. Please check your network and try again.',
      );
    } on TimeoutException {
      throw const WeatherException(
        'The request timed out. Please try again.',
      );
    } on http.ClientException {
      throw const WeatherException(
        'Network error. Please check your internet connection.',
      );
    }

    if (response.statusCode == 200) {
      try {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return Weather.fromJson(decoded);
      } on FormatException {
        throw const WeatherException(
          'Could not read the weather data. Please try again.',
        );
      }
    } else if (response.statusCode == 404) {
      throw WeatherException(
        'City "$city" not found. Please check the spelling and try again.',
      );
    } else if (response.statusCode == 401) {
      throw const WeatherException(
        'Invalid API key. Please paste a valid OpenWeatherMap key '
        '(a new key can take up to 2 hours to activate).',
      );
    } else {
      throw WeatherException(
        'Something went wrong (error ${response.statusCode}). '
        'Please try again later.',
      );
    }
  }
}

/// Clearly-labelled SAMPLE weather used only while the API key in
/// lib/main.dart is still the placeholder, so the app can be demoed
/// (and screenshotted) before Rahim pastes his own free key.
///
/// These values are NOT live weather. The UI always shows a
/// "Demo data — add your OpenWeatherMap API key" banner with them,
/// and as soon as a real key is pasted the live API path above is used.
class DemoWeather {
  DemoWeather._();

  /// City names (lower-case) that have sample data in demo mode.
  static const List<String> sampleCities = <String>[
    'Vehari',
    'Lahore',
    'Karachi',
    'Islamabad',
    'Multan',
    'London',
  ];

  static DateTime _todayAt(int hour, int minute) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  /// Returns sample weather for [city], or throws a [WeatherException]
  /// explaining which cities demo mode knows about.
  static Weather forCity(String city) {
    switch (city.trim().toLowerCase()) {
      case 'vehari':
        return Weather(
          cityName: 'Vehari',
          country: 'PK',
          temperature: 18.5,
          feelsLike: 18.0,
          tempMin: 8.0,
          tempMax: 24.0,
          humidity: 45,
          pressure: 1018,
          windSpeed: 2.6,
          condition: 'Clear',
          description: 'clear sky',
          icon: '01d',
          sunrise: _todayAt(7, 5),
          sunset: _todayAt(17, 20),
          isDemo: true,
        );
      case 'lahore':
        return Weather(
          cityName: 'Lahore',
          country: 'PK',
          temperature: 16.2,
          feelsLike: 15.4,
          tempMin: 7.0,
          tempMax: 21.0,
          humidity: 58,
          pressure: 1016,
          windSpeed: 3.1,
          condition: 'Clouds',
          description: 'scattered clouds',
          icon: '03d',
          sunrise: _todayAt(7, 2),
          sunset: _todayAt(17, 12),
          isDemo: true,
        );
      case 'karachi':
        return Weather(
          cityName: 'Karachi',
          country: 'PK',
          temperature: 26.4,
          feelsLike: 27.1,
          tempMin: 19.0,
          tempMax: 29.0,
          humidity: 62,
          pressure: 1014,
          windSpeed: 5.4,
          condition: 'Clear',
          description: 'clear sky',
          icon: '01d',
          sunrise: _todayAt(7, 8),
          sunset: _todayAt(18, 2),
          isDemo: true,
        );
      case 'islamabad':
        return Weather(
          cityName: 'Islamabad',
          country: 'PK',
          temperature: 13.8,
          feelsLike: 12.6,
          tempMin: 5.0,
          tempMax: 18.0,
          humidity: 66,
          pressure: 1019,
          windSpeed: 2.2,
          condition: 'Clouds',
          description: 'broken clouds',
          icon: '04d',
          sunrise: _todayAt(7, 0),
          sunset: _todayAt(17, 10),
          isDemo: true,
        );
      case 'multan':
        return Weather(
          cityName: 'Multan',
          country: 'PK',
          temperature: 20.1,
          feelsLike: 20.0,
          tempMin: 9.0,
          tempMax: 26.0,
          humidity: 40,
          pressure: 1017,
          windSpeed: 2.9,
          condition: 'Haze',
          description: 'haze',
          icon: '50d',
          sunrise: _todayAt(7, 6),
          sunset: _todayAt(17, 24),
          isDemo: true,
        );
      case 'london':
        return Weather(
          cityName: 'London',
          country: 'GB',
          temperature: 9.3,
          feelsLike: 6.8,
          tempMin: 7.0,
          tempMax: 11.0,
          humidity: 81,
          pressure: 1008,
          windSpeed: 6.2,
          condition: 'Rain',
          description: 'light rain',
          icon: '10d',
          sunrise: _todayAt(7, 58),
          sunset: _todayAt(16, 2),
          isDemo: true,
        );
      default:
        throw WeatherException(
          'Demo mode only has sample data for: '
          '${sampleCities.join(', ')}.\n\n'
          'Paste your own free OpenWeatherMap API key into '
          'OPENWEATHER_API_KEY at the top of lib/main.dart to search '
          'any city with live weather.',
        );
    }
  }
}
