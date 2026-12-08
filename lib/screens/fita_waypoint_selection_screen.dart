import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:strack_rec/l10n/app_localizations.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/notifiers/location_notifier.dart';
import 'package:strack_rec/notifiers/map_bearing_provider.dart';
import 'package:strack_rec/notifiers/offline_maps_notifier.dart';
import 'package:strack_rec/services/offline_maps_service.dart';
import 'package:strack_rec/screens/settings/widgets/fita_alarm_icon.dart';
import 'package:strack_rec/services/permissions_service.dart';
import 'package:strack_rec/theme/app_colors.dart';
import 'package:strack_rec/widgets/compass_widget.dart';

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
  static const _dragHandleWidth = 64.0;
  static const _dragHandleHeight = 72.0;
  static const _editingColor = Color(0xFF9420A8);
  static const _zoomKey = 'fita_map_zoom';
  static const _metersKey = 'fita_radius_meters';
  static Future<void>? _pendingZoomSave;

  MapLibreMapController? mapController;
  SharedPreferences? _preferences;
  String? _styleString;
  String? _pendingOfflineStyle;
  LatLng _initialTarget = const LatLng(41.9794, 2.8214);
  LatLng? _draftPoint;
  bool _locationEnabled = false;
  bool _centeredOnLocation = false;
  bool _styleReady = false;
  double _initialZoom = 13;
  late double _meters;
  late List<FitaWaypoint> _waypoints;
  int? _selectedIndex;
  bool _adding = false;
  bool _hasMoved = false;

  bool get _editing => _adding || _selectedIndex != null;
  double _lastMeters = 10;
  Offset? _markerScreen;
  Offset? _dragTarget;
  bool _dragging = false;
  bool _dragBusy = false;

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
      final savedMeters = preferences.getDouble(_metersKey);
      if (savedMeters != null) {
        _lastMeters = savedMeters.clamp(10, 500).toDouble();
        _meters = _lastMeters;
      }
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
            CompassScalePanel(
              showScale: false,
              onTapCompass: () =>
                  mapController?.animateCamera(CameraUpdate.bearingTo(0)),
            ),
            if (_waypoints.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: showDeleteAllLabel
                    ? FilledButton.icon(
                        onPressed: _confirmDeleteAll,
                        icon: const Icon(Icons.delete),
                        label: Text(t.selectFitaMapDeleteAll),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.red.shade700,
                        ),
                      )
                    : IconButton.filled(
                        onPressed: _confirmDeleteAll,
                        tooltip: t.selectFitaMapDeleteAll,
                        icon: const Icon(Icons.delete),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.red.shade700,
                        ),
                      ),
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
                  ref
                      .read(mapBearingProvider.notifier)
                      .update(c.cameraPosition?.bearing ?? 0);
                  setState(() => mapController = c);
                },
                onStyleLoadedCallback: _onStyleLoadedCallback,
                onCameraIdle: _onCameraIdle,
                onCameraMove: (position) {
                  ref
                      .read(mapBearingProvider.notifier)
                      .update(position.bearing);
                  _refreshMarkerScreen();
                },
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
            if (_editing && _markerScreen != null) ..._circleDragHandle(),
            if (_editing && _markerScreen != null)
              Positioned(
                left: _markerScreen!.dx - _dragHandleWidth / 2,
                top: _markerScreen!.dy - _dragHandleHeight,
                width: _dragHandleWidth,
                height: _dragHandleHeight + 8,
                child: GestureDetector(
                  key: const ValueKey('fita_drag_handle'),
                  behavior: HitTestBehavior.opaque,
                  onPanStart: _onDragStart,
                  onPanUpdate: _onDragUpdate,
                  onPanEnd: (_) => _onDragEnd(),
                  onPanCancel: _onDragEnd,
                ),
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
                      border: _editing
                          ? Border.all(color: _editingColor.withAlpha(100))
                          : null,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(30),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      _editing && !_hasMoved
                          ? t.selectFitaMapDragHint
                          : '${_waypoints.length} ${t.selectFitaMapAddedPoints} · '
                                '${t.selectFitaMapNewPoint}: ${_formatCoordinates()}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _editing ? _editingColor : Colors.black87,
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
                  decoration: !_editing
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
                      if (!_editing)
                        ElevatedButton(
                          onPressed: _startAdding,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 4,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                t.selectFitaMapAddPoint,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const FitaAlarmIcon(
                                isActive: true,
                                showSoundBadge: false,
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                            ],
                          ),
                        )
                      else ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 3, right: 8),
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: _editingColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _editingColor.withAlpha(70),
                                  width: 3,
                                  strokeAlign: BorderSide.strokeAlignOutside,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _adding
                                        ? t.selectFitaMapNewWaypoint
                                        : t.selectFitaMapEditingWaypoint,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    t.selectFitaMapEditingHelp,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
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
                              color: _editingColor,
                            ),
                            Expanded(
                              child: Slider(
                                value: _meters,
                                min: 10,
                                max: 500,
                                divisions: 49,
                                activeColor: _editingColor,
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
                              color: _editingColor,
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            if (_selectedIndex != null) ...[
                              IconButton(
                                onPressed: _confirmDeleteSelected,
                                tooltip: t.selectFitaMapDeletePoint,
                                icon: const Icon(Icons.delete_outline),
                                color: Colors.red.shade700,
                              ),
                              const SizedBox(width: 4),
                            ],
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
                                  backgroundColor: _editingColor,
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
      for (final name in const ['blue', 'magenta', 'green']) {
        final image = await rootBundle.load(
          'assets/icon/waypoint_selection_$name.png',
        );
        if (!mounted) return;
        await controller.addImage(
          'fita_alarm_icon_$name',
          image.buffer.asUint8List(image.offsetInBytes, image.lengthInBytes),
        );
        if (!mounted) return;
      }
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
        const FillLayerProperties(fillColor: '#1E5BD8', fillOpacity: 0.2),
      );
      if (!mounted) return;
      await controller.addLineLayer(
        'fita_alarm_radius',
        'fita_alarm_radius_outline',
        const LineLayerProperties(
          lineColor: '#1E5BD8',
          lineWidth: 1,
          lineOpacity: 0.6,
        ),
      );
      if (!mounted) return;
      await controller.addFillLayer(
        'fita_alarm_selected_radius',
        'fita_alarm_selected_radius_fill',
        const FillLayerProperties(fillColor: '#C51ED0', fillOpacity: 0.25),
      );
      if (!mounted) return;
      await controller.addLineLayer(
        'fita_alarm_selected_radius',
        'fita_alarm_selected_radius_outline',
        const LineLayerProperties(
          lineColor: '#C51ED0',
          lineWidth: 2,
          lineOpacity: 0.8,
          lineDasharray: [2.0, 2.0],
        ),
      );
      if (!mounted) return;
      await controller.addLayer(
        'fita_alarm',
        'fita_alarm_marker',
        const SymbolLayerProperties(
          iconImage: 'fita_alarm_icon_blue',
          iconSize: 0.3,
          iconAnchor: 'bottom',
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
      );
      if (!mounted) return;
      await controller.addLayer(
        'fita_alarm_reached',
        'fita_alarm_reached_marker',
        const SymbolLayerProperties(
          iconImage: 'fita_alarm_icon_green',
          iconSize: 0.3,
          iconAnchor: 'bottom',
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
      );
      if (!mounted) return;
      await controller.addLayer(
        'fita_alarm_preview',
        'fita_alarm_preview_marker',
        const SymbolLayerProperties(
          iconImage: 'fita_alarm_icon_magenta',
          iconSize: 0.4,
          iconAnchor: 'bottom',
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
      );
      if (!mounted) return;
      await controller.addLayer(
        'fita_alarm_selected',
        'fita_alarm_selected_marker',
        const SymbolLayerProperties(
          iconImage: 'fita_alarm_icon_magenta',
          iconSize: 0.4,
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
    if (controller == null) return;
    _refreshMarkerScreen();
    if (!_styleReady) return;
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
        _buildAllRadiusFeatures(),
      );
      final draft = _selectedWaypoint == null && !_adding ? null : _draftPoint;
      final draftFeature = draft == null
          ? null
          : {
              'type': 'Feature',
              'properties': <String, dynamic>{'index': _selectedIndex ?? -1},
              'geometry': {
                'type': 'Point',
                'coordinates': [draft.longitude, draft.latitude],
              },
            };
      await controller.setGeoJsonSource('fita_alarm_preview', {
        'type': 'FeatureCollection',
        'features': [if (_adding && draftFeature != null) draftFeature],
      });
      await controller.setGeoJsonSource('fita_alarm_selected', {
        'type': 'FeatureCollection',
        'features': [
          if (!_adding && _selectedIndex != null && draftFeature != null)
            draftFeature,
        ],
      });
      await controller.setGeoJsonSource(
        'fita_alarm_selected_radius',
        draft == null
            ? {'type': 'FeatureCollection', 'features': []}
            : _buildRadiusFeatureCollection(draft, _meters),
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

  Map<String, dynamic> _buildAllRadiusFeatures() {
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
    ];
    return {'type': 'FeatureCollection', 'features': features};
  }

  void _setMeters(double meters) {
    setState(() {
      _meters = meters;
      _lastMeters = meters;
    });
    _preferences?.setDouble(_metersKey, meters);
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
      if (markerIndex != _selectedIndex) _selectWaypoint(markerIndex);
    } else if (_editing) {
      _cancelEditing();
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
      if (index == _selectedIndex) continue;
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
    final selected = _waypoints[closestIndex];
    final target = LatLng(selected.latitude, selected.longitude);
    setState(() {
      _selectedIndex = closestIndex;
      _adding = false;
      _hasMoved = false;
      _draftPoint = target;
      _meters = selected.meters;
    });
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

  double get _pixelScale => defaultTargetPlatform == TargetPlatform.android
      ? MediaQuery.devicePixelRatioOf(context)
      : 1.0;

  // Posició en pantalla (px lògics) de la fita editada, per situar-hi l'àrea
  // d'arrossegament que va per sobre del mapa.
  Future<void> _refreshMarkerScreen() async {
    if (_dragging) return;
    final controller = mapController;
    final draft = _draftPoint;
    if (controller == null || !_editing || draft == null) {
      if (_markerScreen != null && mounted) {
        setState(() => _markerScreen = null);
      }
      return;
    }
    try {
      final point = await controller.toScreenLocation(draft);
      if (!mounted || _dragging) return;
      final scale = _pixelScale;
      setState(
        () => _markerScreen = Offset(
          point.x.toDouble() / scale,
          point.y.toDouble() / scale,
        ),
      );
    } catch (error) {
      debugPrint('Error projecting fita marker: $error');
    }
  }

  // Àrea circular sobre el cercle de proximitat perquè també serveixi per
  // arrossegar la fita; un toc simple cancel·la l'edició com al mapa.
  List<Widget> _circleDragHandle() {
    final center = _markerScreen;
    final draft = _draftPoint;
    final zoom = mapController?.cameraPosition?.zoom;
    if (center == null || draft == null || zoom == null) return const [];
    final metersPerPixel =
        78271.517 *
        math.cos(draft.latitude * math.pi / 180) /
        math.pow(2, zoom);
    if (metersPerPixel <= 0) return const [];
    final radius = (_meters / metersPerPixel).clamp(0.0, 4000.0);
    if (radius < 8) return const [];
    return [
      Positioned(
        left: center.dx - radius,
        top: center.dy - radius,
        width: radius * 2,
        height: radius * 2,
        child: ClipOval(
          child: GestureDetector(
            key: const ValueKey('fita_circle_drag_handle'),
            behavior: HitTestBehavior.opaque,
            onTap: _cancelEditing,
            onPanStart: _onDragStart,
            onPanUpdate: _onDragUpdate,
            onPanEnd: (_) => _onDragEnd(),
            onPanCancel: _onDragEnd,
          ),
        ),
      ),
    ];
  }

  void _onDragStart(DragStartDetails details) {
    _dragging = true;
    _dragTarget = _markerScreen;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final target = _dragTarget;
    if (target == null) return;
    final next = target + details.delta;
    _dragTarget = next;
    setState(() {
      _markerScreen = next;
      _hasMoved = true;
    });
    _applyDrag();
  }

  Future<void> _applyDrag() async {
    if (_dragBusy) return;
    _dragBusy = true;
    try {
      while (true) {
        final target = _dragTarget;
        final controller = mapController;
        if (target == null || controller == null) break;
        final scale = _pixelScale;
        final location = await controller.toLatLng(
          math.Point(target.dx * scale, target.dy * scale),
        );
        if (!mounted) return;
        setState(() => _draftPoint = location);
        await _updateFitaMapFeatures();
        if (_dragTarget == target) break;
      }
    } catch (error) {
      debugPrint('Error dragging fita marker: $error');
    } finally {
      _dragBusy = false;
      if (!_dragging && mounted) _refreshMarkerScreen();
    }
  }

  void _onDragEnd() {
    _dragging = false;
    if (!_dragBusy) _refreshMarkerScreen();
  }

  void _startAdding() {
    setState(() {
      _adding = true;
      _selectedIndex = null;
      _hasMoved = false;
      _meters = _lastMeters;
      _draftPoint = mapController?.cameraPosition?.target ?? _initialTarget;
    });
    _updateFitaMapFeatures();
  }

  void _cancelEditing() {
    setState(() {
      _adding = false;
      _selectedIndex = null;
      _draftPoint = null;
    });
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
    if (await _confirm(t.selectFitaMapDeleteAllConfirm)) _deleteAllWaypoints();
  }

  void _deleteSelectedWaypoint() {
    final index = _selectedIndex;
    if (index == null || index >= _waypoints.length) return;
    setState(() {
      _waypoints.removeAt(index);
      _selectedIndex = null;
      _draftPoint = null;
    });
    _updateFitaMapFeatures();
  }

  void _deleteAllWaypoints() {
    setState(() {
      _waypoints.clear();
      _selectedIndex = null;
      _adding = false;
      _draftPoint = null;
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

  void _onCameraIdle() {
    final position = mapController?.cameraPosition;
    if (position != null && mounted) {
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
    final target = _editing ? _draftPoint : null;
    if (target == null) return '--';
    return '${target.latitude.toStringAsFixed(4)}, ${target.longitude.toStringAsFixed(4)}';
  }

  void _saveWaypoints() {
    final point = _draftPoint;
    if (point == null) return;
    final index = _selectedIndex;
    setState(() {
      if (index != null && index < _waypoints.length) {
        final previous = _waypoints[index];
        final unchanged =
            previous.meters == _meters &&
            previous.latitude == point.latitude &&
            previous.longitude == point.longitude;
        _waypoints[index] = FitaWaypoint(
          latitude: point.latitude,
          longitude: point.longitude,
          meters: _meters,
          reached: unchanged && previous.reached,
        );
      } else {
        _waypoints.add(
          FitaWaypoint(
            latitude: point.latitude,
            longitude: point.longitude,
            meters: _meters,
          ),
        );
      }
      _adding = false;
      _selectedIndex = null;
      _draftPoint = null;
    });
    _updateFitaMapFeatures();
  }
}
