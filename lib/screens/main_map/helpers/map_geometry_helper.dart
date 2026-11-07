// lib/screens/main_screen/helpers/map_geometry_helper.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:strack_rec/notifiers/imported_track_notifier.dart';
import 'package:strack_rec/notifiers/navigation_notifier.dart';
import 'package:strack_rec/notifiers/recording_notifier.dart';
import 'package:strack_rec/notifiers/remaining_track_notifier.dart';

class MapGeometryHelper {
  final WidgetRef ref;
  final MapLibreMapController? mapController;

  MapGeometryHelper({required this.ref, required this.mapController});

  /// Tradueix un índex unificat del gràfic en coordenades [lon, lat] reals
  List<double>? getCoordsFromGlobalIndex(int? index) {
    if (index == null || index < 0) return null;

    final realTrack = ref.read(trackRecordingProvider);
    final importedTrack = ref.read(importedTrackProvider);
    final remainingTrack = ref.read(remainingTrackProvider);
    final int pastCount = realTrack.points.length;

    if (index < pastCount) {
      final pos = realTrack.points[index].position;
      return [pos.longitude, pos.latitude];
    }

    final int futureIndex = index - pastCount;
    final bool showingSimulationFuture =
        ref.read(navigationProvider).isFollowing && remainingTrack != null;

    if (showingSimulationFuture && importedTrack != null) {
      final int realRouteIndex = remainingTrack.anchorIndex + futureIndex;
      if (realRouteIndex < importedTrack.points.length) {
        final pos = importedTrack.points[realRouteIndex].position;
        return [pos.longitude, pos.latitude];
      }
    } else if (importedTrack != null) {
      if (futureIndex < importedTrack.points.length) {
        final pos = importedTrack.points[futureIndex].position;
        return [pos.longitude, pos.latitude];
      }
    }
    return null;
  }

  /// Calcula de forma automàtica l'enquadrament de càmera (Bounding Box)
  void fitToBounds(
    List<List<double>> coords, {
    bool instant = false,
    double left = 40,
    double right = 40,
    // double top = 0,
    // double bottom = 0,
  }) {
    if (coords.isEmpty || mapController == null) return;

    final lats = coords.map((c) => c[1]).toList();
    final lons = coords.map((c) => c[0]).toList();

    final bounds = LatLngBounds(
      southwest: LatLng(
        lats.reduce((a, b) => a < b ? a : b),
        lons.reduce((a, b) => a < b ? a : b),
      ),
      northeast: LatLng(
        lats.reduce((a, b) => a > b ? a : b),
        lons.reduce((a, b) => a > b ? a : b),
      ),
    );

    final update = CameraUpdate.newLatLngBounds(
      bounds,
      left: left,
      right: right,
      // top: top,
      // bottom: bottom,
    );

    instant
        ? mapController!.moveCamera(update)
        : mapController!.animateCamera(update);
  }
}
