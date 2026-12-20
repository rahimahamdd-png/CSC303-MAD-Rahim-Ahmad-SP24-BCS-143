/// Weather model for the OpenWeatherMap Current Weather API.
///
/// CSC303 Mobile Application Development — Assignment 3
/// Student: Rahim Ahmad (SP24-BCS-143), BSCS Semester 6th, Section A
/// COMSATS University Vehari
///
/// This class converts the JSON response from
/// https://api.openweathermap.org/data/2.5/weather into typed Dart fields,
/// so the UI never has to work with raw maps.
class Weather {
  final String cityName;
  final String country;
  final double temperature;
  final double feelsLike;
  final double tempMin;
  final double tempMax;
  final int humidity;
  final int pressure;
  final double windSpeed;
  final String condition;
  final String description;
  final String icon;
  final DateTime? sunrise;
  final DateTime? sunset;

  /// True only for the clearly-labelled sample data shown while the
  /// OpenWeatherMap API key is still the placeholder. Real API results
  /// always have this set to false.
  final bool isDemo;

  const Weather({
    required this.cityName,
    required this.country,
    required this.temperature,
    required this.feelsLike,
    required this.tempMin,
    required this.tempMax,
    required this.humidity,
    required this.pressure,
    required this.windSpeed,
    required this.condition,
    required this.description,
    required this.icon,
    this.sunrise,
    this.sunset,
    this.isDemo = false,
  });

  /// Full URL of the official OpenWeatherMap weather icon (4x size).
  String get iconUrl => 'https://openweathermap.org/img/wn/$icon@4x.png';

  /// True when the icon code ends with "n" (night), e.g. "01n".
  bool get isNight => icon.endsWith('n');

  /// Builds a [Weather] from decoded JSON.
  ///
  /// Throws a [FormatException] if an essential field is missing, so the
  /// service layer can turn it into a friendly error message.
  factory Weather.fromJson(Map<String, dynamic> json) {
    final main = json['main'] as Map<String, dynamic>?;
    final weatherList = json['weather'] as List<dynamic>?;
    final wind = json['wind'] as Map<String, dynamic>?;
    final sys = json['sys'] as Map<String, dynamic>?;

    if (main == null || weatherList == null || weatherList.isEmpty) {
      throw const FormatException('Unexpected weather data received.');
    }

    final firstWeather = weatherList.first as Map<String, dynamic>;

    DateTime? toDateTime(dynamic unixSeconds) {
      if (unixSeconds is int) {
        return DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000);
      }
      return null;
    }

    return Weather(
      cityName: (json['name'] as String?) ?? 'Unknown',
      country: (sys?['country'] as String?) ?? '',
      temperature: (main['temp'] as num).toDouble(),
      feelsLike: (main['feels_like'] as num).toDouble(),
      tempMin: (main['temp_min'] as num).toDouble(),
      tempMax: (main['temp_max'] as num).toDouble(),
      humidity: (main['humidity'] as num).toInt(),
      pressure: (main['pressure'] as num).toInt(),
      windSpeed: wind == null ? 0.0 : (wind['speed'] as num).toDouble(),
      condition: (firstWeather['main'] as String?) ?? 'Unknown',
      description: (firstWeather['description'] as String?) ?? '',
      icon: (firstWeather['icon'] as String?) ?? '01d',
      sunrise: toDateTime(sys?['sunrise']),
      sunset: toDateTime(sys?['sunset']),
    );
  }
}
