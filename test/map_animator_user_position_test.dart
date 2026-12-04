import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:strack_rec/utils/map_animator.dart';

class _FakeMapController implements MapLibreMapController {
  final List<LatLng> userPositions = [];

  @override
  Future<void> setGeoJsonSource(
    String sourceId,
    Map<String, dynamic> geojson,
  ) async {
    if (sourceId != 'user_location') return;
    final features = geojson['features'] as List<dynamic>;
    final coords =
        (features.first as Map<String, dynamic>)['geometry']['coordinates']
            as List<dynamic>;
    userPositions.add(
      LatLng((coords[1] as num).toDouble(), (coords[0] as num).toDouble()),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  testWidgets(
    'animateUserPosition moves monotonically without bouncing or stale steps',
    (tester) async {
      final controller = _FakeMapController();
      final animator = MapAnimator(controller);

      // First fix sets initial position directly.
      animator.animateUserPosition(const LatLng(41.0000, 2.0000));
      expect(controller.userPositions, [const LatLng(41.0000, 2.0000)]);

      // Second fix ~11 m north: animates in 4 steps of 50 ms without jumping to end first.
      animator.animateUserPosition(const LatLng(41.0001, 2.0000));
      expect(controller.userPositions.length, 1);

      await tester.pump(const Duration(milliseconds: 50));
      expect(controller.userPositions.last.latitude, closeTo(41.000025, 1e-7));

      // Third fix arrives mid-animation: cancels previous timer and continues from current pos.
      animator.animateUserPosition(const LatLng(41.0002, 2.0000));
      await tester.pump(const Duration(milliseconds: 250));

      final lats = controller.userPositions.map((p) => p.latitude).toList();
      for (var i = 1; i < lats.length; i++) {
        expect(
          lats[i],
          greaterThanOrEqualTo(lats[i - 1]),
          reason: 'User position went backwards at index $i: $lats',
        );
      }
      expect(lats.last, closeTo(41.0002, 1e-7));

      animator.suspend();
    },
  );
}
