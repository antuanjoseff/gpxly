import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:strack_rec/l10n/app_localizations.dart';
import 'package:strack_rec/screens/main_map/widgets/map_selection_reticle.dart';
import 'package:strack_rec/theme/app_colors.dart';

class FitaWaypointSelectionScreen extends ConsumerStatefulWidget {
  final bool isOfflineMode;

  const FitaWaypointSelectionScreen({
    super.key,
    this.isOfflineMode = false,
  });

  @override
  ConsumerState<FitaWaypointSelectionScreen> createState() =>
      _FitaWaypointSelectionScreenState();
}

class _FitaWaypointSelectionScreenState
    extends ConsumerState<FitaWaypointSelectionScreen> {
  MapLibreMapController? mapController;
  bool styleInitialized = false;
  LatLng? selectedPoint;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          t.selectFitaMapTitle,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Stack(
        children: [
          // Map
          if (styleInitialized)
            MapLibreMap(
              styleString: _getMapStyle(),
              onMapCreated: _onMapCreated,
              onStyleLoadedCallback: _onStyleLoadedCallback,
              initialCameraPosition: const CameraPosition(
                target: LatLng(42.3601, -71.0589),
                zoom: 13.0,
              ),
              trackCameraPosition: false,
              myLocationEnabled: false,
            ),

          // Full-screen reticle (crosshairs for point selection)
          Positioned.fill(
            child: IgnorePointer(
              child: MapFullScreenReticle(
                color: AppColors.primary.withAlpha(200),
              ),
            ),
          ),

          // Bottom buttons
          Positioned(
            bottom: 24,
            left: 16,
            right: 16,
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    label: Text(t.selectFitaMapCancel),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _selectPoint(),
                    icon: const Icon(Icons.check),
                    label: Text(t.selectFitaMapButton),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Info label at center
          Positioned(
            top: MediaQuery.of(context).size.height / 2 + 60,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(30),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                '${t.alarmsFitaSelectMap}: ${_formatCoordinates()}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getMapStyle() {
    if (widget.isOfflineMode) {
      return 'assets/maps/offline_map_style.json';
    }
    return 'https://tile.openstreetmap.org/style.json';
  }

  void _onMapCreated(MapLibreMapController controller) {
    mapController = controller;
  }

  void _onStyleLoadedCallback() {
    setState(() {
      styleInitialized = true;
    });
  }

  String _formatCoordinates() {
    if (mapController == null || mapController!.cameraPosition == null) {
      return '--';
    }

    final target = mapController!.cameraPosition!.target;
    return '${target.latitude.toStringAsFixed(4)}, ${target.longitude.toStringAsFixed(4)}';
  }

  void _selectPoint() {
    if (mapController == null) return;

    // Get the center of the map (where the reticle is pointing)
    final target = mapController!.cameraPosition?.target ??
        const LatLng(42.3601, -71.0589);

    Navigator.of(context).pop<LatLng>(target);
  }
}
