# Weather App in Flutter — Assignment 3

**Course:** CSC303 Mobile Application Development
**Student:** Rahim Ahmad
**Roll Number:** SP24-BCS-143
**Program / Semester:** BS Computer Science, Semester 6th, Section A
**University:** COMSATS University Vehari

A Flutter weather app that fetches **real-time weather** for any city from the
**OpenWeatherMap API** using the `http` package, and displays it in an
attractive gradient UI whose colours change with the weather condition.

> **Important:** No API key is included in this repository — never commit
> a real key to a public GitHub repo. Until you paste your own free
> OpenWeatherMap API key (steps below), the app runs in **demo mode**: it
> shows clearly-labelled **sample** weather (yellow banner: "Demo data —
> add your OpenWeatherMap API key") for Vehari, Lahore, Karachi,
> Islamabad, Multan and London. Sample values are **not live weather**.
> Paste a real key and the same screens show live data for any city.

---

## Features (mapped to assignment requirements)

| Requirement | How it is implemented |
|---|---|
| Search bar for city | Rounded search field + search button at the top (`lib/main.dart`); pressing Enter/Search also works |
| Fetch real-time weather via `http` | `WeatherService.fetchWeather()` in `lib/weather_service.dart` calls `https://api.openweathermap.org/data/2.5/weather?q=<city>&appid=<key>&units=metric` |
| Display temperature | Large `°C` temperature (metric units) |
| Condition / description | e.g. "Clear" + "Clear sky" under the city name |
| City name (+ country) | e.g. "Vehari, PK" from the API response |
| Weather icon via network image | `Image.network('https://openweathermap.org/img/wn/<icon>@4x.png')` with loading + error fallback |
| Feels-like temperature | Shown under the main temperature |
| Humidity, wind speed, pressure | Detail cards grid (%, m/s, hPa) |
| Min / max temperature | Detail card (°C / °C) |
| Sunrise / sunset | Detail cards, converted from Unix timestamps |
| Attractive gradient UI | Full-screen `LinearGradient` + smooth `AnimatedContainer` transition |
| Gradient changes with condition | Clear = orange, Clouds = grey-blue, Rain/Drizzle = deep blue, Thunderstorm = dark grey, Snow = pale blue, Mist/Fog/Haze = soft grey, Night (icon ends in `n`) = dark blue |
| Loading indicator | `CircularProgressIndicator` with "Fetching weather..." while the API call runs |
| Error: invalid city (404) | Friendly card: *City "X" not found. Please check the spelling…* with Try Again |
| Error: no internet / network | `SocketException` / `ClientException` / timeout → friendly message card |
| Error: invalid API key (401) | Message explaining the key may be wrong or still activating |
| Empty search validation | SnackBar: "Please enter a city name first." |
| Default city on start | **Vehari** loads automatically in `initState()` |
| Demo mode (no key yet) | Labelled sample weather for 6 demo cities (`DemoWeather` in `lib/weather_service.dart`, `isDemo` flag in the model); searching another city explains demo mode instead of faking data. Real API path is unchanged once a key is pasted |
| API key placeholder | `const String OPENWEATHER_API_KEY = 'PASTE_YOUR_API_KEY_HERE';` at the top of `lib/main.dart`; if unchanged, the app shows an in-app "API Key Needed" guide instead of crashing |
| Clean organised code | `lib/main.dart` (UI), `lib/weather_service.dart` (networking), `lib/weather_model.dart` (JSON model) |

---

## How to get a FREE OpenWeatherMap API key

1. Go to <https://openweathermap.org> and click **Sign up** (free account).
2. Verify your email if asked, then sign in.
3. Open your API keys page: <https://home.openweathermap.org/api_keys>
4. Copy the **default key** shown there (or click *Create key*, name it
   e.g. `weather-app`, and copy the new key).
5. Open `lib/main.dart` and paste the key into the constant at the top:

   ```dart
   const String OPENWEATHER_API_KEY = 'your_copied_key_here';
   ```

6. Save the file and run the app again.
7. **Activation wait:** a brand-new key can take up to **~2 hours** to become
   active. If you see an "Invalid API key" (401) message right after signing
   up, wait a while and try again — the key is usually fine.

The free plan is more than enough for this assignment (current weather for
any city). Keep your key private: do not push it to a public GitHub
repository — replace it with the placeholder before committing.

---

## How to run

The `android/` platform folder **is included** (app label "Weather App",
`INTERNET` permission already added to
`android/app/src/main/AndroidManifest.xml`).

```bash
cd "Assignment 3"
flutter pub get
flutter run          # demo mode works immediately, no key needed
```

For **live** weather: paste your API key into `OPENWEATHER_API_KEY` at
the top of `lib/main.dart` (steps above), save, and run again on an
emulator/device with internet. The demo banner disappears automatically.

## Project structure

```
Assignment 3/
├── lib/
│   ├── main.dart            # UI, search, gradient, states (loading/error/data)
│   ├── weather_service.dart # http call to OpenWeatherMap + error mapping
│   └── weather_model.dart   # Weather class + fromJson parsing
├── android/                 # Android platform folder (INTERNET permission set)
├── test/capture_test.dart   # Golden screenshot captures + unit tests
├── pubspec.yaml             # http + cupertino_icons dependencies
├── README.md
└── screenshots/             # Real captures of the app UI (see note below)
```

**GitHub:** upload this project inside a folder named **`Assignment 3`** in
the course repository, matching the assignment number.

---

## Screenshots

The images in `screenshots/` are **real captures of the actual app UI**,
rendered by golden tests (`test/capture_test.dart`, phone size 390×844)
in demo mode — so the yellow "Demo data" banner is visible and the values
are sample data, not live weather: `01-home-vehari`, `02-search-city`
(Lahore), `03-rainy-weather` (London), `04-loading`,
`05-demo-city-not-available`, `06-empty-search-validation`.
Regenerate with `flutter test --update-goldens`. After pasting your own
API key, take fresh screenshots on your emulator/phone showing live
weather for the final submission.

---

## Viva points (likely questions)

- **What is an API?** A contract that lets our app request data from a
  server. Here we send an HTTP GET to OpenWeatherMap and receive JSON.
- **Why `units=metric`?** So temperature comes back in Celsius (default is
  Kelvin).
- **JSON parsing:** `jsonDecode(response.body)` converts the JSON string to
  a Dart `Map`; `Weather.fromJson()` then reads typed fields (`main.temp`,
  `weather[0].description`, `wind.speed`, `sys.country`, …). Numbers are
  cast with `as num` then `.toDouble()` because JSON may send `30` or `30.5`.
- **async/await:** Network calls take time, so `fetchWeather` returns a
  `Future<Weather>`; `await` pauses only that function, not the UI.
- **setState:** The page is a `StatefulWidget`. `setState()` updates
  `_isLoading`, `_weather` or `_errorMessage` and tells Flutter to rebuild,
  which is how loading → result/error screens switch.
- **Error handling:** Status codes are checked explicitly — 200 = success,
  404 = city not found, 401 = bad/inactive key — and `SocketException` /
  `TimeoutException` cover no-internet and slow-network cases. Each becomes
  a friendly message instead of a crash. `mounted` is checked after `await`
  before calling `setState`.
- **Why split into 3 files?** Separation of concerns: model (data), service
  (network), main (UI). Easier to read, test and explain.
- **Weather icon:** The API returns an icon code like `01d`; the image URL
  is `https://openweathermap.org/img/wn/01d@4x.png`, loaded with
  `Image.network`. The trailing `d`/`n` also tells day vs night.
- **Gradient logic:** A `switch` on the condition string returns different
  gradient colours; `AnimatedContainer` animates the change smoothly.
- **Default city:** `initState()` calls `_fetchWeather('Vehari')` once when
  the page is created.
- **API key safety:** Keys should not be committed to public repos; here a
  placeholder constant is used and each student pastes their own free key.

## Honest limitations

- Live weather needs **your own free OpenWeatherMap API key** pasted into
  `lib/main.dart`, plus an **internet connection**; without a key the app
  shows labelled demo/sample weather for 6 cities only.
- A new API key may take up to ~2 hours to activate (401 errors until then).
- Shows **current weather only** (no hourly/weekly forecast) — that is the
  scope of this assignment and the free Current Weather endpoint.
- Sunrise/sunset times are shown in the device's local timezone.
- `screenshots/` are golden-test captures of the real app UI in demo
  mode, not phone screenshots of live weather — replace them after
  pasting your key and running the app.
