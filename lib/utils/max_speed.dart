import 'package:strack_rec/notifiers/helpers/thresholds.dart';

double selectMaxSpeed({
  required double sustained,
  required double smoothed,
  required double threshold,
}) => smoothed > threshold ? smoothed : sustained;

class MaxSpeedAccumulator {
  MaxSpeedAccumulator({
    this.windowSeconds = TrackThresholds.maxSustainedSpeedWindowSeconds,
  });

  final int windowSeconds;
  final List<({DateTime time, double speed})> _recent = [];
  double sustained = 0;
  double smoothed = 0;

  void add(DateTime time, double speed) {
    if (!speed.isFinite || speed < 0) {
      _recent.clear();
      return;
    }
    if (_recent.isNotEmpty && time.isBefore(_recent.last.time)) {
      _recent.clear();
    }
    if (speed > smoothed) smoothed = speed;
    _recent.add((time: time, speed: speed));

    final windowStart = time.subtract(Duration(seconds: windowSeconds));
    var startIndex = -1;
    for (var i = _recent.length - 1; i >= 0; i--) {
      if (!_recent[i].time.isAfter(windowStart)) {
        startIndex = i;
        break;
      }
    }

    if (startIndex >= 0) {
      final left = _recent[startIndex];
      var minimum = left.speed;
      if (left.time != windowStart && startIndex + 1 < _recent.length) {
        final right = _recent[startIndex + 1];
        final totalMs = right.time.difference(left.time).inMilliseconds;
        if (totalMs > 0) {
          final elapsedMs = windowStart.difference(left.time).inMilliseconds;
          minimum += (right.speed - minimum) * elapsedMs / totalMs;
        }
      }
      for (var i = startIndex + 1; i < _recent.length; i++) {
        if (_recent[i].speed < minimum) minimum = _recent[i].speed;
      }
      if (minimum > sustained) sustained = minimum;
    }

    while (_recent.length > 1 && !_recent[1].time.isAfter(windowStart)) {
      _recent.removeAt(0);
    }
  }

  double maximum(double threshold) => selectMaxSpeed(
    sustained: sustained,
    smoothed: smoothed,
    threshold: threshold,
  );
}
