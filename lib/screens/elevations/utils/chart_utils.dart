import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';

class ChartLogic {
  /// Mostreja (downsamples) les llistes de distàncies i altituds a un màxim de punts
  /// conservant sempre els pics màxims, mínims, el primer i l'últim punt.
  /// Això evita que fl_chart saturi la CPU calculant milers de corbes de Bézier.
  static List<FlSpot> downsample(
    List<double> dists,
    List<double> alts, {
    int targetPoints = 400,
  }) {
    final int count = math.min(dists.length, alts.length);
    if (count == 0) return const [];
    if (count <= targetPoints) {
      final spots = <FlSpot>[];
      for (int i = 0; i < count; i++) {
        final d = dists[i];
        if (spots.isEmpty || d > spots.last.x) {
          spots.add(FlSpot(d, alts[i]));
        }
      }
      return spots;
    }

    final spots = <FlSpot>[];
    // Sempre incloem el primer punt
    spots.add(FlSpot(dists[0], alts[0]));

    final int intermediateCount = count - 2;
    final int bucketCount = ((targetPoints - 2) / 2).floor();
    final double bucketSize = intermediateCount / bucketCount;

    for (int b = 0; b < bucketCount; b++) {
      final int start = 1 + (b * bucketSize).floor();
      final int end = 1 + ((b + 1) * bucketSize).floor().clamp(1, count - 1);
      if (start >= end) continue;

      int minIdx = start;
      int maxIdx = start;
      double minAlt = alts[start];
      double maxAlt = alts[start];

      for (int i = start + 1; i < end; i++) {
        final double alt = alts[i];
        if (alt < minAlt) {
          minAlt = alt;
          minIdx = i;
        }
        if (alt > maxAlt) {
          maxAlt = alt;
          maxIdx = i;
        }
      }

      final firstIdx = math.min(minIdx, maxIdx);
      final secondIdx = math.max(minIdx, maxIdx);

      final d1 = dists[firstIdx];
      if (d1 > spots.last.x) {
        spots.add(FlSpot(d1, alts[firstIdx]));
      }

      if (firstIdx != secondIdx) {
        final d2 = dists[secondIdx];
        if (d2 > spots.last.x) {
          spots.add(FlSpot(d2, alts[secondIdx]));
        }
      }
    }

    // Sempre incloem l'últim punt
    final lastD = dists[count - 1];
    final lastA = alts[count - 1];
    if (lastD > spots.last.x) {
      spots.add(FlSpot(lastD, lastA));
    } else if (spots.isNotEmpty) {
      spots[spots.length - 1] = FlSpot(lastD, lastA);
    }

    return spots;
  }

  /// Converteix una coordenada X en el canvas a l'índex més proper de la llista
  static int calculateIndexFromX(
    double x,
    double width,
    List<double> distances,
  ) {
    if (distances.isEmpty) return 0;

    final double usableWidth = width - 48; // Padding 24 + 24
    final double localX = (x - 24).clamp(0, usableWidth);
    final double maxDist = distances.last;
    final double targetDist = (localX / usableWidth) * maxDist;

    int closestIndex = 0;
    double minDiff = double.infinity;

    for (int i = 0; i < distances.length; i++) {
      final diff = (distances[i] - targetDist).abs();
      if (diff < minDiff) {
        minDiff = diff;
        closestIndex = i;
      } else if (diff > minDiff) {
        break;
      }
    }
    return closestIndex;
  }

  /// Calcula el valor de X per a un índex concret (per pintar les agulles)
  static double indexToX(int index, double width, List<double> distances) {
    if (distances.isEmpty || index >= distances.length) return 24.0;
    final double usableWidth = width - 48;
    return (distances[index] / distances.last) * usableWidth + 24;
  }
}
