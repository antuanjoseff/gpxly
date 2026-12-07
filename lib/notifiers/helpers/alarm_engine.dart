import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:strack_rec/models/alarm_progress.dart';
// ✅ ADAPTAT: Importem el nou canal de geolocalització atòmic
import 'package:strack_rec/models/user_position.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/notifiers/gps_altitude_notifier.dart';
import 'package:strack_rec/notifiers/helpers/track_sounds.dart';
import 'package:strack_rec/notifiers/location_notifier.dart'; // Bloc 1: Hardware i dades netes

class AlarmEngine {
  final Ref rootRef;

  ProviderSubscription<UserPosition?>?
  _locationSub; // ✅ ADAPTAT: Canvi de StreamSubscription a Riverpod Subscription
  Timer? _timer;

  // Distància
  LatLng? _lastPos;
  double _distanceAccumulated = 0.0;

  // Fita (Waypoint)
  String? _fitaProgressConfiguration;
  final Map<String, double> _fitaInitialDistances = {};

  // LÒGICA 1: Desnivell Acumulat (acc)
  double _smoothedAlt = -1.0;
  double _accUp = 0.0;
  double _accDown = 0.0;

  // LÒGICA 2: Cotes Absolutes (cota)
  int? _lastCotaFloor;
  double? _baseCotaAlt;
  int? _lastPlayedCotaMark;

  // Temps
  DateTime? _lastTimeAlarm;

  final TrackSounds sounds;

  AlarmEngine(this.rootRef, {TrackSounds? sounds})
    : sounds = sounds ?? TrackSounds();

  // ───────────────────────────────────────────────
  // PUBLIC API
  // ───────────────────────────────────────────────

  Future<void> start() async {
    print("🚀 AlarmEngine START");

    _resetInternalState();

    _locationSub = rootRef.listen<UserPosition?>(locationProvider, (
      previous,
      next,
    ) {
      if (next == null) return;
      _onUserPositionIncoming(
        next,
      ); // Crida la teva funció de processament amb el nou model
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _checkTimeAlarm();
      _emitProgress();
    });
    _emitProgress();
  }

  void stop() {
    print("🚀 AlarmEngine STOP");
    _locationSub?.close(); // ✅ ADAPTAT: Tanquem la subscripció de Riverpod
    _locationSub = null;
    _timer?.cancel();
    _timer = null;
    _resetInternalState();
  }

  void resetDistance() {
    _lastPos = null;
    _distanceAccumulated = 0.0;
    _emitProgress();
  }

  void resetTime() {
    _lastTimeAlarm = DateTime.now();
    _emitProgress();
  }

  void refreshFitaProgress() {
    _emitProgress();
  }

  // ✅ ADAPTAT: Adaptat per rebre la nova estructura atòmica d'usuari de la branca
  void _onUserPositionIncoming(UserPosition userGps) {
    final pos = userGps.position;
    final settings = rootRef.read(alarmSettingsProvider);
    final gpsAltitude = rootRef.read(gpsAltitudeProvider);

    if (settings.distanceEnabled) {
      _checkDistanceAlarm(pos, settings.distanceMeters);
    }

    if (settings.fitaEnabled) {
      _checkFitaAlarm(pos, settings.configuredFitaWaypoints);
    }

    if (gpsAltitude > 0.1) {
      _processAltitudeLogics(gpsAltitude, settings);
    }

    _lastPos = pos;
    _emitProgress();
  }

  void _resetInternalState() {
    _lastPos = null;
    _distanceAccumulated = 0.0;
    _smoothedAlt = -1.0;
    _accUp = 0.0;
    _accDown = 0.0;
    _lastCotaFloor = null;
    _lastPlayedCotaMark = null;
    _lastTimeAlarm = DateTime.now();
  }

  void _processAltitudeLogics(double currentAlt, AlarmSettings settings) {
    double altAnterior = _smoothedAlt;

    if (_smoothedAlt < 0) {
      _smoothedAlt = currentAlt;
      _baseCotaAlt = currentAlt; // Necessari per al progrés net de la cota
      return;
    } else {
      const double alpha = 0.15;
      _smoothedAlt = (_smoothedAlt * (1 - alpha)) + (currentAlt * alpha);
    }

    // 1️⃣ LÒGICA: DESNIVELL ACUMULAT (pujada i baixada independents)
    final double delta = _smoothedAlt - altAnterior;

    if (settings.accEnabled && settings.accMeters > 0) {
      if (delta > 0.05) {
        _accUp += delta;
        if (_accUp >= settings.accMeters) {
          sounds.playAccumulatedAscentAlarm();
          rootRef.read(alarmSettingsProvider.notifier).incrementAccAlarmCount();
          _accUp = 0;
        }
      }
    } else {
      _accUp = 0;
    }

    if (settings.accDownEnabled && settings.accDownMeters > 0) {
      if (delta < -0.05) {
        _accDown += delta.abs();
        if (_accDown >= settings.accDownMeters) {
          sounds.playAccumulatedDescentAlarm();
          rootRef
              .read(alarmSettingsProvider.notifier)
              .incrementAccDownAlarmCount();
          _accDown = 0;
        }
      }
    } else {
      _accDown = 0;
    }

    // 2️⃣ LÒGICA: COTES ABSOLUTES (Histèresi igual a la configuració de la cota)
    if (settings.cotaEnabled && settings.cotaMeters > 0) {
      // Calculem el pis actual dividint l'altura suavitzada pel llindar de cota
      int currentFloor = (_smoothedAlt / settings.cotaMeters).floor();

      if (_lastCotaFloor == null) {
        _lastCotaFloor = currentFloor;
        _baseCotaAlt = currentFloor * settings.cotaMeters.toDouble();
      } else {
        // Definim exactament les línies físiques que delimiten el nostre "pis" actual
        double cotaSuperior = (_lastCotaFloor! + 1) * settings.cotaMeters;
        double cotaInferior = _lastCotaFloor! * settings.cotaMeters;

        // Dispara cap amunt: si passem de la cota superior del nostre pis actual
        if (_smoothedAlt >= cotaSuperior) {
          final int crossedCotaMark = cotaSuperior.round();
          if (_lastPlayedCotaMark != crossedCotaMark) {
            sounds.playCotaAlarm();
            rootRef
                .read(alarmSettingsProvider.notifier)
                .incrementCotaAlarmCount();
            _lastPlayedCotaMark = crossedCotaMark;
          }
          _lastCotaFloor = _lastCotaFloor! + 1; // Pugem un pis l'estat intern
          _baseCotaAlt = _lastCotaFloor! * settings.cotaMeters.toDouble();
        }
        // Dispara cap avall: si baixem de la línia base inferior d'aquest mateix pis
        else if (_smoothedAlt < cotaInferior) {
          final int crossedCotaMark = cotaInferior.round();
          if (_lastPlayedCotaMark != crossedCotaMark) {
            sounds.playCotaAlarm();
            rootRef
                .read(alarmSettingsProvider.notifier)
                .incrementCotaAlarmCount();
            _lastPlayedCotaMark = crossedCotaMark;
          }
          _lastCotaFloor = _lastCotaFloor! - 1; // Baixem un pis l'estat intern
          _baseCotaAlt = _lastCotaFloor! * settings.cotaMeters.toDouble();
        }
      }
    } else {
      // Si l'alarma s'apaga, netegem l'estat de les cotes
      _lastCotaFloor = null;
      _baseCotaAlt = null;
      _lastPlayedCotaMark = null;
    }
  }

  void _emitProgress() {
    final s = rootRef.read(alarmSettingsProvider);
    final waypoints = s.fitaEnabled ? s.configuredFitaWaypoints : const [];
    final configuration = waypoints
        .map((point) => '${point.latitude},${point.longitude},${point.meters}')
        .join(';');
    if (configuration != _fitaProgressConfiguration) {
      _fitaProgressConfiguration = configuration;
      _fitaInitialDistances.clear();
    }
    final position = rootRef.read(locationProvider)?.position;
    double? fitaDistance;
    double fitaProgress = 0;
    if (waypoints.isNotEmpty && position != null) {
      fitaProgress = 0;
      for (final waypoint in waypoints) {
        if (waypoint.reached) continue;
        final point = LatLng(waypoint.latitude, waypoint.longitude);
        final distance = _distanceBetween(position, point);
        final key =
            '${waypoint.latitude},${waypoint.longitude},${waypoint.meters}';
        final initialDistance = _fitaInitialDistances.putIfAbsent(
          key,
          () => distance,
        );
        final span = initialDistance - waypoint.meters;
        final progress = span > 0
            ? ((initialDistance - distance) / span).clamp(0.0, 1.0)
            : (distance <= waypoint.meters ? 1.0 : 0.0);
        if (fitaDistance == null || distance < fitaDistance) {
          fitaDistance = distance;
        }
        if (progress > fitaProgress) fitaProgress = progress;
      }
    }

    print("--- EMIT PROGRESS ---");
    print(
      "Settings: Dist=${s.distanceEnabled}, Acc=${s.accEnabled}, Cota=${s.cotaEnabled}",
    );

    double distP = (s.distanceMeters > 0)
        ? (_distanceAccumulated / s.distanceMeters)
        : 0;
    double accP = (s.accMeters > 0) ? (_accUp / s.accMeters) : 0;
    double accDownP = (s.accDownMeters > 0) ? (_accDown / s.accDownMeters) : 0;
    double cotaP = (s.cotaMeters > 0)
        ? ((_smoothedAlt % s.cotaMeters) / s.cotaMeters)
        : 0;

    double timeP = 0;
    if (s.timeEnabled && _lastTimeAlarm != null) {
      final elapsed = DateTime.now().difference(_lastTimeAlarm!).inSeconds;
      timeP = (elapsed / s.timeSeconds);
    }

    print(
      "Calculated: DistP=${distP.toStringAsFixed(2)}, AccP=${accP.toStringAsFixed(2)}, TimeP=${timeP.toStringAsFixed(2)}",
    );

    _progressController.add(
      AlarmProgress(
        distance: distP.clamp(0.0, 1.0),
        accProgress: accP.clamp(0.0, 1.0),
        accDownProgress: accDownP.clamp(0.0, 1.0),
        cotaProgress: cotaP.clamp(0.0, 1.0),
        time: timeP.clamp(0.0, 1.0),
        fitaDistance: fitaDistance,
        fitaProgress: fitaProgress,
      ),
    );
  }

  void _checkTimeAlarm() {
    final settings = rootRef.read(alarmSettingsProvider);
    if (!settings.timeEnabled) return;
    final now = DateTime.now();
    _lastTimeAlarm ??= now;
    if (now.difference(_lastTimeAlarm!).inSeconds >= settings.timeSeconds) {
      sounds.playTimeAlarm();
      rootRef.read(alarmSettingsProvider.notifier).incrementTimeAlarmCount();
      _lastTimeAlarm = now;
    }
  }

  void _checkDistanceAlarm(LatLng pos, double threshold) {
    if (_lastPos == null) return;
    final step = _distanceBetween(_lastPos!, pos);
    if (step.isFinite && step > 2 && step < 50) {
      _distanceAccumulated += step;
      if (_distanceAccumulated >= threshold) {
        sounds.playDistanceAlarm();
        rootRef
            .read(alarmSettingsProvider.notifier)
            .incrementDistanceAlarmCount();
        _distanceAccumulated = 0;
      }
    }
  }

  void _checkFitaAlarm(LatLng currentPos, List<FitaWaypoint> waypoints) {
    for (var index = 0; index < waypoints.length; index++) {
      final waypoint = waypoints[index];
      if (waypoint.reached) continue;
      final distance = _distanceBetween(
        currentPos,
        LatLng(waypoint.latitude, waypoint.longitude),
      );
      if (distance <= waypoint.meters) {
        sounds.playFitaAlarm();
        rootRef
            .read(alarmSettingsProvider.notifier)
            .completeFitaWaypoint(index);
        return;
      }
    }
  }

  // El teu helper de distància original
  double _distanceBetween(LatLng a, LatLng b) {
    const R = 6371000.0;
    final dLat = _deg(b.latitude - a.latitude);
    final dLon = _deg(b.longitude - a.longitude);
    final h =
        (1 - cos(dLat)) / 2 +
        cos(_deg(a.latitude)) * cos(_deg(b.latitude)) * (1 - cos(dLon)) / 2;
    return 2 * R * sqrt(h);
  }

  double _deg(double d) => d * pi / 180.0;

  final _progressController = StreamController<AlarmProgress>.broadcast();
  Stream<AlarmProgress> get progressStream => _progressController.stream;
}
