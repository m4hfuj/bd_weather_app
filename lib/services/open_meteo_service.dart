import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_models.dart';

class OpenMeteoService {
  static const String _baseUrl = 'https://api.open-meteo.com/v1/forecast';
  static const String _geocodeUrl = 'https://geocoding-api.open-meteo.com/v1/search';

  Future<CityLocation?> searchCityInBangladesh(String query) async {
    final uri = Uri.parse('$_geocodeUrl?name=${Uri.encodeQueryComponent(query)}&country=BD&count=1&language=en&format=json');
    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Failed to search city');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final results = (data['results'] as List?) ?? [];
    if (results.isEmpty) return null;
    final first = results.first as Map<String, dynamic>;
    return CityLocation(
      name: first['name'] as String,
      latitude: (first['latitude'] as num).toDouble(),
      longitude: (first['longitude'] as num).toDouble(),
      admin1: first['admin1'] as String?,
    );
  }

  Future<CurrentWeather> fetchCurrentWeather({required double latitude, required double longitude}) async {
    final uri = Uri.parse('$_baseUrl?latitude=$latitude&longitude=$longitude&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code&timezone=auto');
    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Failed to load current weather');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final current = data['current'] as Map<String, dynamic>;
    return CurrentWeather.fromJson(current);
  }

  Future<ForecastResponse> fetchDailyForecast({required double latitude, required double longitude, int days = 5}) async {
    final uri = Uri.parse('$_baseUrl?latitude=$latitude&longitude=$longitude&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=$days&timezone=auto');
    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Failed to load forecast');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final daily = data['daily'] as Map<String, dynamic>;
    final List dates = daily['time'] as List;
    final List maxes = daily['temperature_2m_max'] as List;
    final List mins = daily['temperature_2m_min'] as List;
    final List codes = daily['weather_code'] as List;
    final items = <DailyForecastItem>[];
    for (int i = 0; i < dates.length; i++) {
      items.add(
        DailyForecastItem(
          date: DateTime.parse(dates[i] as String),
          tempMaxC: (maxes[i] as num).toDouble(),
          tempMinC: (mins[i] as num).toDouble(),
          weatherCode: (codes[i] as num).toInt(),
        ),
      );
    }
    return ForecastResponse(days: items);
  }
}


