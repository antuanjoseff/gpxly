import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:strack_rec/l10n/app_localizations.dart';
import 'package:strack_rec/notifiers/offline_maps_notifier.dart';
import 'package:strack_rec/screens/main_map/widgets/map_selection_reticle.dart';
import 'package:strack_rec/services/offline_maps_service.dart';
import 'package:strack_rec/theme/app_colors.dart';

class FitaWaypointSelectionScreen extends ConsumerStatefulWidget {
  final bool isOfflineMode;
  final LatLng? initialPoint;

  const FitaWaypointSelectionScreen({
    super.key,
    this.isOfflineMode = false,
    this.initialPoint,
  });

  @override
  ConsumerState<FitaWaypointSelectionScreen> createState() =>
      _FitaWaypointSelectionScreenState();
}

class _FitaWaypointSelectionScreenState
    extends ConsumerState<FitaWaypointSelectionScreen> {
  MapLibreMapController? mapController;
  String? _styleString;
  String? _pendingOfflineStyle;
  LatLng _initialTarget = const LatLng(41.9794, 2.8214);
  LatLng? _center;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final saved = widget.initialPoint;
    if (saved != null) {
      _initialTarget = saved;
    } else {
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          _initialTarget = LatLng(last.latitude, last.longitude);
        }
      } catch (_) {}
    }

    // Igual que el mapa principal: en offline es crea amb l'estil online i
    // s'hi aplica l'offline un cop carregat, per evitar crashes del renderer.
    final String style;
    if (widget.isOfflineMode) {
      _pendingOfflineStyle = await OfflineMapsService.instance
          .buildOfflineStyle(ref.read(offlineMapsProvider).downloadedRegionIds);
      style = 'assets/osm_style.json';
    } else {
      style = await OfflineMapsService.instance.buildOnlineStyle();
    }
    if (!mounted) return;
    setState(() => _styleString = style);
  }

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
          if (_styleString == null)
            const Center(child: CircularProgressIndicator())
          else
            MapLibreMap(
              styleString: _styleString!,
              onMapCreated: (c) => mapController = c,
              onStyleLoadedCallback: _onStyleLoadedCallback,
              onCameraIdle: _onCameraIdle,
              initialCameraPosition: CameraPosition(
                target: _initialTarget,
                zoom: 13.0,
              ),
              trackCameraPosition: true,
              compassEnabled: false,
              tiltGesturesEnabled: false,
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
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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

  Future<void> _onStyleLoadedCallback() async {
    final pending = _pendingOfflineStyle;
    if (pending != null && mapController != null) {
      _pendingOfflineStyle = null;
      await mapController!.setStyle(pending);
    }
  }

  void _onCameraIdle() {
    final target = mapController?.cameraPosition?.target;
    if (target != null && mounted) setState(() => _center = target);
  }

  String _formatCoordinates() {
    final target = _center ?? mapController?.cameraPosition?.target;
    if (target == null) return '--';
    return '${target.latitude.toStringAsFixed(4)}, ${target.longitude.toStringAsFixed(4)}';
  }

  void _selectPoint() {
    if (mapController == null) return;

    // Get the center of the map (where the reticle is pointing)
    final target = mapController!.cameraPosition?.target ?? _initialTarget;

    Navigator.of(context).pop<LatLng>(target);
  }
}
