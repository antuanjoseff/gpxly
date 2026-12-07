import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:strack_rec/l10n/app_localizations.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/notifiers/location_notifier.dart';
import 'package:strack_rec/notifiers/offline_maps_notifier.dart';
import 'package:strack_rec/services/offline_maps_service.dart';
import 'package:strack_rec/services/permissions_service.dart';
import 'package:strack_rec/theme/app_colors.dart';

class FitaWaypointSelectionScreen extends ConsumerStatefulWidget {
  final bool isOfflineMode;
  final LatLng? selectedPoint;
  final double initialMeters;
  final List<FitaWaypoint>? initialWaypoints;

  const FitaWaypointSelectionScreen({
    super.key,
    this.isOfflineMode = false,
    required this.selectedPoint,
    required this.initialMeters,
    this.initialWaypoints,
  });

  @override
  ConsumerState<FitaWaypointSelectionScreen> createState() =>
      _FitaWaypointSelectionScreenState();
}

class _FitaWaypointSelectionScreenState
    extends ConsumerState<FitaWaypointSelectionScreen> {
  static const _earthRadiusMeters = 6371008.8;
  static const _circleSegments = 64;
  static const _zoomKey = 'fita_map_zoom';
  static Future<void>? _pendingZoomSave;

  MapLibreMapController? mapController;
  SharedPreferences? _preferences;
  String? _styleString;
  String? _pendingOfflineStyle;
  LatLng _initialTarget = const LatLng(41.9794, 2.8214);
  LatLng? _center;
  bool _locationEnabled = false;
  bool _centeredOnLocation = false;
  bool _styleReady = false;
  double _initialZoom = 13;
  late double _meters;
  late List<FitaWaypoint> _waypoints;
  int? _selectedIndex;
  bool _adding = false;
  bool _centeringSelection = false;

  @override
  void initState() {
    super.initState();
    _meters = 10;
    final initialMeters = widget.initialMeters.clamp(10, 500).toDouble();
    _waypoints = widget.initialWaypoints != null
        ? List<FitaWaypoint>.of(widget.initialWaypoints!)
        : widget.selectedPoint == null
        ? []
        : [
            FitaWaypoint(
              latitude: widget.selectedPoint!.latitude,
              longitude: widget.selectedPoint!.longitude,
              meters: initialMeters,
            ),
          ];
    _init();
  }

  @override
  void didUpdateWidget(covariant FitaWaypointSelectionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_styleReady &&
        widget.initialWaypoints == null &&
        oldWidget.selectedPoint != widget.selectedPoint) {
      _waypoints = widget.selectedPoint == null
          ? []
          : [
              FitaWaypoint(
                latitude: widget.selectedPoint!.latitude,
                longitude: widget.selectedPoint!.longitude,
                meters: widget.initialMeters.clamp(10, 500).toDouble(),
              ),
            ];
      _updateFitaMapFeatures();
    }
  }

  Future<void> _init() async {
    final location = ref.read(locationProvider);
    _initialTarget =
        location?.position ?? widget.selectedPoint ?? _initialTarget;

    try {
      final pendingSave = _pendingZoomSave;
      if (pendingSave != null) await pendingSave;
      final preferences = await SharedPreferences.getInstance();
      _preferences = preferences;
      _initialZoom = preferences.getDouble(_zoomKey) ?? _initialZoom;
    } on Exception catch (error) {
      debugPrint('Error loading fita map zoom: $error');
    }
    if (!mounted) return;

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
    final showDeleteAllLabel = MediaQuery.sizeOf(context).width >= 420;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(List<FitaWaypoint>.of(_waypoints));
      },
      child: Scaffold(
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
          actions: [
            if (_waypoints.isNotEmpty)
              showDeleteAllLabel
                  ? TextButton.icon(
                      onPressed: _confirmDeleteAll,
                      icon: const Icon(Icons.delete, color: Colors.white),
                      label: Text(
                        t.selectFitaMapDeleteAll,
                        style: const TextStyle(color: Colors.white),
                      ),
                    )
                  : IconButton(
                      onPressed: _confirmDeleteAll,
                      tooltip: t.selectFitaMapDeleteAll,
                      icon: const Icon(Icons.delete, color: Colors.white),
                    ),
          ],
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (_styleString == null)
              const Center(child: CircularProgressIndicator())
            else
              MapLibreMap(
                styleString: _styleString!,
                onMapCreated: (c) {
                  // Un toc sobre una capa pròpia (marcador o radi) dispara
                  // només onFeatureTapped, no onMapClick.
                  c.onFeatureTapped.add(
                    (point, latLng, id, layerId, annotation) =>
                        _onMapTap(point, latLng),
                  );
                  setState(() => mapController = c);
                },
                onStyleLoadedCallback: _onStyleLoadedCallback,
                onCameraIdle: _onCameraIdle,
                onCameraMove: (_) => _deselectIfCentered(),
                onMapClick: (screenPoint, point) =>
                    _onMapTap(screenPoint, point),
                initialCameraPosition: CameraPosition(
                  target: _initialTarget,
                  zoom: _initialZoom,
                ),
                trackCameraPosition: true,
                compassEnabled: false,
                tiltGesturesEnabled: false,
                myLocationEnabled: _locationEnabled,
                onUserLocationUpdated: _onUserLocationUpdated,
              ),
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: IgnorePointer(
                child: Center(
                  child: Container(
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
                      '${_waypoints.length} ${t.selectFitaMapAddedPoints} · '
                      '${t.selectFitaMapNewPoint}: ${_formatCoordinates()}',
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
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  decoration: _selectedIndex == null && !_adding
                      ? null
                      : BoxDecoration(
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
                      if (_selectedIndex != null)
                        SizedBox(
                          width: double.infinity,
                          child: TextButton.icon(
                            onPressed: _confirmDeleteSelected,
                            icon: const Icon(Icons.delete_outline),
                            label: Text(t.selectFitaMapDeletePoint),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                            ),
                          ),
                        )
                      else if (!_adding)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _startAdding,
                            icon: const Icon(Icons.add),
                            label: Text(t.selectFitaMapAddPoint),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 4,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        )
                      else ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(t.selectFitaMapNewPointRadius),
                            ),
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
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _cancelAdding,
                                icon: const Icon(Icons.close),
                                label: Text(t.selectFitaMapCancel),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.grey.shade600,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: mapController == null
                                    ? null
                                    : _saveWaypoints,
                                icon: const Icon(Icons.check),
                                label: Text(
                                  MaterialLocalizations.of(
                                    context,
                                  ).saveButtonLabel,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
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
        true,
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
      await controller.addSource(
        'fita_alarm_reached',
        const GeojsonSourceProperties(
          data: {'type': 'FeatureCollection', 'features': []},
        ),
      );
      if (!mounted) return;
      await controller.addSource(
        'fita_alarm_selected',
        const GeojsonSourceProperties(
          data: {'type': 'FeatureCollection', 'features': []},
        ),
      );
      if (!mounted) return;
      await controller.addSource(
        'fita_alarm_preview',
        const GeojsonSourceProperties(
          data: {'type': 'FeatureCollection', 'features': []},
        ),
      );
      if (!mounted) return;
      await controller.addSource(
        'fita_alarm_selected_radius',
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
      await controller.addFillLayer(
        'fita_alarm_selected_radius',
        'fita_alarm_selected_radius_fill',
        const FillLayerProperties(fillColor: '#FB8C00', fillOpacity: 0.28),
      );
      if (!mounted) return;
      await controller.addLineLayer(
        'fita_alarm_selected_radius',
        'fita_alarm_selected_radius_outline',
        const LineLayerProperties(lineColor: '#EF6C00', lineWidth: 3),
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
          iconColor: '#F00032',
        ),
      );
      if (!mounted) return;
      await controller.addLayer(
        'fita_alarm_reached',
        'fita_alarm_reached_marker',
        const SymbolLayerProperties(
          iconImage: 'fita_alarm_icon',
          iconSize: 0.3,
          iconAnchor: 'bottom',
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
          iconColor: '#43A047',
        ),
      );
      if (!mounted) return;
      await controller.addLayer(
        'fita_alarm_preview',
        'fita_alarm_preview_marker',
        const SymbolLayerProperties(
          iconImage: 'fita_alarm_icon',
          iconSize: 0.4,
          iconAnchor: 'bottom',
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
          iconColor: '#FB8C00',
        ),
      );
      if (!mounted) return;
      await controller.addLayer(
        'fita_alarm_selected',
        'fita_alarm_selected_marker',
        const SymbolLayerProperties(
          iconImage: 'fita_alarm_icon',
          iconSize: 0.4,
          iconAnchor: 'bottom',
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
          iconColor: '#FB8C00',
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
    final radiusCenter =
        _center ?? controller.cameraPosition?.target ?? _initialTarget;
    try {
      await controller.setGeoJsonSource('fita_alarm', {
        'type': 'FeatureCollection',
        'features': _buildWaypointFeatures(reached: false),
      });
      await controller.setGeoJsonSource('fita_alarm_reached', {
        'type': 'FeatureCollection',
        'features': _buildWaypointFeatures(reached: true),
      });
      await controller.setGeoJsonSource(
        'fita_alarm_radius',
        _buildAllRadiusFeatures(radiusCenter),
      );
      final selected = _selectedWaypoint;
      await controller.setGeoJsonSource('fita_alarm_preview', {
        'type': 'FeatureCollection',
        'features': [
          if (_adding && selected == null)
            {
              'type': 'Feature',
              'properties': <String, dynamic>{},
              'geometry': {
                'type': 'Point',
                'coordinates': [radiusCenter.longitude, radiusCenter.latitude],
              },
            },
        ],
      });
      await controller.setGeoJsonSource('fita_alarm_selected', {
        'type': 'FeatureCollection',
        'features': [
          if (selected != null) _pointFeature(selected, _selectedIndex!),
        ],
      });
      await controller.setGeoJsonSource(
        'fita_alarm_selected_radius',
        selected == null
            ? {'type': 'FeatureCollection', 'features': []}
            : _buildRadiusFeatureCollection(
                LatLng(selected.latitude, selected.longitude),
                selected.meters,
              ),
      );
    } on PlatformException catch (error) {
      debugPrint('Error updating fita alarm map features: $error');
    }
  }

  FitaWaypoint? get _selectedWaypoint {
    final index = _selectedIndex;
    if (index == null || index >= _waypoints.length) return null;
    return _waypoints[index];
  }

  Map<String, dynamic> _pointFeature(FitaWaypoint waypoint, int index) => {
    'type': 'Feature',
    'properties': <String, dynamic>{'index': index},
    'geometry': {
      'type': 'Point',
      'coordinates': [waypoint.longitude, waypoint.latitude],
    },
  };

  List<Map<String, dynamic>> _buildWaypointFeatures({required bool reached}) {
    return [
      for (var index = 0; index < _waypoints.length; index++)
        if (_waypoints[index].reached == reached && index != _selectedIndex)
          _pointFeature(_waypoints[index], index),
    ];
  }

  Map<String, dynamic> _buildAllRadiusFeatures(LatLng previewCenter) {
    final features = <Map<String, dynamic>>[
      for (var index = 0; index < _waypoints.length; index++)
        if (index != _selectedIndex)
          ...(_buildRadiusFeatureCollection(
                    LatLng(
                      _waypoints[index].latitude,
                      _waypoints[index].longitude,
                    ),
                    _waypoints[index].meters,
                  )['features']
                  as List<dynamic>)
              .cast<Map<String, dynamic>>(),
      if (_adding && _selectedIndex == null)
        ...(_buildRadiusFeatureCollection(previewCenter, _meters)['features']
                as List<dynamic>)
            .cast<Map<String, dynamic>>(),
    ];
    return {'type': 'FeatureCollection', 'features': features};
  }

  void _setMeters(double meters) {
    setState(() => _meters = meters);
    _updateFitaMapFeatures();
  }

  Future<void> _onMapTap(
    math.Point<double> screenPoint,
    LatLng location,
  ) async {
    if (_selectWaypointAt(location)) return;
    final markerIndex = await _markerIndexAt(screenPoint);
    if (!mounted) return;
    if (markerIndex != null) {
      _selectWaypoint(markerIndex);
    } else {
      _deselectIfCentered();
    }
  }

  Future<int?> _markerIndexAt(math.Point<double> screenPoint) async {
    final controller = mapController;
    if (controller == null || !_styleReady) return null;
    try {
      final features = await controller
          .queryRenderedFeatures(screenPoint, [
            'fita_alarm_selected_marker',
            'fita_alarm_marker',
            'fita_alarm_reached_marker',
          ], null)
          .timeout(const Duration(seconds: 1));
      for (final feature in features) {
        final map = feature is String ? jsonDecode(feature) : feature;
        if (map is! Map) continue;
        final properties = map['properties'];
        final index = properties is Map ? properties['index'] : null;
        if (index is num && index >= 0 && index < _waypoints.length) {
          return index.toInt();
        }
      }
    } catch (error) {
      debugPrint('Error querying fita markers: $error');
    }
    return null;
  }

  bool _selectWaypointAt(LatLng location) {
    var closestIndex = -1;
    var closestDistance = double.infinity;
    for (var index = 0; index < _waypoints.length; index++) {
      final waypoint = _waypoints[index];
      final distance = _distanceBetween(
        location,
        LatLng(waypoint.latitude, waypoint.longitude),
      );
      if (distance <= waypoint.meters && distance < closestDistance) {
        closestIndex = index;
        closestDistance = distance;
      }
    }
    if (closestIndex == -1) return false;
    _selectWaypoint(closestIndex);
    return true;
  }

  void _selectWaypoint(int closestIndex) {
    if (closestIndex == _selectedIndex) return;
    setState(() {
      _selectedIndex = closestIndex;
      _adding = false;
    });
    final selected = _waypoints[closestIndex];
    final target = LatLng(selected.latitude, selected.longitude);
    final current = mapController?.cameraPosition?.target;
    _centeringSelection =
        current == null || _distanceBetween(current, target) > 1;
    mapController?.animateCamera(CameraUpdate.newLatLng(target));
    _updateFitaMapFeatures();
  }

  double _distanceBetween(LatLng first, LatLng second) {
    final latitudeDelta = (second.latitude - first.latitude) * math.pi / 180;
    final longitudeDelta = (second.longitude - first.longitude) * math.pi / 180;
    final latitude1 = first.latitude * math.pi / 180;
    final latitude2 = second.latitude * math.pi / 180;
    final h =
        math.pow(math.sin(latitudeDelta / 2), 2) +
        math.cos(latitude1) *
            math.cos(latitude2) *
            math.pow(math.sin(longitudeDelta / 2), 2);
    return 2 * _earthRadiusMeters * math.asin(math.sqrt(h));
  }

  void _startAdding() {
    setState(() {
      _adding = true;
      _meters = 10;
    });
    _updateFitaMapFeatures();
  }

  void _cancelAdding() {
    setState(() => _adding = false);
    _updateFitaMapFeatures();
  }

  Future<bool> _confirm(String title, {String? message}) async {
    final t = AppLocalizations.of(context)!;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t.deleteConfirm),
          ),
        ],
      ),
    );
    return result == true && mounted;
  }

  Future<void> _confirmDeleteSelected() async {
    final t = AppLocalizations.of(context)!;
    if (await _confirm(
      t.selectFitaMapDeletePoint,
      message: t.deleteWaypointMessage,
    )) {
      _deleteSelectedWaypoint();
    }
  }

  Future<void> _confirmDeleteAll() async {
    final t = AppLocalizations.of(context)!;
    if (await _confirm(t.selectFitaMapDeleteAll)) _deleteAllWaypoints();
  }

  void _deleteSelectedWaypoint() {
    final index = _selectedIndex;
    if (index == null || index >= _waypoints.length) return;
    setState(() {
      _waypoints.removeAt(index);
      _selectedIndex = null;
    });
    _updateFitaMapFeatures();
  }

  void _deleteAllWaypoints() {
    setState(() {
      _waypoints.clear();
      _selectedIndex = null;
    });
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
    if (_centeredOnLocation || controller == null) {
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

  void _deselectIfCentered() {
    if (_selectedIndex == null || _centeringSelection) return;
    setState(() => _selectedIndex = null);
    _updateFitaMapFeatures();
  }

  void _onCameraIdle() {
    _centeringSelection = false;
    final position = mapController?.cameraPosition;
    if (position != null && mounted) {
      setState(() => _center = position.target);
      _updateFitaMapFeatures();
      _saveZoom(position.zoom);
    }
  }

  void _saveZoom(double zoom) {
    final preferences = _preferences;
    if (preferences == null) return;
    final previousSave = _pendingZoomSave ?? Future<void>.value();
    final save = previousSave.then((_) async {
      try {
        if (!await preferences.setDouble(_zoomKey, zoom)) {
          throw Exception('SharedPreferences rejected the fita map zoom');
        }
      } on Exception catch (error) {
        debugPrint('Error saving fita map zoom: $error');
      }
    });
    _pendingZoomSave = save;
    save.whenComplete(() {
      if (identical(_pendingZoomSave, save)) _pendingZoomSave = null;
    });
  }

  String _formatCoordinates() {
    final target = _center ?? mapController?.cameraPosition?.target;
    if (target == null) return '--';
    return '${target.latitude.toStringAsFixed(4)}, ${target.longitude.toStringAsFixed(4)}';
  }

  void _saveWaypoints() {
    final center = _center ?? mapController?.cameraPosition?.target;
    if (center == null) return;
    setState(() {
      _waypoints.add(
        FitaWaypoint(
          latitude: center.latitude,
          longitude: center.longitude,
          meters: _meters,
        ),
      );
      _adding = false;
    });
    _updateFitaMapFeatures();
  }
}
