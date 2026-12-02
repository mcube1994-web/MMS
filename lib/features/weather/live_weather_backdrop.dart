import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class LiveWeatherBackdrop extends StatefulWidget {
  const LiveWeatherBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<LiveWeatherBackdrop> createState() => _LiveWeatherBackdropState();
}

class _LiveWeatherBackdropState extends State<LiveWeatherBackdrop>
    with WidgetsBindingObserver {
  Timer? timer;
  String condition = 'Tap for local weather';
  int? code;
  bool day = true;
  bool loading = false;
  bool _refreshing = false;
  double? temp;
  DateTime? _lastRefresh;

  String get period {
    final hour = DateTime.now().hour;
    if (hour < 5) return 'MIDNIGHT';
    if (hour < 11) return 'MORNING';
    if (hour < 14) return 'NOON';
    if (hour < 17) return 'AFTERNOON';
    if (hour < 20) return 'EVENING';
    return 'NIGHT';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Read weather only when permission was already granted. Never prompt on launch.
    refresh();
    timer = Timer.periodic(const Duration(hours: 2), (_) => refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh({bool requestPermission = false}) async {
    if (_refreshing) return;
    final last = _lastRefresh;
    if (!requestPermission && last != null &&
        DateTime.now().difference(last) < const Duration(hours: 2)) {
      return;
    }
    _refreshing = true;
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        if (mounted) {
          setState(() {
            condition = 'Tap for local weather';
            loading = false;
          });
        }
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        if (requestPermission) await Geolocator.openAppSettings();
        if (mounted) {
          setState(() {
            condition = 'Enable location in app settings';
            loading = false;
          });
        }
        return;
      }

      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          setState(() {
            condition = 'Location service is off';
            loading = false;
          });
        }
        return;
      }

      if (mounted) setState(() => loading = true);
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 12),
        ),
      );
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${position.latitude}',
        'longitude': '${position.longitude}',
        'current': 'temperature_2m,is_day,weather_code',
        'timezone': 'auto',
      });
      final response =
          await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw Exception('Weather request failed');
      }

      final current = (jsonDecode(response.body) as Map<String, dynamic>)['current']
          as Map<String, dynamic>;
      final weatherCode = (current['weather_code'] as num).toInt();
      _lastRefresh = DateTime.now();
      if (mounted) {
        setState(() {
          code = weatherCode;
          day = (current['is_day'] as num).toInt() == 1;
          temp = (current['temperature_2m'] as num).toDouble();
          condition = label(weatherCode);
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          condition = 'Weather offline · local scene';
          loading = false;
        });
      }
    } finally {
      _refreshing = false;
    }
  }

  String label(int value) {
    if (value == 0) return 'Clear';
    if (value <= 3) return 'Cloudy';
    if (value <= 48) return 'Fog';
    if (value <= 67) return 'Rain';
    if (value <= 77) return 'Snow';
    if (value <= 82) return 'Showers';
    if (value <= 86) return 'Snow showers';
    return 'Thunderstorm';
  }

  List<Color> get colors {
    final value = code ?? -1;
    final base = switch (period) {
      'MIDNIGHT' => const [Color(0xFF050914), Color(0xFF10152E), Color(0xFF080D1A)],
      'MORNING' => const [Color(0xFF28516A), Color(0xFF47758A), Color(0xFF182A48)],
      'NOON' => const [Color(0xFF17445C), Color(0xFF32677A), Color(0xFF1A3152)],
      'AFTERNOON' => const [Color(0xFF17364D), Color(0xFF4B526F), Color(0xFF1B2340)],
      'EVENING' => const [Color(0xFF422B4D), Color(0xFF71465B), Color(0xFF171D39)],
      _ => const [Color(0xFF10172D), Color(0xFF292443), Color(0xFF080D1B)],
    };
    if (value >= 95 || (value >= 80 && value <= 82)) {
      return [base[0].withBlue(0.20), base[1], base[2]];
    }
    if (value >= 45 && value <= 67) {
      return [base[0].withBlue(0.25), base[1].withBlue(0.35), base[2]];
    }
    if (value >= 71 && value <= 86) {
      return [base[0], base[1].withBlue(0.35), base[2]];
    }
    return base;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final weatherText = loading
        ? 'WEATHER…'
        : temp == null
            ? condition.toUpperCase()
            : '${temp!.round()}° · ${condition.toUpperCase()}';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 900),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          widget.child,
          Positioned(
            right: 18,
            top: 4,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: loading
                    ? null
                    : () => refresh(requestPermission: true),
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(period, style: const TextStyle(fontSize: 8, letterSpacing: 1.1, color: Color(0xFFE7CB93), fontWeight: FontWeight.w800)),
                      const SizedBox(width: 7),
                      const Icon(
                        Icons.cloud_outlined,
                        size: 13,
                        color: Color(0xFFE7CB93),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        weatherText,
                        style: const TextStyle(
                          fontSize: 9,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
