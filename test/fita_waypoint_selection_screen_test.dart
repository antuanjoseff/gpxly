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
import 'package:strack_rec/notifiers/helpers/alarm_engine.dart';
import 'package:strack_rec/notifiers/helpers/track_sounds.dart';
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

  @override
  void setFitaLocation(double latitude, double longitude) {
    state = state.copyWith(fitaLatitude: latitude, fitaLongitude: longitude);
  }

  @override
  void setFitaAlarm(bool enabled, double meters) {
    state = state.copyWith(fitaEnabled: enabled, fitaMeters: meters);
  }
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
  _MapController({this.target});

  LatLng? target;
  final cameras = <dynamic>[];
  final features = <List<dynamic>>[];
  final layers = <String>[];
  final images = <String, Uint8List>{};
  SymbolLayerProperties? markerProperties;

  @override
  CameraPosition? get cameraPosition =>
      target == null ? null : CameraPosition(target: target!);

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

  testWidgets('map preserves the selected point and saves configuration', (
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
    expect(map.initialCameraPosition.target, const LatLng(43, 4));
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
    expect(controller.cameras, isEmpty);

    selectedPoint.value = null;
    await tester.pump();
    expect(controller.features.last, isEmpty);
    map.onUserLocationUpdated!(_userLocation(41.1, 2.1));
    map.onUserLocationUpdated!(_userLocation(41.2, 2.2));
    await tester.pump();
    expect(controller.cameras, hasLength(1));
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
    await tester.tap(find.byIcon(Icons.tune).at(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final screen = tester.widget<FitaWaypointSelectionScreen>(
      find.byType(FitaWaypointSelectionScreen),
    );
    expect(screen.selectedPoint, const LatLng(42, 3));
    expect(screen.initialMeters, 50);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.byIcon(Icons.add));
    expect(tester.widget<Slider>(find.byType(Slider).last).value, 50);
    await tester.pump();
    expect(tester.widget<Slider>(find.byType(Slider).last).value, 60);
    await tester.tap(find.text('CANCEL·LAR'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AlarmSettingsTab)),
    );
    expect(container.read(alarmSettingsProvider).fitaMeters, 50);
    expect(container.read(alarmSettingsProvider).fitaLatitude, 42);

    await tester.tap(find.byIcon(Icons.tune).at(1));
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
    selectionMap.onMapCreated!(_MapController(target: const LatLng(44, 5)));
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
    await tester.pumpAndSettle();
    final settings = container.read(alarmSettingsProvider);
    expect(settings.fitaLatitude, 44);
    expect(settings.fitaLongitude, 5);
    expect(settings.fitaMeters, 60);
    expect(settings.fitaEnabled, isFalse);
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });
}
