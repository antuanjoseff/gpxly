import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:strack_rec/screens/elevations/utils/chart_utils.dart';

void main() {
  group('ChartLogic.downsample', () {
    test('returns empty when input is empty', () {
      final spots = ChartLogic.downsample([], []);
      expect(spots, isEmpty);
    });

    test('preserves points when count <= targetPoints', () {
      final dists = [0.0, 10.0, 20.0, 30.0];
      final alts = [100.0, 150.0, 120.0, 200.0];
      final spots = ChartLogic.downsample(dists, alts, targetPoints: 10);
      expect(spots.length, 4);
      expect(spots.first.x, 0.0);
      expect(spots.first.y, 100.0);
      expect(spots.last.x, 30.0);
      expect(spots.last.y, 200.0);
    });

    test('filters duplicate consecutive X values when count <= targetPoints', () {
      final dists = [0.0, 10.0, 10.0, 20.0];
      final alts = [100.0, 150.0, 160.0, 200.0];
      final spots = ChartLogic.downsample(dists, alts, targetPoints: 10);
      expect(spots.length, 3);
      expect(spots[1].x, 10.0);
      expect(spots[1].y, 150.0);
    });

    test('downsamples 8736 points down to <= targetPoints and strictly increases X', () {
      // Simulate 8736 points with mountain peaks and dips
      final dists = <double>[];
      final alts = <double>[];
      for (int i = 0; i < 8736; i++) {
        dists.add(i * 5.0); // 0 to ~43.6 km
        // undulating terrain
        alts.add(500.0 + 300.0 * math.sin(i / 100.0) + (i == 4000 ? 1200.0 : 0.0));
      }

      final spots = ChartLogic.downsample(dists, alts, targetPoints: 400);

      expect(spots.length, lessThanOrEqualTo(400));
      expect(spots.length, greaterThan(200));

      // First and last points
      expect(spots.first.x, dists.first);
      expect(spots.first.y, alts.first);
      expect(spots.last.x, dists.last);
      expect(spots.last.y, alts.last);

      // Verify strictly increasing X
      for (int i = 1; i < spots.length; i++) {
        expect(spots[i].x, greaterThan(spots[i - 1].x),
            reason: 'Spot $i (x=${spots[i].x}) must be strictly greater than spot ${i - 1} (x=${spots[i - 1].x})');
      }

      // Verify mountain peak is captured
      final maxSpotAlt = spots.map((s) => s.y).reduce(math.max);
      expect(maxSpotAlt, closeTo(1200.0, 1.0));
    });

    test('handles track with zero distance (all points at same location)', () {
      final dists = List.filled(500, 0.0);
      final alts = List.generate(500, (i) => 100.0 + i);
      final spots = ChartLogic.downsample(dists, alts, targetPoints: 400);
      expect(spots.length, 1);
      expect(spots.first.x, 0.0);
      expect(spots.first.y, alts.last);
    });
  });
}
