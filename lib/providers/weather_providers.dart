import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../models/weather_models.dart';
import '../services/open_meteo_service.dart';

final meteoServiceProvider = Provider<OpenMeteoService>((ref) => OpenMeteoService());

final locationPermissionProvider = FutureProvider<bool>((ref) async {
  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  final serviceEnabled = await Geolocator.isLocationServiceEnabled();
  return serviceEnabled && (permission == LocationPermission.always || permission == LocationPermission.whileInUse);
});

final currentPositionProvider = FutureProvider<Position>((ref) async {
  final ok = await ref.watch(locationPermissionProvider.future);
  if (!ok) throw Exception('Location permission denied or service disabled');
  return Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
  );
});

class WeatherState {
  final AsyncValue<CurrentWeather> current;
  final AsyncValue<ForecastResponse> forecast;
  final CityLocation? selectedCity;

  const WeatherState({
    required this.current,
    required this.forecast,
    required this.selectedCity,
  });

  WeatherState copyWith({
    AsyncValue<CurrentWeather>? current,
    AsyncValue<ForecastResponse>? forecast,
    CityLocation? selectedCity,
  }) {
    return WeatherState(
      current: current ?? this.current,
      forecast: forecast ?? this.forecast,
      selectedCity: selectedCity ?? this.selectedCity,
    );
  }
}

class WeatherController extends Notifier<WeatherState> {
  late final OpenMeteoService service;

  @override
  WeatherState build() {
    service = ref.read(meteoServiceProvider);
    return const WeatherState(
      current: AsyncLoading(),
      forecast: AsyncLoading(),
      selectedCity: null,
    );
  }

  Future<void> loadByCoordinates(double lat, double lon) async {
    state = state.copyWith(current: const AsyncLoading(), forecast: const AsyncLoading());
    try {
      final current = await service.fetchCurrentWeather(latitude: lat, longitude: lon);
      final forecast = await service.fetchDailyForecast(latitude: lat, longitude: lon, days: 5);
      state = state.copyWith(current: AsyncData(current), forecast: AsyncData(forecast));
    } catch (e, st) {
      state = state.copyWith(current: AsyncError(e, st), forecast: AsyncError(e, st));
    }
  }

  Future<void> loadByCity(String city) async {
    state = state.copyWith(current: const AsyncLoading(), forecast: const AsyncLoading());
    try {
      final loc = await service.searchCityInBangladesh(city);
      if (loc == null) {
        throw Exception('City not found in Bangladesh');
      }
      state = state.copyWith(selectedCity: loc);
      await loadByCoordinates(loc.latitude, loc.longitude);
    } catch (e, st) {
      state = state.copyWith(current: AsyncError(e, st), forecast: AsyncError(e, st));
    }
  }
}

final weatherControllerProvider = NotifierProvider<WeatherController, WeatherState>(WeatherController.new);


