import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:strack_rec/models/track.dart';
import 'package:strack_rec/models/waypoint.dart';
import 'package:strack_rec/notifiers/recording_notifier.dart';
import 'package:strack_rec/notifiers/timer_notifier.dart';
import 'package:strack_rec/notifiers/waypoints_recorded_notifier.dart';

typedef RecordedWaypointStats = ({Duration? elapsed, double? distanceMeters});

RecordedWaypointStats recordedWaypointStats(
  Track track,
  List<Waypoint> waypoints,
  DateTime now,
) {
  if (track.recordingState != RecordingState.recording || waypoints.isEmpty) {
    return (elapsed: null, distanceMeters: null);
  }

  final waypoint = waypoints.last;
  final time = waypoint.time;
  final elapsed = time == null
      ? null
      : now.isBefore(time)
      ? Duration.zero
      : now.difference(time);
  final index = waypoint.trackIndex;
  final startDistance =
      waypoint.distanceAtPoint ??
      (index >= 0 && index < track.points.length
          ? track.points[index].distanceAtPoint
          : null);
  final distance =
      startDistance != null &&
          startDistance.isFinite &&
          track.distance.isFinite &&
          track.distance >= startDistance
      ? track.distance - startDistance
      : null;
  return (elapsed: elapsed, distanceMeters: distance);
}

final recordedWaypointStatsProvider = Provider<RecordedWaypointStats>((ref) {
  final track = ref.watch(trackRecordingProvider);
  final waypoints = ref.watch(waypointsProvider);
  if (track.recordingState == RecordingState.recording &&
      waypoints.isNotEmpty) {
    ref.watch(timerProvider);
  }
  return recordedWaypointStats(track, waypoints, DateTime.now());
});
