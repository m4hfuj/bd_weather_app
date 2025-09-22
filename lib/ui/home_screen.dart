import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/weather_models.dart';
import '../providers/weather_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final pos = await ref.read(currentPositionProvider.future);
        await ref.read(weatherControllerProvider.notifier).loadByCoordinates(pos.latitude, pos.longitude);
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (value.trim().isNotEmpty) {
        ref.read(weatherControllerProvider.notifier).loadByCity(value.trim());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(weatherControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bangladesh Weather'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            final selected = state.selectedCity;
            if (selected != null) {
              await ref.read(weatherControllerProvider.notifier).loadByCoordinates(selected.latitude, selected.longitude);
            } else {
              try {
                final pos = await ref.read(currentPositionProvider.future);
                await ref.read(weatherControllerProvider.notifier).loadByCoordinates(pos.latitude, pos.longitude);
              } catch (_) {}
            }
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search Bangladeshi city (e.g., Dhaka)',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              _buildCurrentCard(context, state.current),
              const SizedBox(height: 16),
              _buildForecast(state.forecast),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentCard(BuildContext context, AsyncValue<CurrentWeather> current) {
    return current.when(
      loading: () => _skeleton(height: 140),
      error: (e, _) => _errorCard(e.toString()),
      data: (data) {
        final temp = data.temperatureC.toStringAsFixed(1);
        final wind = data.windSpeedKph.toStringAsFixed(0);
        final code = data.weatherCode;
        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                _weatherEmoji(code, size: 56),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$temp°C', style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(_describeCode(code), style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(spacing: 16, children: [
                        Row(children: [const Icon(Icons.opacity, size: 18), const SizedBox(width: 4), Text('${data.humidityPercent}%')]),
                        Row(children: [const Icon(Icons.air, size: 18), const SizedBox(width: 4), Text('$wind km/h')]),
                      ]),
                    ],
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildForecast(AsyncValue<ForecastResponse> forecast) {
    return forecast.when(
      loading: () => _skeleton(height: 180),
      error: (e, _) => _errorCard(e.toString()),
      data: (data) {
        final df = DateFormat('EEE, MMM d');
        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.0, vertical: 4),
                  child: Text('Next days', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
                const Divider(height: 1),
                ...data.days.map((d) => ListTile(
                  leading: _weatherEmoji(d.weatherCode),
                  title: Text(df.format(d.date)),
                  trailing: Text('${d.tempMinC.toStringAsFixed(0)}° / ${d.tempMaxC.toStringAsFixed(0)}°'),
                )),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _skeleton({double height = 120}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  Widget _errorCard(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }

  String _describeCode(int code) {
    // Simplified mapping for demo purposes
    if (code == 0) return 'Clear';
    if ([1, 2, 3].contains(code)) return 'Partly cloudy';
    if ([45, 48].contains(code)) return 'Fog';
    if ([51, 53, 55, 61, 63, 65, 80, 81, 82].contains(code)) return 'Rain';
    if ([71, 73, 75, 77, 85, 86].contains(code)) return 'Snow';
    if ([95, 96, 99].contains(code)) return 'Thunderstorm';
    return 'Unknown';
  }

  Widget _weatherEmoji(int code, {double size = 28}) {
    String emoji = '☁️';
    if (code == 0) emoji = '☀️';
    else if ([1, 2, 3].contains(code)) emoji = '⛅';
    else if ([45, 48].contains(code)) emoji = '🌫️';
    else if ([51, 53, 55, 61, 63, 65, 80, 81, 82].contains(code)) emoji = '🌧️';
    else if ([71, 73, 75, 77, 85, 86].contains(code)) emoji = '🌨️';
    else if ([95, 96, 99].contains(code)) emoji = '⛈️';
    return Text(emoji, style: TextStyle(fontSize: size));
  }
}


