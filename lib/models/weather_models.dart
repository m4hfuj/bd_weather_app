class CurrentWeather {
  final double temperatureC;
  final int weatherCode;
  final int humidityPercent;
  final double windSpeedKph;

  const CurrentWeather({
    required this.temperatureC,
    required this.weatherCode,
    required this.humidityPercent,
    required this.windSpeedKph,
  });

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    return CurrentWeather(
      temperatureC: (json['temperature_2m'] as num).toDouble(),
      weatherCode: (json['weather_code'] as num).toInt(),
      humidityPercent: (json['relative_humidity_2m'] as num).toInt(),
      windSpeedKph: ((json['wind_speed_10m'] as num).toDouble()) * 3.6,
    );
  }
}

class DailyForecastItem {
  final DateTime date;
  final double tempMaxC;
  final double tempMinC;
  final int weatherCode;

  const DailyForecastItem({
    required this.date,
    required this.tempMaxC,
    required this.tempMinC,
    required this.weatherCode,
  });
}

class ForecastResponse {
  final List<DailyForecastItem> days;

  const ForecastResponse({required this.days});
}

class CityLocation {
  final String name;
  final double latitude;
  final double longitude;
  final String? admin1;

  const CityLocation({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.admin1,
  });
}


