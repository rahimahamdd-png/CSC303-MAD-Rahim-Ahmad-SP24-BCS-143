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
