import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/utils/map_layers.dart';

class _FakeMapController implements MapLibreMapController {
  final List<String> addedImages = [];
  final Map<String, bool> imageSdf = {};
  final List<String> addedSources = [];
  final Map<String, Map<String, dynamic>> sources = {};
  final Map<String, SymbolLayerProperties> symbolLayers = {};

  @override
  Future<List<String>> getSourceIds() async => addedSources;

  @override
  Future<List<dynamic>> getLayerIds() async => symbolLayers.keys.toList();

  @override
  Future<void> addImage(
    String name,
    Uint8List bytes, [
    bool sdf = false,
  ]) async {
    addedImages.add(name);
    imageSdf[name] = sdf;
  }

  @override
  Future<void> addSource(String sourceId, SourceProperties properties) async {
    addedSources.add(sourceId);
    if (properties is GeojsonSourceProperties && properties.data != null) {
      sources[sourceId] = Map<String, dynamic>.from(
        properties.data as Map<dynamic, dynamic>,
      );
    }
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
    if (properties is SymbolLayerProperties) {
      symbolLayers[layerId] = properties;
    }
  }

  @override
  Future<void> setGeoJsonSource(
    String sourceId,
    Map<String, dynamic> geojson,
  ) async {
    sources[sourceId] = geojson;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'buildFitaAlarmGeoJson sets grey when disabled even if fites reached',
    () {
      const waypoints = [
        FitaWaypoint(
          latitude: 41.9,
          longitude: 2.8,
          meters: 50,
          reached: false,
        ),
        FitaWaypoint(latitude: 42.0, longitude: 2.9, meters: 50, reached: true),
      ];

      final enabledGeo = buildFitaAlarmGeoJson(waypoints, enabled: true);
      final enabledFeatures = enabledGeo['features'] as List<dynamic>;
      expect(enabledFeatures, hasLength(2));
      expect(enabledFeatures[0]['properties'], {
        'disabled': false,
        'reached': false,
      });
      expect(enabledFeatures[1]['properties'], {
        'disabled': false,
        'reached': true,
      });

      final disabledGeo = buildFitaAlarmGeoJson(waypoints, enabled: false);
      final disabledFeatures = disabledGeo['features'] as List<dynamic>;
      expect(disabledFeatures[0]['properties'], {
        'disabled': true,
        'reached': false,
      });
      expect(disabledFeatures[1]['properties'], {
        'disabled': true,
        'reached': false,
      });
    },
  );

  test(
    'setupFitaAlarmLayer uses 10% smaller non-overlapping bordered markers',
    () async {
      final controller = _FakeMapController();

      await setupFitaAlarmLayer(controller);

      expect(
        controller.addedImages,
        containsAll([
          'fita_alarm_icon_red',
          'fita_alarm_icon_gray',
          'fita_alarm_icon_green',
        ]),
      );
      expect(controller.addedSources, contains('fita_alarm_main_source'));

      final layer = controller.symbolLayers['fita_alarm_main_layer'];
      expect(layer, isNotNull);
      expect(layer!.iconSize, closeTo(0.27, 1e-9));
      expect(layer.iconAnchor, 'bottom');
      expect(layer.iconAllowOverlap, isFalse);
      expect(layer.iconIgnorePlacement, isFalse);

      updateFitaAlarmSource(controller, const [
        FitaWaypoint(latitude: 41.9, longitude: 2.8, meters: 50),
      ], enabled: false);
      final features =
          controller.sources['fita_alarm_main_source']!['features']
              as List<dynamic>;
      expect(features, hasLength(1));
      expect(features.first['geometry']['coordinates'], [2.8, 41.9]);
      expect(features.first['properties']['disabled'], isTrue);
    },
  );
}
