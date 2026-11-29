// lib/notifiers/live_follow_stats_notifier.dart
//
// Estadístiques de velocitat, desnivell, distància i temps calculades EN VIU
// a partir del GPS mentre se segueix un track importat
// (navigationProvider.isFollowing), independentment de si s'està gravant.
//
// RIGOR ARQUITECTÒNIC:
//  - Aquest notifier és purament additiu: mai llegeix ni modifica
//    `trackRecordingProvider` (RecordingNotifier). No interfereix amb la
//    gravació real, el seu autosave ni la seva recuperació de cache.
//  - Reutilitza els mateixos algorismes que RecordingNotifier
//    (Track.computeSmoothedSpeeds, MaxSpeedAccumulator,
//    ElevationUtils.smooth/robustGain) per mantenir coherència numèrica amb
//    els valors que es mostren durant una gravació real.
//  - El buffer intern es reinicia cada vegada que comença una nova sessió
//    de seguiment (isFollowing false -> true), per no arrossegar dades
//    d'una sessió anterior.
//  - Si es grava i se segueix alhora, es mantenen les dades de seguiment
//    per poder-les mostrar quan la gravació s'aturi.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:strack_rec/models/track.dart';
import 'package:strack_rec/models/user_position.dart';
import 'package:strack_rec/notifiers/location_notifier.dart';
import 'package:strack_rec/notifiers/navigation_notifier.dart';
import 'package:strack_rec/notifiers/track_settings_notifier.dart';
import 'package:strack_rec/notifiers/helpers/thresholds.dart';
import 'package:strack_rec/utils/calculations.dart';
import 'package:strack_rec/utils/geo_utils.dart';
import 'package:strack_rec/utils/max_speed.dart';

class LiveFollowStats {
  final double currentSpeedKmh;
  final double averageSpeedKmh;
  final double averageSpeedTotalKmh;
  final double maxSpeedKmh;
  final double ascent;
  final double descent;
  final double maxElevation;
  final double minElevation;
  final double? currentAltitude;
  final double distanceMeters;
  final Duration duration;
  final Duration stoppedDuration;
  final bool hasData;

  const LiveFollowStats({
    this.currentSpeedKmh = 0.0,
    this.averageSpeedKmh = 0.0,
    this.averageSpeedTotalKmh = 0.0,
    this.maxSpeedKmh = 0.0,
    this.ascent = 0.0,
    this.descent = 0.0,
    this.maxElevation = -9999.0,
    this.minElevation = 9999.0,
    this.currentAltitude,
    this.distanceMeters = 0.0,
    this.duration = Duration.zero,
    this.stoppedDuration = Duration.zero,
    this.hasData = false,
  });

  Duration get movingDuration => duration - stoppedDuration;

  LiveFollowStats withMaxSpeed(double value) => LiveFollowStats(
    currentSpeedKmh: currentSpeedKmh,
    averageSpeedKmh: averageSpeedKmh,
    averageSpeedTotalKmh: averageSpeedTotalKmh,
    maxSpeedKmh: value,
    ascent: ascent,
    descent: descent,
    maxElevation: maxElevation,
    minElevation: minElevation,
    currentAltitude: currentAltitude,
    distanceMeters: distanceMeters,
    duration: duration,
    stoppedDuration: stoppedDuration,
    hasData: hasData,
  );

  static const empty = LiveFollowStats();
}

class LiveFollowStatsNotifier extends Notifier<LiveFollowStats> {
  final List<double> _recentValidSpeeds = [];
  MaxSpeedAccumulator _maxSpeed = MaxSpeedAccumulator();
  final IncrementalElevationGain _elevationGain = IncrementalElevationGain();
  bool _wasFollowing = false;
  LiveFollowStats _lastComputed = LiveFollowStats.empty;
  UserPosition? _lastPoint;
  DateTime? _firstTimestamp;
  DateTime? _stopStartedAt;
  bool _isStopped = false;
  int _pointCount = 0;
  double _distanceMeters = 0.0;
  double _stoppedSeconds = 0.0;
  double _speedSum = 0.0;
  int _speedCount = 0;
  double _movingSpeedSum = 0.0;
  int _movingSpeedCount = 0;
  double _maxElevation = -9999.0;
  double _minElevation = 9999.0;
  double? _lastValidSegmentSpeed;

  @override
  LiveFollowStats build() {
    final navState = ref.watch(navigationProvider);
    final position = ref.watch(locationProvider);
    final threshold = ref.watch(
      trackSettingsProvider.select((settings) => settings.maxSpeedThresholdKmh),
    );
    if (navState.isFollowing && !_wasFollowing) {
      _reset();
    }
    _wasFollowing = navState.isFollowing;

    if (!navState.isFollowing) {
      return LiveFollowStats.empty;
    }

    // En pausa no acumulem punts nous, però mantenim les últimes estadístiques.
    if (!navState.isPaused &&
        position != null &&
        position.timestamp != _lastPoint?.timestamp) {
      _addPosition(position);
    }

    final maxSpeed = _maxSpeed.maximum(threshold);
    if (_lastComputed.maxSpeedKmh != maxSpeed) {
      _lastComputed = _lastComputed.withMaxSpeed(maxSpeed);
    }
    return _lastComputed;
  }

  void _addPosition(UserPosition point) {
    _pointCount += 1;
    _firstTimestamp ??= point.timestamp;

    final previousPoint = _lastPoint;
    if (previousPoint != null) {
      final step = distanceBetween(
        previousPoint.position.latitude,
        previousPoint.position.longitude,
        point.position.latitude,
        point.position.longitude,
      );
      if (step.isFinite && step < 200) {
        _distanceMeters += step;
      }
    }

    final currentSpeedKmh = _smoothedSpeedFor(point, previousPoint);
    _updateStoppedDuration(point);
    final gain = _elevationGain.add(point.altitude);

    _maxElevation = _pointCount == 1
        ? point.altitude
        : _maxElevation < point.altitude
        ? point.altitude
        : _maxElevation;
    _minElevation = _pointCount == 1
        ? point.altitude
        : _minElevation > point.altitude
        ? point.altitude
        : _minElevation;

    _speedSum += currentSpeedKmh;
    _speedCount += 1;
    if (currentSpeedKmh > 0.0) {
      _movingSpeedSum += currentSpeedKmh;
      _movingSpeedCount += 1;
    }
    _maxSpeed.add(point.timestamp, currentSpeedKmh);
    _lastPoint = point;

    final duration = point.timestamp.difference(_firstTimestamp!);
    final stoppedDuration = Duration(
      milliseconds:
          ((_stoppedSeconds +
                      (_isStopped && _stopStartedAt != null
                          ? point.timestamp
                                    .difference(_stopStartedAt!)
                                    .inMilliseconds /
                                1000.0
                          : 0.0)) *
                  1000)
              .round(),
    );
    _lastComputed = LiveFollowStats(
      currentSpeedKmh: currentSpeedKmh,
      averageSpeedKmh: _movingSpeedCount == 0
          ? 0.0
          : _movingSpeedSum / _movingSpeedCount,
      averageSpeedTotalKmh: _speedSum / _speedCount,
      maxSpeedKmh: _maxSpeed.maximum(
        ref.read(trackSettingsProvider).maxSpeedThresholdKmh,
      ),
      ascent: gain.ascent,
      descent: gain.descent,
      maxElevation: _maxElevation,
      minElevation: _minElevation,
      currentAltitude: point.altitude,
      distanceMeters: _distanceMeters,
      duration: duration,
      stoppedDuration: stoppedDuration,
      hasData: true,
    );
  }

  double _smoothedSpeedFor(UserPosition point, UserPosition? previousPoint) {
    var segmentSpeedKmh = 0.0;
    if (previousPoint != null) {
      final accuracyLimit = _pointCount < Track.smoothedSpeedWindow
          ? Track.smoothedSpeedMinAccuracy
          : TrackThresholds.speedEstablishedMinAccuracyMeters;
      if (previousPoint.accuracy < accuracyLimit &&
          point.accuracy < accuracyLimit) {
        final elapsedSeconds =
            point.timestamp.difference(previousPoint.timestamp).inMilliseconds /
            1000.0;
        final meters = distanceBetween(
          previousPoint.position.latitude,
          previousPoint.position.longitude,
          point.position.latitude,
          point.position.longitude,
        );
        if (elapsedSeconds > 0.0 && meters.isFinite && meters > 0.0) {
          final candidateSpeed = (meters / elapsedSeconds) * 3.6;
          final maximumPlausibleSpeed = _lastValidSegmentSpeed == null
              ? double.infinity
              : _lastValidSegmentSpeed! +
                    TrackThresholds.speedMaxAccelerationKmhPerSecond *
                        elapsedSeconds;
          if (candidateSpeed <= maximumPlausibleSpeed) {
            segmentSpeedKmh = candidateSpeed;
            _lastValidSegmentSpeed = candidateSpeed;
          }
        }
      }
    }

    if (segmentSpeedKmh > 0.0 && segmentSpeedKmh.isFinite) {
      _recentValidSpeeds.add(segmentSpeedKmh);
      if (_recentValidSpeeds.length > Track.smoothedSpeedWindow) {
        _recentValidSpeeds.removeAt(0);
      }
    }
    if (_recentValidSpeeds.isEmpty) return 0.0;
    final sum = _recentValidSpeeds.fold<double>(
      0.0,
      (sum, speed) => sum + speed,
    );
    return sum / _recentValidSpeeds.length;
  }

  void _updateStoppedDuration(UserPosition point) {
    if (point.speed < 0.3) {
      if (!_isStopped) {
        _isStopped = true;
        _stopStartedAt = point.timestamp;
      }
    } else if (_isStopped && _stopStartedAt != null) {
      _stoppedSeconds +=
          point.timestamp.difference(_stopStartedAt!).inMilliseconds / 1000.0;
      _isStopped = false;
      _stopStartedAt = null;
    }
  }

  void _reset() {
    _recentValidSpeeds.clear();
    _maxSpeed = MaxSpeedAccumulator();
    _elevationGain.reset();
    _lastComputed = LiveFollowStats.empty;
    _lastPoint = null;
    _firstTimestamp = null;
    _stopStartedAt = null;
    _isStopped = false;
    _pointCount = 0;
    _distanceMeters = 0.0;
    _stoppedSeconds = 0.0;
    _speedSum = 0.0;
    _speedCount = 0;
    _movingSpeedSum = 0.0;
    _movingSpeedCount = 0;
    _maxElevation = -9999.0;
    _minElevation = 9999.0;
    _lastValidSegmentSpeed = null;
  }
}

final liveFollowStatsProvider =
    NotifierProvider<LiveFollowStatsNotifier, LiveFollowStats>(
      LiveFollowStatsNotifier.new,
    );
