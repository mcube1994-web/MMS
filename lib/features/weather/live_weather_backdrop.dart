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
    if (value >= 95 || (value >= 80 && value <= 82)) {
      return const [
        Color(0xFF17243A),
        Color(0xFF302D50),
        Color(0xFF090F20),
      ];
    }
    if (value >= 45 && value <= 67) {
      return const [
        Color(0xFF1C3449),
        Color(0xFF253D55),
        Color(0xFF10182B),
      ];
    }
    if (value >= 71 && value <= 86) {
      return const [
        Color(0xFF31475A),
        Color(0xFF293B54),
        Color(0xFF111A2B),
      ];
    }
    return day
        ? const [Color(0xFF12324A), Color(0xFF244C65), Color(0xFF171D37)]
        : const [Color(0xFF080F20), Color(0xFF151B38), Color(0xFF090D19)];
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
