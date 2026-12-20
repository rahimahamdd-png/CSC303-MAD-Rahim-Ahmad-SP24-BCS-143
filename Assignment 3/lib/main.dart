/// Weather App — CSC303 Mobile Application Development, Assignment 3
/// Student: Rahim Ahmad (SP24-BCS-143), BSCS Semester 6th, Section A
/// COMSATS University Vehari
///
/// Features:
///  - Search any city and fetch real-time weather from OpenWeatherMap
///  - Temperature, condition, feels-like, humidity, wind, pressure,
///    min/max temperature, sunrise & sunset
///  - Background gradient changes with the weather condition / night
///  - Loading indicator + friendly error handling
///  - Default city "Vehari" loads on start
library;

import 'package:flutter/material.dart';

import 'weather_model.dart';
import 'weather_service.dart';

// ============================================================================
//  >>>  PASTE YOUR OWN FREE OPENWEATHERMAP API KEY HERE  <<<
//
//  1. Go to https://openweathermap.org and sign up (free).
//  2. Open https://home.openweathermap.org/api_keys
//  3. Copy your default key (or create a new one).
//  4. Paste it between the quotes below, replacing PASTE_YOUR_API_KEY_HERE.
//  5. A brand-new key can take up to ~2 hours to activate.
//
//  Never share/commit a real key in a public GitHub repository.
// ============================================================================
const String OPENWEATHER_API_KEY = 'PASTE_YOUR_API_KEY_HERE';

/// Default city shown when the app starts.
const String kDefaultCity = 'Vehari';

bool get _apiKeyMissing =>
    OPENWEATHER_API_KEY.trim().isEmpty ||
    OPENWEATHER_API_KEY == 'PASTE_YOUR_API_KEY_HERE';

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather App — Rahim Ahmad',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const WeatherHomePage(),
    );
  }
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});

  @override
  State<WeatherHomePage> createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  final TextEditingController _searchController = TextEditingController();
  final WeatherService _service = const WeatherService(OPENWEATHER_API_KEY);

  Weather? _weather;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Load the default city (Vehari) as soon as the app opens.
    if (!_apiKeyMissing) {
      _fetchWeather(kDefaultCity);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Validates the search box, then fetches weather for the typed city.
  void _onSearch() {
    final city = _searchController.text.trim();
    if (city.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a city name first.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    _fetchWeather(city);
  }

  /// async/await network call; setState drives loading / result / error UI.
  Future<void> _fetchWeather(String city) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final weather = await _service.fetchWeather(city);
      if (!mounted) return;
      setState(() {
        _weather = weather;
        _isLoading = false;
      });
    } on WeatherException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'An unexpected error occurred. Please try again.';
        _isLoading = false;
      });
    }
  }

  /// Picks a background gradient from the current condition.
  List<Color> _gradientColors() {
    final weather = _weather;
    if (weather == null) {
      return const <Color>[Color(0xFF2196F3), Color(0xFF64B5F6)];
    }
    if (weather.isNight) {
      return const <Color>[Color(0xFF0F2027), Color(0xFF2C5364)];
    }
    switch (weather.condition.toLowerCase()) {
      case 'clear':
        return const <Color>[Color(0xFFFF8A00), Color(0xFFFFC837)];
      case 'clouds':
        return const <Color>[Color(0xFF546E7A), Color(0xFF90A4AE)];
      case 'rain':
      case 'drizzle':
        return const <Color>[Color(0xFF1E3C72), Color(0xFF2A5298)];
      case 'thunderstorm':
        return const <Color>[Color(0xFF232526), Color(0xFF414345)];
      case 'snow':
        return const <Color>[Color(0xFF83A4D4), Color(0xFFB6FBFF)];
      case 'mist':
      case 'fog':
      case 'haze':
        return const <Color>[Color(0xFF757F9A), Color(0xFFD7DDE8)];
      default:
        return const <Color>[Color(0xFF2196F3), Color(0xFF64B5F6)];
    }
  }

  String _formatTime(DateTime? time) {
    if (time == null) return '--:--';
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 700),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _gradientColors(),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: <Widget>[
                _buildHeader(),
                const SizedBox(height: 16),
                _buildSearchBar(),
                const SizedBox(height: 20),
                Expanded(child: _buildBody()),
                const SizedBox(height: 8),
                const Text(
                  'Rahim Ahmad • SP24-BCS-143 • CSC303 Assignment 3',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: <Widget>[
        Icon(Icons.cloud_outlined, color: Colors.white, size: 30),
        SizedBox(width: 10),
        Text(
          'Weather App',
          style: TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Row(
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _onSearch(),
            decoration: InputDecoration(
              hintText: 'Search city (e.g. Lahore, Karachi, London)',
              filled: true,
              fillColor: Colors.white,
              prefixIcon: const Icon(Icons.location_city),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(width: 10),
        ElevatedButton(
          onPressed: _isLoading ? null : _onSearch,
          style: ElevatedButton.styleFrom(
            shape: const CircleBorder(),
            padding: const EdgeInsets.all(16),
            backgroundColor: Colors.white,
            foregroundColor: Colors.blue.shade800,
          ),
          child: const Icon(Icons.search),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_apiKeyMissing) {
      return _buildApiKeyNeeded();
    }
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Fetching weather...',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      );
    }
    if (_errorMessage != null) {
      return _buildErrorCard(_errorMessage!);
    }
    final weather = _weather;
    if (weather == null) {
      return const Center(
        child: Text(
          'Search for a city to see its weather.',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
      );
    }
    return SingleChildScrollView(child: _buildWeatherView(weather));
  }

  Widget _buildApiKeyNeeded() {
    return Center(
      child: Card(
        color: Colors.white.withValues(alpha: 0.92),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.key, size: 52, color: Colors.orange),
              SizedBox(height: 14),
              Text(
                'API Key Needed',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10),
              Text(
                'This app uses the free OpenWeatherMap API.\n\n'
                '1. Sign up free at openweathermap.org\n'
                '2. Open home.openweathermap.org/api_keys\n'
                '3. Copy your API key\n'
                '4. Paste it into OPENWEATHER_API_KEY at the top of '
                'lib/main.dart\n'
                '5. Run the app again (new keys may take up to 2 hours '
                'to activate)\n\n'
                'Then Vehari weather will load automatically, and you '
                'can search any city.',
                style: TextStyle(fontSize: 15, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return Center(
      child: Card(
        color: Colors.white.withValues(alpha: 0.92),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.error_outline, size: 52, color: Colors.red),
              const SizedBox(height: 14),
              const Text(
                'Oops!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _fetchWeather(
                  _searchController.text.trim().isEmpty
                      ? kDefaultCity
                      : _searchController.text.trim(),
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherView(Weather weather) {
    final location = weather.country.isEmpty
        ? weather.cityName
        : '${weather.cityName}, ${weather.country}';
    return Column(
      children: <Widget>[
        Text(
          location,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 34,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _capitalize(weather.description),
          style: const TextStyle(color: Colors.white70, fontSize: 18),
        ),
        Image.network(
          weather.iconUrl,
          width: 160,
          height: 160,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.cloud,
            size: 120,
            color: Colors.white,
          ),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const SizedBox(
              width: 160,
              height: 160,
              child: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            );
          },
        ),
        Text(
          '${weather.temperature.toStringAsFixed(1)}°C',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 64,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          'Feels like ${weather.feelsLike.toStringAsFixed(1)}°C'
          '   •   ${weather.condition}',
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
        const SizedBox(height: 24),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.9,
          children: <Widget>[
            _detailCard(
              Icons.water_drop,
              'Humidity',
              '${weather.humidity}%',
            ),
            _detailCard(
              Icons.air,
              'Wind Speed',
              '${weather.windSpeed.toStringAsFixed(1)} m/s',
            ),
            _detailCard(
              Icons.speed,
              'Pressure',
              '${weather.pressure} hPa',
            ),
            _detailCard(
              Icons.thermostat,
              'Min / Max',
              '${weather.tempMin.toStringAsFixed(1)}° / '
                  '${weather.tempMax.toStringAsFixed(1)}°C',
            ),
            _detailCard(
              Icons.wb_sunny,
              'Sunrise',
              _formatTime(weather.sunrise),
            ),
            _detailCard(
              Icons.nightlight_round,
              'Sunset',
              _formatTime(weather.sunset),
            ),
          ],
        ),
      ],
    );
  }

  Widget _detailCard(IconData icon, String label, String value) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: <Widget>[
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
