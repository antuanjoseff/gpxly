import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:strack_rec/l10n/app_localizations.dart';
import 'package:strack_rec/notifiers/location_notifier.dart';
import 'package:strack_rec/notifiers/offline_maps_notifier.dart';
import 'package:strack_rec/screens/main_map/widgets/map_selection_reticle.dart';
import 'package:strack_rec/services/offline_maps_service.dart';
import 'package:strack_rec/services/permissions_service.dart';
import 'package:strack_rec/theme/app_colors.dart';

class FitaWaypointSelectionScreen extends ConsumerStatefulWidget {
  final bool isOfflineMode;
  final LatLng? selectedPoint;
  final double initialMeters;

  const FitaWaypointSelectionScreen({
    super.key,
    this.isOfflineMode = false,
    required this.selectedPoint,
    required this.initialMeters,
  });

  @override
  ConsumerState<FitaWaypointSelectionScreen> createState() =>
      _FitaWaypointSelectionScreenState();
}

class _FitaWaypointSelectionScreenState
    extends ConsumerState<FitaWaypointSelectionScreen> {
  static const _earthRadiusMeters = 6371008.8;
  static const _circleSegments = 64;

  MapLibreMapController? mapController;
  String? _styleString;
  String? _pendingOfflineStyle;
  LatLng _initialTarget = const LatLng(41.9794, 2.8214);
  LatLng? _center;
  bool _locationEnabled = false;
  bool _centeredOnLocation = false;
  bool _styleReady = false;
  late double _meters;

  @override
  void initState() {
    super.initState();
    _meters = widget.initialMeters.clamp(10, 500);
    _init();
  }

  @override
  void didUpdateWidget(covariant FitaWaypointSelectionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_styleReady && oldWidget.selectedPoint != widget.selectedPoint) {
      _updateFitaMapFeatures();
    }
  }

  Future<void> _init() async {
    final location = ref.read(locationProvider);
    _initialTarget =
        widget.selectedPoint ?? location?.position ?? _initialTarget;

    String? locationError;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (!mounted) return;
        locationError = AppLocalizations.of(context)!.gpsDisabled;
      } else {
        if (!mounted) return;
        if (await PermissionsService.ensureBasicLocation(context)) {
          _locationEnabled = true;
        } else {
          if (!mounted) return;
          locationError = AppLocalizations.of(
            context,
          )!.locationPermissionRequired;
        }
      }
    } on Exception catch (error) {
      debugPrint('Error initializing map location: $error');
      if (!mounted) return;
      locationError = AppLocalizations.of(context)!.locationPermissionRequired;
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
    if (locationError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(locationError)));
    }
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
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                if (_styleString == null)
                  const Center(child: CircularProgressIndicator())
                else
                  MapLibreMap(
                    styleString: _styleString!,
                    onMapCreated: (c) => setState(() => mapController = c),
                    onStyleLoadedCallback: _onStyleLoadedCallback,
                    onCameraIdle: _onCameraIdle,
                    initialCameraPosition: CameraPosition(
                      target: _initialTarget,
                      zoom: 13.0,
                    ),
                    trackCameraPosition: true,
                    compassEnabled: false,
                    tiltGesturesEnabled: false,
                    myLocationEnabled: _locationEnabled,
                    onUserLocationUpdated: _onUserLocationUpdated,
                  ),

                // Full-screen reticle (crosshairs for point selection)
                Positioned.fill(
                  child: IgnorePointer(
                    child: MapFullScreenReticle(
                      color: AppColors.primary.withAlpha(200),
                    ),
                  ),
                ),

                // Info label at center
                Center(
                  child: Transform.translate(
                    offset: const Offset(0, 60),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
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
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(30),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(t.alarmsFitaLabel)),
                            Text(
                              '${_meters.toInt()} m',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: _meters > 10
                                  ? () => _setMeters(
                                      (_meters - 10).clamp(10, 500),
                                    )
                                  : null,
                              icon: const Icon(Icons.remove),
                              color: AppColors.primary,
                            ),
                            Expanded(
                              child: Slider(
                                value: _meters,
                                min: 10,
                                max: 500,
                                divisions: 49,
                                activeColor: AppColors.primary,
                                onChanged: _setMeters,
                              ),
                            ),
                            IconButton(
                              onPressed: _meters < 500
                                  ? () => _setMeters(
                                      (_meters + 10).clamp(10, 500),
                                    )
                                  : null,
                              icon: const Icon(Icons.add),
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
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
                          onPressed: mapController == null
                              ? null
                              : _selectPoint,
                          icon: const Icon(Icons.check),
                          label: Text(
                            MaterialLocalizations.of(context).saveButtonLabel,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onStyleLoadedCallback() async {
    final controller = mapController;
    if (controller == null) return;
    _styleReady = false;
    final pending = _pendingOfflineStyle;
    if (pending != null) {
      _pendingOfflineStyle = null;
      await controller.setStyle(pending);
      return;
    }
    try {
      final image = await rootBundle.load('assets/icon/waypoint.png');
      if (!mounted) return;
      await controller.addImage(
        'fita_alarm_icon',
        image.buffer.asUint8List(image.offsetInBytes, image.lengthInBytes),
      );
      if (!mounted) return;
      await controller.addSource(
        'fita_alarm',
        const GeojsonSourceProperties(
          data: {'type': 'FeatureCollection', 'features': []},
        ),
      );
      if (!mounted) return;
      await controller.addSource(
        'fita_alarm_radius',
        const GeojsonSourceProperties(
          data: {'type': 'FeatureCollection', 'features': []},
        ),
      );
      if (!mounted) return;
      await controller.addFillLayer(
        'fita_alarm_radius',
        'fita_alarm_radius_fill',
        const FillLayerProperties(fillColor: '#1565C0', fillOpacity: 0.16),
      );
      if (!mounted) return;
      await controller.addLineLayer(
        'fita_alarm_radius',
        'fita_alarm_radius_outline',
        const LineLayerProperties(lineColor: '#1565C0', lineWidth: 2),
      );
      if (!mounted) return;
      await controller.addLayer(
        'fita_alarm',
        'fita_alarm_marker',
        const SymbolLayerProperties(
          iconImage: 'fita_alarm_icon',
          iconSize: 0.3,
          iconAnchor: 'bottom',
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
      );
      if (!mounted) return;
      _styleReady = true;
      await _updateFitaMapFeatures();
    } on PlatformException catch (error) {
      debugPrint('Error creating fita alarm marker: $error');
    }
  }

  Future<void> _updateFitaMapFeatures() async {
    final controller = mapController;
    if (controller == null || !_styleReady) return;
    final point = widget.selectedPoint;
    try {
      await controller.setGeoJsonSource('fita_alarm', {
        'type': 'FeatureCollection',
        'features': [
          if (point != null)
            {
              'type': 'Feature',
              'properties': <String, dynamic>{},
              'geometry': {
                'type': 'Point',
                'coordinates': [point.longitude, point.latitude],
              },
            },
        ],
      });
      await controller.setGeoJsonSource(
        'fita_alarm_radius',
        _buildRadiusFeatureCollection(point, _meters),
      );
    } on PlatformException catch (error) {
      debugPrint('Error updating fita alarm map features: $error');
    }
  }

  void _setMeters(double meters) {
    setState(() => _meters = meters);
    _updateFitaMapFeatures();
  }

  Map<String, dynamic> _buildRadiusFeatureCollection(
    LatLng? point,
    double radiusMeters,
  ) {
    if (point == null) {
      return {'type': 'FeatureCollection', 'features': []};
    }

    final latitude = point.latitude * math.pi / 180;
    final longitude = point.longitude * math.pi / 180;
    final angularDistance = radiusMeters / _earthRadiusMeters;
    final coordinates = <List<double>>[];

    for (var i = 0; i <= _circleSegments; i++) {
      final bearing = 2 * math.pi * i / _circleSegments;
      final destinationLatitude = math.asin(
        math.sin(latitude) * math.cos(angularDistance) +
            math.cos(latitude) * math.sin(angularDistance) * math.cos(bearing),
      );
      final destinationLongitude =
          longitude +
          math.atan2(
            math.sin(bearing) * math.sin(angularDistance) * math.cos(latitude),
            math.cos(angularDistance) -
                math.sin(latitude) * math.sin(destinationLatitude),
          );
      coordinates.add([
        destinationLongitude * 180 / math.pi,
        destinationLatitude * 180 / math.pi,
      ]);
    }

    return {
      'type': 'FeatureCollection',
      'features': [
        {
          'type': 'Feature',
          'properties': <String, dynamic>{},
          'geometry': {
            'type': 'Polygon',
            'coordinates': [coordinates],
          },
        },
      ],
    };
  }

  Future<void> _onUserLocationUpdated(UserLocation location) async {
    final controller = mapController;
    if (widget.selectedPoint != null ||
        _centeredOnLocation ||
        controller == null) {
      return;
    }
    _centeredOnLocation = true;
    try {
      await controller.animateCamera(CameraUpdate.newLatLng(location.position));
    } on PlatformException catch (error) {
      _centeredOnLocation = false;
      debugPrint('Error centering map on current location: $error');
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

    Navigator.of(context).pop<(LatLng, double)>((target, _meters));
  }
}
