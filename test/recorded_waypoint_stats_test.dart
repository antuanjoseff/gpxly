import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:strack_rec/models/track.dart';
import 'package:strack_rec/models/user_position.dart';
import 'package:strack_rec/models/waypoint.dart';
import 'package:strack_rec/notifiers/waypoints_recorded_notifier.dart';
import 'package:strack_rec/screens/stats/utils/recorded_waypoint_stats.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1, 12);
  final first = Waypoint(
    id: 'first',
    name: 'First',
    lat: 0,
    lon: 0,
    trackIndex: 0,
    distanceAtPoint: 100,
    time: now.subtract(const Duration(minutes: 5)),
  );
  final last = Waypoint(
    id: 'last',
    name: 'Last',
    lat: 0,
    lon: 0,
    trackIndex: 0,
    distanceAtPoint: 250,
    time: now.subtract(const Duration(seconds: 45)),
  );
  final track = Track(
    recordingState: RecordingState.recording,
    stats: TrackStats(distance: 420),
    points: [
      UserPosition(
        position: const LatLng(0, 0),
        altitude: 0,
        isHgtFixed: false,
        timestamp: now.subtract(const Duration(minutes: 6)),
        accuracy: 1,
        distanceAtPoint: 80,
      ),
    ],
  );

  test('uses the last added waypoint and cumulative track distance', () {
    final stats = recordedWaypointStats(track, [first, last], now);
    expect(stats.elapsed, const Duration(seconds: 45));
    expect(stats.distanceMeters, 170);

    final afterRemoval = recordedWaypointStats(track, [first], now);
    expect(afterRemoval.elapsed, const Duration(minutes: 5));
    expect(afterRemoval.distanceMeters, 320);
  });

  test('a waypoint created before the first track point starts at zero', () {
    final initialTrack = Track(recordingState: RecordingState.recording);
    final waypoint = last.copyWith(
      trackIndex: -1,
      distanceAtPoint: 0,
      time: now,
    );
    final stats = recordedWaypointStats(initialTrack, [waypoint], now);
    expect(stats.elapsed, Duration.zero);
    expect(stats.distanceMeters, 0);
  });

  test('values are unavailable without an active recording or waypoint', () {
    for (final state in [RecordingState.idle, RecordingState.paused]) {
      final stats = recordedWaypointStats(
        track.copyWith(recordingState: state),
        [last],
        now,
      );
      expect(stats.elapsed, isNull);
      expect(stats.distanceMeters, isNull);
    }
    final stats = recordedWaypointStats(track, [], now);
    expect(stats.elapsed, isNull);
    expect(stats.distanceMeters, isNull);
  });

  test(
    'legacy waypoints use the indexed distance but not an invented time',
    () {
      const legacy = Waypoint(
        id: 'legacy',
        name: 'Legacy',
        lat: 0,
        lon: 0,
        trackIndex: 0,
      );
      final stats = recordedWaypointStats(track, [legacy], now);
      expect(stats.elapsed, isNull);
      expect(stats.distanceMeters, 340);
      final invalid = recordedWaypointStats(track, [
        legacy.copyWith(trackIndex: -1),
      ], now);
      expect(invalid.distanceMeters, isNull);
    },
  );

  test('does not report negative elapsed time or distance', () {
    final waypoint = last.copyWith(
      time: now.add(const Duration(seconds: 1)),
      distanceAtPoint: 500,
    );
    final stats = recordedWaypointStats(track, [waypoint], now);
    expect(stats.elapsed, Duration.zero);
    expect(stats.distanceMeters, isNull);
  });

  testWidgets('saves and restores waypoint time and distance', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(waypointsProvider.notifier).add(last);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString('recorded_waypoints')!) as List;
    expect(saved.single['distanceAtPoint'], 250);
    expect(saved.single['time'], last.time!.toIso8601String());

    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    await restored.read(waypointsProvider.notifier).restoreFromPrefs();
    final waypoint = restored.read(waypointsProvider).single;
    expect(waypoint.time, last.time);
    expect(waypoint.distanceAtPoint, last.distanceAtPoint);
    expect(recordedWaypointStats(track, [waypoint], now).distanceMeters, 170);
  });

  test('restores legacy cached waypoints without the new fields', () async {
    SharedPreferences.setMockInitialValues({
      'recorded_waypoints': jsonEncode([
        {'id': 'old', 'name': 'Old', 'lat': 0.0, 'lon': 0.0, 'trackIndex': 0},
      ]),
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(waypointsProvider.notifier).restoreFromPrefs();
    final stats = recordedWaypointStats(
      track,
      container.read(waypointsProvider),
      now,
    );
    expect(stats.elapsed, isNull);
    expect(stats.distanceMeters, 340);
  });
}
