import 'dart:io';
import 'dart:math' show Point;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:strack_rec/l10n/app_localizations.dart';
import 'package:strack_rec/models/user_position.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/notifiers/helpers/alarm_engine.dart';
import 'package:strack_rec/notifiers/helpers/track_sounds.dart';
import 'package:strack_rec/notifiers/location_notifier.dart';
import 'package:strack_rec/notifiers/map_bearing_provider.dart';
import 'package:strack_rec/notifiers/offline_maps_notifier.dart';
import 'package:strack_rec/screens/fita_waypoint_selection_screen.dart';
import 'package:strack_rec/screens/main_map/widgets/map_selection_reticle.dart';
import 'package:strack_rec/screens/settings/tabs/alarm_settings_tab.dart';
import 'package:strack_rec/widgets/compass_widget.dart';

class _Location extends LocationNotifier {
  @override
  UserPosition build() => UserPosition(
    position: const LatLng(41, 2),
    altitude: 0,
    isHgtFixed: false,
    timestamp: DateTime.utc(2026),
    accuracy: 5,
  );
}

class _Settings extends AlarmSettingsNotifier {
  _Settings(this.enabled);

  final bool enabled;

  @override
  AlarmSettings build() =>
      AlarmSettings(fitaEnabled: enabled, fitaLatitude: 42, fitaLongitude: 3);

  @override
  void setFitaLocation(double latitude, double longitude) {
    state = state.copyWith(fitaLatitude: latitude, fitaLongitude: longitude);
  }

  @override
  void setFitaAlarm(bool enabled, double meters, {bool resetReached = true}) {
    state = state.copyWith(fitaEnabled: enabled, fitaMeters: meters);
  }
}

class _MultipleWaypointSettings extends AlarmSettingsNotifier {
  @override
  AlarmSettings build() => const AlarmSettings(
    fitaEnabled: true,
    fitaWaypoints: [
      FitaWaypoint(latitude: 42, longitude: 3, meters: 50),
      FitaWaypoint(latitude: 43, longitude: 4, meters: 120),
    ],
  );
}

class _OfflineMaps extends OfflineMapsNotifier {
  @override
  OfflineMapsState build() => const OfflineMapsState(
    enabled: false,
    loadingRegions: false,
    regions: [],
    mapFocusRevision: 0,
    mapFocusRegionId: null,
  );
}

class _Sounds implements TrackSounds {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MapController implements MapLibreMapController {
  _MapController({this.target, this.zoom = 13});

  LatLng? target;
  double zoom;
  final cameras = <dynamic>[];
  final sourceData = <String, Map<String, dynamic>>{};
  final layers = <String>[];
  final images = <String, Uint8List>{};
  @override
  final onFeatureTapped = <OnFeatureInteractionCallback>[];
  SymbolLayerProperties? markerProperties;
  final lineProperties = <String, LineLayerProperties>{};

  @override
  CameraPosition? get cameraPosition =>
      target == null ? null : CameraPosition(target: target!, zoom: zoom);

  @override
  Future<Point> toScreenLocation(LatLng latLng) async =>
      const Point<double>(100, 200);

  @override
  Future<LatLng> toLatLng(Point screenLocation) async =>
      LatLng(screenLocation.y / 10, screenLocation.x / 10);

  @override
  Future<List<dynamic>> queryRenderedFeatures(
    Point<double> point,
    List<String> layerIds,
    List<Object>? filter,
  ) async => [];

  @override
  Future<bool?> animateCamera(CameraUpdate update, {Duration? duration}) async {
    cameras.add(update.toJson());
    return true;
  }

  @override
  Future<void> addSource(String sourceid, SourceProperties properties) async {}

  @override
  Future<void> addImage(
    String name,
    Uint8List bytes, [
    bool sdf = false,
  ]) async {
    images[name] = bytes;
  }

  @override
  Future<void> addLayer(
    String sourceId,
    String layerId,
    LayerProperties properties, {
    String? belowLayerId,
    bool enableInteraction = true,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    dynamic filter,
  }) async {
    layers.add(layerId);
    if (properties is SymbolLayerProperties && layerId == 'fita_alarm_marker') {
      markerProperties = properties;
    }
  }

  @override
  Future<void> addFillLayer(
    String sourceId,
    String layerId,
    FillLayerProperties properties, {
    String? belowLayerId,
    bool enableInteraction = true,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    dynamic filter,
  }) async {
    layers.add(layerId);
  }

  @override
  Future<void> addLineLayer(
    String sourceId,
    String layerId,
    LineLayerProperties properties, {
    String? belowLayerId,
    bool enableInteraction = true,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    dynamic filter,
  }) async {
    layers.add(layerId);
    lineProperties[layerId] = properties;
  }

  @override
  Future<void> setGeoJsonSource(
    String sourceId,
    Map<String, dynamic> data,
  ) async {
    sourceData[sourceId] = data;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserLocation _userLocation(double latitude, double longitude) => UserLocation(
  position: LatLng(latitude, longitude),
  altitude: null,
  bearing: null,
  speed: null,
  horizontalAccuracy: null,
  verticalAccuracy: null,
  timestamp: DateTime.utc(2026),
  heading: null,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each fita alarm completion marks only that waypoint reached', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [
        alarmSettingsProvider.overrideWith(_MultipleWaypointSettings.new),
        locationProvider.overrideWith(_Location.new),
        alarmEngineProvider.overrideWith(
          (ref) => AlarmEngine(ref, sounds: _Sounds()),
        ),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(alarmSettingsProvider.notifier);

    notifier.completeFitaWaypoint(0);
    var settings = container.read(alarmSettingsProvider);
    expect(settings.fitaEnabled, isTrue);
    expect(settings.fitaReached, isFalse);
    expect(settings.fitaWaypoints[0].reached, isTrue);
    expect(settings.fitaWaypoints[1].reached, isFalse);

    notifier.completeFitaWaypoint(1);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    settings = container.read(alarmSettingsProvider);
    expect(settings.fitaEnabled, isFalse);
    expect(settings.fitaReached, isTrue);
    expect(settings.fitaWaypoints.every((point) => point.reached), isTrue);
  });

  testWidgets('map preserves the selected point and saves configuration', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    tester.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.reset);
    final directory = Directory.systemTemp.createTempSync('fita-map-test-');
    final glyph = File('${directory.path}/glyphs/test/0-255.pbf');
    glyph.createSync(recursive: true);
    addTearDown(() => directory.deleteSync(recursive: true));

    final messenger = tester.binding.defaultBinaryMessenger;
    const locationChannel = MethodChannel('flutter.baseflow.com/geolocator');
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(locationChannel, (call) async {
      switch (call.method) {
        case 'isLocationServiceEnabled':
          return true;
        case 'checkPermission':
          return 2;
      }
      throw StateError('Unexpected location call: ${call.method}');
    });
    messenger.setMockMethodCallHandler(pathChannel, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory') {
        return directory.path;
      }
      throw StateError('Unexpected path call: ${call.method}');
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(locationChannel, null);
      messenger.setMockMethodCallHandler(pathChannel, null);
    });

    final selectedPoint = ValueNotifier<LatLng?>(const LatLng(43, 4));
    addTearDown(selectedPoint.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationProvider.overrideWith(_Location.new),
          alarmSettingsProvider.overrideWith(() => _Settings(false)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ValueListenableBuilder<LatLng?>(
            valueListenable: selectedPoint,
            builder: (_, point, _) => FitaWaypointSelectionScreen(
              selectedPoint: point,
              initialMeters: 50,
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (
        var i = 0;
        i < 50 && find.byType(MapLibreMap).evaluate().isEmpty;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    expect(find.byType(MapLibreMap), findsOneWidget);
    final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
    expect(map.initialCameraPosition.target, const LatLng(41, 2));
    expect(map.initialCameraPosition.zoom, 13);
    expect(map.myLocationEnabled, isTrue);
    expect(map.myLocationTrackingMode, MyLocationTrackingMode.none);

    final mapRect = tester.getRect(find.byType(MapLibreMap));
    final coordinates = find.textContaining('New: --');
    final coordinatesRect = tester.getRect(coordinates);
    expect(find.byType(Slider), findsNothing);
    await tester.tap(find.text('Add'));
    await tester.pump();
    expect(find.text('Edit mode: drag the purple point'), findsOneWidget);
    expect(find.text('New waypoint'), findsOneWidget);
    expect(
      find.text('Drag the icon on the map to move it or adjust the radius.'),
      findsOneWidget,
    );
    expect(tester.widget<Slider>(find.byType(Slider)).value, 10);
    expect(
      tester.widget<Slider>(find.byType(Slider)).activeColor,
      const Color(0xFF9420A8),
    );
    final sliderRect = tester.getRect(find.byType(Slider));
    expect(find.byType(MapFullScreenReticle), findsNothing);
    expect(coordinatesRect.top, greaterThan(mapRect.top));
    expect(coordinatesRect.bottom, lessThan(mapRect.center.dy));
    expect(sliderRect.top, greaterThan(mapRect.center.dy));
    expect(sliderRect.bottom, lessThan(mapRect.bottom));
    final cancelRect = tester.getRect(find.byIcon(Icons.check));
    expect(cancelRect.bottom, lessThan(mapRect.bottom - 24));
    expect(cancelRect.bottom, greaterThan(mapRect.bottom - 100));
    final hitTargets = tester
        .hitTestOnBinding(coordinatesRect.center)
        .path
        .map((entry) => entry.target);
    expect(
      hitTargets,
      isNot(
        contains(
          tester.renderObject(find.text('Edit mode: drag the purple point')),
        ),
      ),
    );
    expect(hitTargets, contains(tester.renderObject(find.byType(MapLibreMap))));

    final controller = _MapController();
    final bearingContainer = ProviderScope.containerOf(
      tester.element(find.byType(FitaWaypointSelectionScreen)),
    );
    bearingContainer.read(mapBearingProvider.notifier).update(120);
    map.onMapCreated!(controller);
    await tester.pump();
    expect(bearingContainer.read(mapBearingProvider), 0);
    map.onCameraMove!(const CameraPosition(target: LatLng(41, 2), bearing: 90));
    await tester.pump();
    expect(bearingContainer.read(mapBearingProvider), 90);
    final rotations = find.descendant(
      of: find.byType(CompassScalePanel),
      matching: find.byType(AnimatedRotation),
    );
    expect(rotations, findsNWidgets(2));
    expect(tester.widget<AnimatedRotation>(rotations.first).turns, -0.25);
    await tester.tap(find.byType(CompassScalePanel));
    expect(controller.cameras.single, CameraUpdate.bearingTo(0).toJson());
    controller.cameras.clear();
    map.onStyleLoadedCallback!();
    await tester.runAsync(() async {
      for (var i = 0; i < 50 && controller.sourceData.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    expect(controller.layers, [
      'fita_alarm_radius_fill',
      'fita_alarm_radius_outline',
      'fita_alarm_selected_radius_fill',
      'fita_alarm_selected_radius_outline',
      'fita_alarm_marker',
      'fita_alarm_reached_marker',
      'fita_alarm_preview_marker',
      'fita_alarm_selected_marker',
    ]);
    expect(controller.images['fita_alarm_icon_blue'], isNotEmpty);
    expect(controller.images['fita_alarm_icon_magenta'], isNotEmpty);
    expect(controller.markerProperties?.iconImage, 'fita_alarm_icon_blue');
    expect(controller.markerProperties?.iconSize, 0.3);
    expect(controller.markerProperties?.iconAnchor, 'bottom');
    expect(controller.markerProperties?.iconAllowOverlap, isTrue);
    expect(
      controller
          .lineProperties['fita_alarm_selected_radius_outline']
          ?.lineDasharray,
      [2.0, 2.0],
    );
    expect(
      controller.lineProperties['fita_alarm_radius_outline']?.lineDasharray,
      isNull,
    );
    final markerFeatures =
        controller.sourceData['fita_alarm']!['features'] as List<dynamic>;
    expect(markerFeatures, hasLength(1));
    final marker = markerFeatures.single as Map<String, dynamic>;
    final geometry = marker['geometry'] as Map<String, dynamic>;
    expect(geometry['coordinates'], [4, 43]);
    final radiusFeatures =
        controller.sourceData['fita_alarm_radius']!['features']
            as List<dynamic>;
    expect(radiusFeatures, hasLength(1));
    expect(
      controller.sourceData['fita_alarm_selected_radius']!['features'],
      hasLength(1),
    );
    expect(
      (controller.sourceData['fita_alarm_preview']!['features'] as List)
          .single['geometry']['coordinates'],
      [2, 41],
    );
    final radiusGeometry =
        (radiusFeatures.first as Map<String, dynamic>)['geometry']
            as Map<String, dynamic>;
    expect(radiusGeometry['type'], 'Polygon');
    expect(
      (radiusGeometry['coordinates'] as List<dynamic>).single,
      hasLength(65),
    );

    map.onUserLocationUpdated!(_userLocation(41.1, 2.1));
    map.onUserLocationUpdated!(_userLocation(41.2, 2.2));
    await tester.pump();
    expect(controller.cameras, hasLength(1));
    expect(controller.cameras.single, [
      'newLatLng',
      const LatLng(41.1, 2.1).toJson(),
    ]);

    selectedPoint.value = null;
    await tester.pump();
    expect(controller.sourceData['fita_alarm']!['features'], isEmpty);
    expect(controller.sourceData['fita_alarm_radius']!['features'], isEmpty);
    map.onUserLocationUpdated!(_userLocation(41.1, 2.1));
    map.onUserLocationUpdated!(_userLocation(41.2, 2.2));
    await tester.pump();
    expect(controller.cameras, hasLength(1));
    selectedPoint.value = const LatLng(42, 3);
    await tester.pump();
    expect(controller.sourceData['fita_alarm']!['features'], hasLength(1));
    final updatedMarker =
        (controller.sourceData['fita_alarm']!['features'] as List<dynamic>)
                .single
            as Map<String, dynamic>;
    expect((updatedMarker['geometry'] as Map<String, dynamic>)['coordinates'], [
      3,
      42,
    ]);
    // La fita nova es pot arrossegar; qualsevol toc al mapa la descarta.
    final handle = find.byKey(const ValueKey('fita_drag_handle'));
    await tester.drag(handle, const Offset(60, 20));
    await tester.pump();
    expect(find.text('Edit mode: drag the purple point'), findsNothing);
    final dragged =
        (controller.sourceData['fita_alarm_preview']!['features'] as List)
            .single['geometry']['coordinates'];
    expect(dragged[0], greaterThan(10));
    expect(dragged[1], greaterThan(20));
    expect(
      find.textContaining(
        'New: ${(dragged[1] as double).toStringAsFixed(4)}, '
        '${(dragged[0] as double).toStringAsFixed(4)}',
      ),
      findsOneWidget,
    );
    map.onMapClick!(const Point<double>(0, 0), const LatLng(10, 10));
    await tester.pump();
    expect(controller.sourceData['fita_alarm_preview']!['features'], isEmpty);
    expect(find.byType(Slider), findsNothing);

    map.onMapClick!(const Point<double>(0, 0), const LatLng(42, 3));
    await tester.pump();
    expect(find.text('Edit mode: drag the purple point'), findsOneWidget);
    expect(find.text('Editing waypoint'), findsOneWidget);
    expect(find.byTooltip('Delete selected point'), findsOneWidget);
    expect(
      controller.sourceData['fita_alarm_selected']!['features'],
      hasLength(1),
    );
    // Una fita existent seleccionada s'arrossega i es desa.
    await tester.drag(handle, const Offset(60, 20));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.check));
    await tester.pump();
    final moved =
        (controller.sourceData['fita_alarm']!['features'] as List)
                .single['geometry']['coordinates']
            as List;
    expect(moved[0], greaterThan(10));
    map.onMapClick!(
      const Point<double>(0, 0),
      LatLng(moved[1] as double, moved[0] as double),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Delete selected point'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DELETE'));
    await tester.pumpAndSettle();
    expect(controller.sourceData['fita_alarm']!['features'], isEmpty);

    controller.target = const LatLng(44, 5);
    controller.zoom = 17.5;
    map.onCameraIdle!();
    await tester.pump();
    await tester.pump();
    expect(
      (await SharedPreferences.getInstance()).getDouble('fita_map_zoom'),
      17.5,
    );

    tester.view.reset();
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('alarm-settings'),
        overrides: [
          locationProvider.overrideWith(_Location.new),
          alarmSettingsProvider.overrideWith(() => _Settings(false)),
          alarmProgressProvider.overrideWith((ref) => const Stream.empty()),
          alarmEngineProvider.overrideWith(
            (ref) => AlarmEngine(ref, sounds: _Sounds()),
          ),
          offlineMapsProvider.overrideWith(_OfflineMaps.new),
        ],
        child: const MaterialApp(
          locale: Locale('ca'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AlarmSettingsTab(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings).at(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final screen = tester.widget<FitaWaypointSelectionScreen>(
      find.byType(FitaWaypointSelectionScreen),
    );
    expect(screen.selectedPoint, const LatLng(42, 3));
    expect(screen.initialMeters, 50);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.runAsync(() async {
      for (
        var i = 0;
        i < 50 && find.byType(MapLibreMap).evaluate().isEmpty;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    final firstMap = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
    expect(firstMap.initialCameraPosition.target, const LatLng(41, 2));
    expect(firstMap.initialCameraPosition.zoom, 17.5);
    firstMap.onMapCreated!(
      _MapController(target: const LatLng(46, 6), zoom: 19.25),
    );
    firstMap.onCameraIdle!();
    await tester.pump();
    expect(find.byType(Slider), findsNothing);
    await tester.tap(find.text('Afegir'));
    await tester.pump();
    expect(tester.widget<Slider>(find.byType(Slider)).value, 10);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(tester.widget<Slider>(find.byType(Slider)).value, 20);
    expect(find.text('Mode edició: arrossega el punt morat'), findsOneWidget);
    firstMap.onMapClick!(const Point<double>(0, 0), const LatLng(10, 10));
    await tester.pump();
    expect(find.byType(Slider), findsNothing);
    expect(find.text('Afegir'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AlarmSettingsTab)),
    );
    expect(container.read(alarmSettingsProvider).fitaMeters, 50);
    expect(container.read(alarmSettingsProvider).fitaLatitude, 42);

    await tester.tap(find.byIcon(Icons.settings).at(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(() async {
      for (
        var i = 0;
        i < 50 && find.byType(MapLibreMap).evaluate().isEmpty;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    final selectionMap = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
    expect(selectionMap.initialCameraPosition.target, const LatLng(41, 2));
    expect(selectionMap.initialCameraPosition.zoom, 19.25);
    selectionMap.onMapCreated!(_MapController(target: const LatLng(44, 5)));
    await tester.pump();
    await tester.tap(find.text('Afegir'));
    await tester.pump();
    tester.widget<Slider>(find.byType(Slider).last).onChanged!(10);
    await tester.pump();
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.remove))
          .onPressed,
      isNull,
    );
    tester.widget<Slider>(find.byType(Slider).last).onChanged!(500);
    await tester.pump();
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.add))
          .onPressed,
      isNull,
    );
    tester.widget<Slider>(find.byType(Slider).last).onChanged!(50);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    await tester.tap(find.text('Desa'));
    await tester.pump();
    expect(find.byType(Slider), findsNothing);
    expect(find.text('Afegir'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final settings = container.read(alarmSettingsProvider);
    expect(settings.fitaLatitude, 42);
    expect(settings.fitaLongitude, 3);
    expect(settings.fitaMeters, 50);
    expect(settings.configuredFitaWaypoints, hasLength(2));
    expect(settings.configuredFitaWaypoints.last.latitude, 44);
    expect(settings.configuredFitaWaypoints.last.longitude, 5);
    expect(settings.configuredFitaWaypoints.last.meters, 60);
    expect(settings.fitaEnabled, isFalse);
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });
}
