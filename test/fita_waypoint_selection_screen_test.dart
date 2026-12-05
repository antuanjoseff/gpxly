import 'dart:io';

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
import 'package:strack_rec/notifiers/location_notifier.dart';
import 'package:strack_rec/notifiers/offline_maps_notifier.dart';
import 'package:strack_rec/screens/fita_waypoint_selection_screen.dart';
import 'package:strack_rec/screens/settings/tabs/alarm_settings_tab.dart';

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

class _MapController implements MapLibreMapController {
  final cameras = <dynamic>[];
  final features = <List<dynamic>>[];
  final layers = <String>[];
  final images = <String, Uint8List>{};
  SymbolLayerProperties? markerProperties;

  @override
  CameraPosition? get cameraPosition => null;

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
    if (properties is SymbolLayerProperties) markerProperties = properties;
  }

  @override
  Future<void> setGeoJsonSource(
    String sourceId,
    Map<String, dynamic> data,
  ) async {
    features.add(data['features'] as List<dynamic>);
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

  testWidgets('map centers once and shows the previously selected point', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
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
            builder: (_, point, _) =>
                FitaWaypointSelectionScreen(selectedPoint: point),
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
    expect(map.myLocationEnabled, isTrue);
    expect(map.myLocationTrackingMode, MyLocationTrackingMode.none);

    final controller = _MapController();
    map.onMapCreated!(controller);
    map.onStyleLoadedCallback!();
    await tester.runAsync(() async {
      for (var i = 0; i < 50 && controller.features.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    expect(controller.layers, ['fita_alarm_marker']);
    expect(controller.images['fita_alarm_icon'], isNotEmpty);
    expect(controller.markerProperties?.iconImage, 'fita_alarm_icon');
    expect(controller.markerProperties?.iconSize, 0.3);
    expect(controller.markerProperties?.iconAnchor, 'bottom');
    expect(controller.markerProperties?.iconAllowOverlap, isTrue);
    expect(controller.features.last.length, 1);
    final marker = controller.features.last.single as Map<String, dynamic>;
    final geometry = marker['geometry'] as Map<String, dynamic>;
    expect(geometry['coordinates'], [4, 43]);

    map.onUserLocationUpdated!(_userLocation(41.1, 2.1));
    map.onUserLocationUpdated!(_userLocation(41.2, 2.2));
    await tester.pump();
    expect(controller.cameras, hasLength(1));
    final camera = controller.cameras.single as List<dynamic>;
    expect(camera.first, 'newLatLng');
    expect((camera.last as List<dynamic>)[0], closeTo(41.1, 0.000001));
    expect((camera.last as List<dynamic>)[1], closeTo(2.1, 0.000001));

    selectedPoint.value = null;
    await tester.pump();
    expect(controller.features.last, isEmpty);
    selectedPoint.value = const LatLng(42, 3);
    await tester.pump();
    expect(controller.features.last, hasLength(1));
    final updatedMarker =
        controller.features.last.single as Map<String, dynamic>;
    expect((updatedMarker['geometry'] as Map<String, dynamic>)['coordinates'], [
      3,
      42,
    ]);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('alarm-settings'),
        overrides: [
          locationProvider.overrideWith(_Location.new),
          alarmSettingsProvider.overrideWith(() => _Settings(false)),
          alarmProgressProvider.overrideWith((ref) => const Stream.empty()),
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
    await tester.tap(find.byIcon(Icons.tune).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tria al mapa'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    var screen = tester.widget<FitaWaypointSelectionScreen>(
      find.byType(FitaWaypointSelectionScreen),
    );
    expect(screen.selectedPoint, const LatLng(42, 3));
    Navigator.of(
      tester.element(find.byType(FitaWaypointSelectionScreen)),
    ).pop(const LatLng(44, 5));
    await tester.pumpAndSettle();
    expect(find.text('44.0000, 5.0000'), findsOneWidget);
    await tester.tap(find.text('Tria al mapa'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    screen = tester.widget<FitaWaypointSelectionScreen>(
      find.byType(FitaWaypointSelectionScreen),
    );
    expect(screen.selectedPoint, const LatLng(44, 5));
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });
}
