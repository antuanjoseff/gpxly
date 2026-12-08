import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:strack_rec/models/alarm_progress.dart';
import 'package:strack_rec/notifiers/helpers/alarm_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 1. Primer definim l'enum fora de la classe (o importa'l si ja el tens en un fitxer de models)
enum AltitudeViewMode { accumulated, absolute }

class FitaWaypoint {
  const FitaWaypoint({
    required this.latitude,
    required this.longitude,
    required this.meters,
    this.reached = false,
  });

  final double latitude;
  final double longitude;
  final double meters;
  final bool reached;

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'meters': meters,
    'reached': reached,
  };

  factory FitaWaypoint.fromJson(Map<String, dynamic> json) => FitaWaypoint(
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    meters: (json['meters'] as num).toDouble(),
    reached: json['reached'] as bool? ?? false,
  );
}

class AlarmSettings {
  final bool distanceEnabled;
  final double distanceMeters;

  // Altitud Desnivel (Acumulado)
  final bool accEnabled;
  final double accMeters;
  final bool accDownEnabled;
  final double accDownMeters;

  // Altitud Cotes (Absoluto)
  final bool cotaEnabled;
  final double cotaMeters;

  final bool timeEnabled;
  final int timeSeconds;
  final double volume;
  final int distanceAlarmCount;
  final int accAlarmCount;
  final int accDownAlarmCount;
  final int cotaAlarmCount;
  final int timeAlarmCount;

  // Fita (Waypoint alarm)
  final bool fitaEnabled;
  final double? fitaLatitude;
  final double? fitaLongitude;
  final double fitaMeters;
  final List<FitaWaypoint> fitaWaypoints;
  final int fitaAlarmCount;
  final bool fitaReached;

  final AltitudeViewMode currentViewMode;

  const AlarmSettings({
    this.distanceEnabled = false,
    this.distanceMeters = 100.0,
    this.accEnabled = false,
    this.accMeters = 100.0,
    this.accDownEnabled = false,
    this.accDownMeters = 100.0,
    this.cotaEnabled = false,
    this.cotaMeters = 500.0,
    this.timeEnabled = false,
    this.timeSeconds = 60,
    this.volume = 1.0,
    this.distanceAlarmCount = 0,
    this.accAlarmCount = 0,
    this.accDownAlarmCount = 0,
    this.cotaAlarmCount = 0,
    this.timeAlarmCount = 0,
    this.fitaEnabled = false,
    this.fitaLatitude,
    this.fitaLongitude,
    this.fitaMeters = 50.0,
    this.fitaWaypoints = const [],
    this.fitaAlarmCount = 0,
    this.fitaReached = false,
    // Per defecte obrim desnivell
    this.currentViewMode = AltitudeViewMode.accumulated,
  });

  AlarmSettings copyWith({
    bool? distanceEnabled,
    double? distanceMeters,
    bool? accEnabled,
    double? accMeters,
    bool? accDownEnabled,
    double? accDownMeters,
    bool? cotaEnabled,
    double? cotaMeters,
    bool? timeEnabled,
    int? timeSeconds,
    double? volume,
    int? distanceAlarmCount,
    int? accAlarmCount,
    int? accDownAlarmCount,
    int? cotaAlarmCount,
    int? timeAlarmCount,
    bool? fitaEnabled,
    double? fitaLatitude,
    double? fitaLongitude,
    double? fitaMeters,
    List<FitaWaypoint>? fitaWaypoints,
    bool clearFitaLocation = false,
    int? fitaAlarmCount,
    bool? fitaReached,
    AltitudeViewMode? currentViewMode,
  }) {
    return AlarmSettings(
      distanceEnabled: distanceEnabled ?? this.distanceEnabled,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      accEnabled: accEnabled ?? this.accEnabled,
      accMeters: accMeters ?? this.accMeters,
      accDownEnabled: accDownEnabled ?? this.accDownEnabled,
      accDownMeters: accDownMeters ?? this.accDownMeters,
      cotaEnabled: cotaEnabled ?? this.cotaEnabled,
      cotaMeters: cotaMeters ?? this.cotaMeters,
      timeEnabled: timeEnabled ?? this.timeEnabled,
      timeSeconds: timeSeconds ?? this.timeSeconds,
      volume: volume ?? this.volume,
      distanceAlarmCount: distanceAlarmCount ?? this.distanceAlarmCount,
      accAlarmCount: accAlarmCount ?? this.accAlarmCount,
      accDownAlarmCount: accDownAlarmCount ?? this.accDownAlarmCount,
      cotaAlarmCount: cotaAlarmCount ?? this.cotaAlarmCount,
      timeAlarmCount: timeAlarmCount ?? this.timeAlarmCount,
      fitaEnabled: fitaEnabled ?? this.fitaEnabled,
      fitaLatitude: clearFitaLocation
          ? null
          : fitaLatitude ?? this.fitaLatitude,
      fitaLongitude: clearFitaLocation
          ? null
          : fitaLongitude ?? this.fitaLongitude,
      fitaMeters: fitaMeters ?? this.fitaMeters,
      fitaWaypoints: fitaWaypoints ?? this.fitaWaypoints,
      fitaAlarmCount: fitaAlarmCount ?? this.fitaAlarmCount,
      fitaReached: fitaReached ?? this.fitaReached,
      currentViewMode: currentViewMode ?? this.currentViewMode,
    );
  }
}

// ───────────────────────────────────────────────
// PROVIDER GLOBAL DEL MOTOR D’ALARMES
// ───────────────────────────────────────────────

final alarmEngineProvider = Provider<AlarmEngine>((ref) {
  return AlarmEngine(ref);
});

// ───────────────────────────────────────────────
// NOTIFIER
// ───────────────────────────────────────────────
class AlarmSettingsNotifier extends Notifier<AlarmSettings> {
  late final Future<void> initialized;

  @override
  AlarmSettings build() {
    initialized = _loadFromPrefs();
    return const AlarmSettings();
  }

  bool _anyEnabled(AlarmSettings s) {
    return s.distanceEnabled ||
        s.accEnabled ||
        s.accDownEnabled ||
        s.cotaEnabled ||
        s.timeEnabled ||
        s.fitaEnabled;
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    // Llegim l'index de l'enum (0 per desnivell, 1 per cotes)
    final viewIndex = prefs.getInt('alarm_altitude_view_mode') ?? 0;
    final savedViewMode = AltitudeViewMode
        .values[viewIndex.clamp(0, AltitudeViewMode.values.length - 1)];

    state = AlarmSettings(
      distanceEnabled: prefs.getBool('alarm_distance_enabled') ?? false,
      distanceMeters: prefs.getDouble('alarm_distance_meters') ?? 100.0,
      accEnabled: prefs.getBool('alarm_acc_enabled') ?? false,
      accMeters: prefs.getDouble('alarm_acc_meters') ?? 100.0,
      accDownEnabled: prefs.getBool('alarm_acc_down_enabled') ?? false,
      accDownMeters: prefs.getDouble('alarm_acc_down_meters') ?? 100.0,
      cotaEnabled: prefs.getBool('alarm_cota_enabled') ?? false,
      cotaMeters: prefs.getDouble('alarm_cota_meters') ?? 500.0,
      timeEnabled: prefs.getBool('alarm_time_enabled') ?? false,
      timeSeconds: prefs.getInt('alarm_time_seconds') ?? 60,
      volume: (prefs.getDouble('alarm_volume') ?? 1.0).clamp(0.0, 1.0),
      fitaEnabled: prefs.getBool('alarm_fita_enabled') ?? false,
      fitaLatitude: prefs.getDouble('alarm_fita_latitude'),
      fitaLongitude: prefs.getDouble('alarm_fita_longitude'),
      fitaMeters: prefs.getDouble('alarm_fita_meters') ?? 50.0,
      fitaWaypoints: _loadFitaWaypoints(prefs),
      fitaReached: prefs.getBool('alarm_fita_reached') ?? false,
      currentViewMode: savedViewMode,
    );

    ref.read(alarmEngineProvider).sounds.setVolume(state.volume);

    if (_anyEnabled(state)) {
      await ref.read(alarmEngineProvider).start();
    }
  }

  List<FitaWaypoint> _loadFitaWaypoints(SharedPreferences prefs) {
    final stored = prefs.getString('alarm_fita_waypoints');
    if (stored != null) {
      try {
        return (jsonDecode(stored) as List<dynamic>)
            .map(
              (item) =>
                  FitaWaypoint.fromJson(Map<String, dynamic>.from(item as Map)),
            )
            .toList();
      } on FormatException catch (error) {
        debugPrint('Error loading fita waypoints: $error');
      } on TypeError catch (error) {
        debugPrint('Error loading fita waypoints: $error');
      }
    }

    final latitude = prefs.getDouble('alarm_fita_latitude');
    final longitude = prefs.getDouble('alarm_fita_longitude');
    if (latitude == null || longitude == null) return const [];
    return [
      FitaWaypoint(
        latitude: latitude,
        longitude: longitude,
        meters: prefs.getDouble('alarm_fita_meters') ?? 50.0,
      ),
    ];
  }

  // Guardem la configuració i també si cada alarma està activa.
  Future<void> _saveToPrefs() async {
    final settings = state;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('alarm_distance_enabled', settings.distanceEnabled);
    await prefs.setDouble('alarm_distance_meters', settings.distanceMeters);
    await prefs.setBool('alarm_acc_enabled', settings.accEnabled);
    await prefs.setDouble('alarm_acc_meters', settings.accMeters);
    await prefs.setBool('alarm_acc_down_enabled', settings.accDownEnabled);
    await prefs.setDouble('alarm_acc_down_meters', settings.accDownMeters);
    await prefs.setBool('alarm_cota_enabled', settings.cotaEnabled);
    await prefs.setDouble('alarm_cota_meters', settings.cotaMeters);
    await prefs.setBool('alarm_time_enabled', settings.timeEnabled);
    await prefs.setInt('alarm_time_seconds', settings.timeSeconds);
    await prefs.setDouble('alarm_volume', settings.volume);
    await prefs.setBool('alarm_fita_enabled', settings.fitaEnabled);
    await prefs.setString(
      'alarm_fita_waypoints',
      jsonEncode(
        settings.fitaWaypoints.map((point) => point.toJson()).toList(),
      ),
    );
    if (settings.fitaLatitude != null) {
      await prefs.setDouble('alarm_fita_latitude', settings.fitaLatitude!);
    } else {
      await prefs.remove('alarm_fita_latitude');
    }
    if (settings.fitaLongitude != null) {
      await prefs.setDouble('alarm_fita_longitude', settings.fitaLongitude!);
    } else {
      await prefs.remove('alarm_fita_longitude');
    }
    await prefs.setDouble('alarm_fita_meters', settings.fitaMeters);
    await prefs.setBool('alarm_fita_reached', settings.fitaReached);
    await prefs.setInt(
      'alarm_altitude_view_mode',
      settings.currentViewMode.index,
    );
  }

  void _handleEngineTransition(bool before, bool after) {
    final engine = ref.read(alarmEngineProvider);
    if (!before && after) {
      engine.start();
    } else if (before && !after) {
      engine.stop();
    }
  }

  // --- SETTERS ---

  void setDistanceAlarm(bool enabled, double meters) {
    final before = _anyEnabled(state);
    final wasActive = state.distanceEnabled;
    state = state.copyWith(
      distanceEnabled: enabled,
      distanceMeters: meters,
      distanceAlarmCount: enabled ? state.distanceAlarmCount : 0,
    );
    _saveToPrefs();
    _handleEngineTransition(before, _anyEnabled(state));
    if (!wasActive && enabled) {
      ref.read(alarmEngineProvider).resetDistance();
    }
  }

  void setAccAlarm(bool enabled, double meters) {
    final before = _anyEnabled(state);
    final wasActive = state.accEnabled; // Guardem si ja estava activa

    state = state.copyWith(
      accEnabled: enabled,
      accMeters: meters,
      accAlarmCount: enabled ? state.accAlarmCount : 0,
    );
    _saveToPrefs();

    // 🔥 Millora: Si el valor ha canviat i l'alarma ja estava activa,
    // reiniciem el motor per netejar els acumuladors vells
    if (wasActive && enabled) {
      ref.read(alarmEngineProvider).stop();
      ref.read(alarmEngineProvider).start();
    } else {
      _handleEngineTransition(before, _anyEnabled(state));
    }
  }

  void setAccDownAlarm(bool enabled, double meters) {
    final before = _anyEnabled(state);
    final wasActive = state.accDownEnabled;

    state = state.copyWith(
      accDownEnabled: enabled,
      accDownMeters: meters,
      accDownAlarmCount: enabled ? state.accDownAlarmCount : 0,
    );
    _saveToPrefs();

    if (wasActive && enabled) {
      ref.read(alarmEngineProvider).stop();
      ref.read(alarmEngineProvider).start();
    } else {
      _handleEngineTransition(before, _anyEnabled(state));
    }
  }

  void setCotaAlarm(bool enabled, double meters) {
    final before = _anyEnabled(state);
    final wasActive = state.cotaEnabled;

    state = state.copyWith(
      cotaEnabled: enabled,
      cotaMeters: meters,
      cotaAlarmCount: enabled ? state.cotaAlarmCount : 0,
    );
    _saveToPrefs();

    if (wasActive && enabled) {
      ref.read(alarmEngineProvider).stop();
      ref.read(alarmEngineProvider).start();
    } else {
      _handleEngineTransition(before, _anyEnabled(state));
    }
  }

  void setTimeAlarm(bool enabled, int seconds) {
    final before = _anyEnabled(state);
    final wasActive = state.timeEnabled;
    state = state.copyWith(
      timeEnabled: enabled,
      timeSeconds: seconds,
      timeAlarmCount: enabled ? state.timeAlarmCount : 0,
    );
    _saveToPrefs();
    _handleEngineTransition(before, _anyEnabled(state));
    if (!wasActive && enabled) {
      ref.read(alarmEngineProvider).resetTime();
    }
  }

  void setAltitudeViewMode(AltitudeViewMode mode) {
    state = state.copyWith(currentViewMode: mode);
    _saveToPrefs(); // Guardem la preferència visual
  }

  void setVolume(double volume) {
    final clampedVolume = volume.clamp(0.0, 1.0);
    state = state.copyWith(volume: clampedVolume);
    ref.read(alarmEngineProvider).sounds.setVolume(clampedVolume);
    _saveToPrefs();
  }

  void incrementDistanceAlarmCount() {
    state = state.copyWith(distanceAlarmCount: state.distanceAlarmCount + 1);
  }

  void incrementAccAlarmCount() {
    state = state.copyWith(accAlarmCount: state.accAlarmCount + 1);
  }

  void incrementAccDownAlarmCount() {
    state = state.copyWith(accDownAlarmCount: state.accDownAlarmCount + 1);
  }

  void incrementCotaAlarmCount() {
    state = state.copyWith(cotaAlarmCount: state.cotaAlarmCount + 1);
  }

  void incrementTimeAlarmCount() {
    state = state.copyWith(timeAlarmCount: state.timeAlarmCount + 1);
  }

  void setFitaAlarm(bool enabled, double meters, {bool resetReached = true}) {
    final before = _anyEnabled(state);
    final wasActive = state.fitaEnabled;
    final waypoints = state.configuredFitaWaypoints;
    final updatedWaypoints = [
      for (var index = 0; index < waypoints.length; index++)
        FitaWaypoint(
          latitude: waypoints[index].latitude,
          longitude: waypoints[index].longitude,
          meters: index == 0 ? meters : waypoints[index].meters,
          reached: enabled && resetReached ? false : waypoints[index].reached,
        ),
    ];

    state = state.copyWith(
      fitaEnabled: enabled,
      fitaMeters: meters,
      fitaWaypoints: updatedWaypoints,
      fitaAlarmCount: enabled && resetReached ? 0 : state.fitaAlarmCount,
      fitaReached: enabled && resetReached ? false : state.fitaReached,
    );
    _saveToPrefs();

    if (wasActive && enabled) {
      ref.read(alarmEngineProvider).stop();
      ref.read(alarmEngineProvider).start();
    } else {
      _handleEngineTransition(before, _anyEnabled(state));
    }
    ref.read(alarmEngineProvider).refreshFitaProgress();
  }

  void setFitaLocation(double latitude, double longitude) {
    final changed =
        latitude != state.fitaLatitude || longitude != state.fitaLongitude;
    final existing = state.configuredFitaWaypoints;
    final meters = existing.isEmpty ? state.fitaMeters : existing.first.meters;
    final waypoints = [
      FitaWaypoint(latitude: latitude, longitude: longitude, meters: meters),
      ...existing.skip(1),
    ];
    state = state.copyWith(
      fitaLatitude: latitude,
      fitaLongitude: longitude,
      fitaWaypoints: waypoints,
      fitaReached: changed ? false : state.fitaReached,
    );
    _saveToPrefs();
    ref.read(alarmEngineProvider).refreshFitaProgress();
  }

  void clearFitaLocation() {
    state = state.copyWith(
      clearFitaLocation: true,
      fitaWaypoints: const [],
      fitaEnabled: false,
      fitaReached: false,
    );
    _saveToPrefs();
    _handleEngineTransition(true, _anyEnabled(state));
    ref.read(alarmEngineProvider).refreshFitaProgress();
  }

  void setFitaWaypoints(List<FitaWaypoint> waypoints) {
    final savedWaypoints = List<FitaWaypoint>.unmodifiable(waypoints);
    final first = savedWaypoints.isEmpty ? null : savedWaypoints.first;
    final before = _anyEnabled(state);
    final previous = state.configuredFitaWaypoints;
    var changed = previous.length != savedWaypoints.length;
    for (var index = 0; !changed && index < previous.length; index++) {
      changed =
          previous[index].latitude != savedWaypoints[index].latitude ||
          previous[index].longitude != savedWaypoints[index].longitude ||
          previous[index].meters != savedWaypoints[index].meters ||
          previous[index].reached != savedWaypoints[index].reached;
    }
    state = state.copyWith(
      fitaWaypoints: savedWaypoints,
      fitaLatitude: first?.latitude,
      fitaLongitude: first?.longitude,
      fitaMeters: first?.meters,
      clearFitaLocation: first == null,
      fitaEnabled: first == null ? false : state.fitaEnabled,
      fitaReached: changed ? false : state.fitaReached,
    );
    _saveToPrefs();
    _handleEngineTransition(before, _anyEnabled(state));
    ref.read(alarmEngineProvider).refreshFitaProgress();
  }

  void completeFitaAlarm() {
    if (!state.fitaEnabled) return;
    final before = _anyEnabled(state);
    state = state.copyWith(
      fitaEnabled: false,
      fitaReached: true,
      fitaAlarmCount: state.fitaAlarmCount + 1,
    );
    _saveToPrefs();
    _handleEngineTransition(before, _anyEnabled(state));
  }

  void completeFitaWaypoint(int index) {
    final waypoints = state.configuredFitaWaypoints;
    if (index < 0 || index >= waypoints.length || waypoints[index].reached) {
      return;
    }

    final updated = List<FitaWaypoint>.of(waypoints);
    final waypoint = updated[index];
    updated[index] = FitaWaypoint(
      latitude: waypoint.latitude,
      longitude: waypoint.longitude,
      meters: waypoint.meters,
      reached: true,
    );
    final allReached = updated.every((point) => point.reached);
    final wasActive = state.fitaEnabled;
    state = state.copyWith(
      fitaWaypoints: List<FitaWaypoint>.unmodifiable(updated),
      fitaEnabled: allReached ? false : state.fitaEnabled,
      fitaAlarmCount: state.fitaAlarmCount + 1,
      fitaReached: allReached,
    );
    _saveToPrefs();
    if (allReached) _handleEngineTransition(wasActive, _anyEnabled(state));
    ref.read(alarmEngineProvider).refreshFitaProgress();
  }
}

extension AlarmSettingsFitaWaypoints on AlarmSettings {
  List<FitaWaypoint> get configuredFitaWaypoints {
    if (fitaWaypoints.isNotEmpty) return fitaWaypoints;
    if (fitaLatitude == null || fitaLongitude == null) return const [];
    return [
      FitaWaypoint(
        latitude: fitaLatitude!,
        longitude: fitaLongitude!,
        meters: fitaMeters,
      ),
    ];
  }
}

// ───────────────────────────────────────────────
// PROVIDER FINAL
// ───────────────────────────────────────────────

final alarmSettingsProvider =
    NotifierProvider<AlarmSettingsNotifier, AlarmSettings>(
      AlarmSettingsNotifier.new,
    );

final alarmProgressProvider = StreamProvider<AlarmProgress>((ref) {
  return ref.read(alarmEngineProvider).progressStream;
});
