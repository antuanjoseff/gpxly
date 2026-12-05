import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:strack_rec/l10n/app_localizations.dart';
import 'package:strack_rec/models/alarm_progress.dart';
import 'package:strack_rec/models/user_position.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/notifiers/helpers/alarm_engine.dart';
import 'package:strack_rec/notifiers/helpers/track_sounds.dart';
import 'package:strack_rec/notifiers/location_notifier.dart';
import 'package:strack_rec/screens/fita_waypoint_selection_screen.dart';
import 'package:strack_rec/screens/main_map/widgets/map_selection_reticle.dart';
import 'package:strack_rec/screens/settings/tabs/alarm_settings_tab.dart';

class PreviewSettings extends AlarmSettingsNotifier {
  PreviewSettings(
    this.enabled, {
    this.fitaEnabled = false,
    this.fitaPoint,
    this.fitaReached = false,
    this.alarmCount = 0,
  });

  final bool enabled;
  final bool fitaEnabled;
  final LatLng? fitaPoint;
  final bool fitaReached;
  final int alarmCount;

  @override
  AlarmSettings build() => AlarmSettings(
    distanceEnabled: enabled,
    cotaEnabled: enabled,
    accEnabled: enabled,
    accDownEnabled: enabled,
    timeEnabled: enabled,
    fitaEnabled: fitaEnabled,
    fitaLatitude: fitaPoint?.latitude,
    fitaLongitude: fitaPoint?.longitude,
    fitaReached: fitaReached,
    distanceAlarmCount: alarmCount,
    fitaAlarmCount: alarmCount,
    cotaAlarmCount: alarmCount,
    accAlarmCount: alarmCount,
    accDownAlarmCount: alarmCount,
    timeAlarmCount: alarmCount,
  );

  @override
  void setDistanceAlarm(bool enabled, double meters) {
    state = state.copyWith(distanceEnabled: enabled, distanceMeters: meters);
  }

  @override
  void setFitaAlarm(bool enabled, double meters) {
    state = state.copyWith(
      fitaEnabled: enabled,
      fitaMeters: meters,
      fitaReached: enabled ? false : state.fitaReached,
    );
  }

  @override
  void setCotaAlarm(bool enabled, double meters) {
    state = state.copyWith(cotaEnabled: enabled, cotaMeters: meters);
  }

  @override
  void setAccAlarm(bool enabled, double meters) {
    state = state.copyWith(accEnabled: enabled, accMeters: meters);
  }

  @override
  void setAccDownAlarm(bool enabled, double meters) {
    state = state.copyWith(accDownEnabled: enabled, accDownMeters: meters);
  }

  @override
  void setTimeAlarm(bool enabled, int seconds) {
    state = state.copyWith(timeEnabled: enabled, timeSeconds: seconds);
  }
}

class _NoLocation extends LocationNotifier {
  @override
  UserPosition? build() => null;
}

class PreviewSounds implements TrackSounds {
  final played = <String>[];
  double? volume;

  @override
  void setVolume(double value) => volume = value;

  @override
  Future<void> playDistanceAlarm() async => played.add('distance');

  @override
  Future<void> playFitaAlarm() async => played.add('fita');

  @override
  Future<void> playCotaAlarm() async => played.add('cota');

  @override
  Future<void> playAccumulatedAscentAlarm() async => played.add('ascent');

  @override
  Future<void> playAccumulatedDescentAlarm() async => played.add('descent');

  @override
  Future<void> playTimeAlarm() async => played.add('time');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected sound call: ${invocation.memberName}');
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('fita alarm sound is bundled', (tester) async {
    final sound = await rootBundle.load(
      'assets/sound/alarm_waypoint_reached.mp3',
    );
    expect(sound.lengthInBytes, greaterThan(0));
  });

  testWidgets('long press reorders cards and persists across reopening', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final sounds = PreviewSounds();
    Widget screen() => ProviderScope(
      overrides: [
        alarmSettingsProvider.overrideWith(() => PreviewSettings(false)),
        alarmEngineProvider.overrideWith(
          (ref) => AlarmEngine(ref, sounds: sounds),
        ),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AlarmSettingsTab(),
      ),
    );

    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    final oldPosition = tester.getCenter(find.text('Distance'));
    final targetPosition = tester.getCenter(find.text('Altitude'));
    final gesture = await tester.startGesture(oldPosition);
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(targetPosition);
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.up();
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('alarm_card_order'), [
      'fita',
      'cota',
      'distance',
      'ascent',
      'descent',
      'time',
    ]);
    final settings = ProviderScope.containerOf(
      tester.element(find.byType(AlarmSettingsTab)),
    ).read(alarmSettingsProvider);
    expect(settings.distanceEnabled, isFalse);
    expect(
      tester.getCenter(find.text('Distance')).dy,
      greaterThan(oldPosition.dy),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('Distance')).dy,
      greaterThan(tester.getCenter(find.text('Altitude')).dy),
    );
    await tester.tap(find.byIcon(Icons.route));
    await tester.pump();
    expect(sounds.played, ['distance']);
    final distanceCard = find.ancestor(
      of: find.text('Distance'),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Distance',
      ),
    );
    await tester.tap(
      find.descendant(of: distanceCard, matching: find.byIcon(Icons.tune)),
    );
    await tester.pumpAndSettle();
    expect(find.text('100 m'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'saved order ignores unknown and duplicate ids and adds missing cards',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'alarm_card_order': ['time', 'unknown', 'time', 'fita'],
      });
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmSettingsProvider.overrideWith(() => PreviewSettings(false)),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AlarmSettingsTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Time')).dy,
        lessThan(tester.getTopLeft(find.text('Distance')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Time')).dx,
        lessThan(tester.getTopLeft(find.text('Waypoint')).dx),
      );
      for (final icon in [
        Icons.route,
        Icons.location_on,
        Icons.height_outlined,
        Icons.trending_up,
        Icons.trending_down,
        Icons.timer,
      ]) {
        expect(find.byIcon(icon), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'card taps toggle alarms without intercepting sound or settings',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final messenger = tester.binding.defaultBinaryMessenger;
      const locationChannel = MethodChannel('flutter.baseflow.com/geolocator');
      const permissionChannel = MethodChannel(
        'flutter.baseflow.com/permissions/methods',
      );
      var permissionGranted = false;
      var permissionChecks = 0;
      messenger.setMockMethodCallHandler(locationChannel, (call) async {
        switch (call.method) {
          case 'checkPermission':
          case 'requestPermission':
            permissionChecks++;
            return permissionGranted ? 3 : 0;
          case 'isLocationServiceEnabled':
            return true;
        }
        throw StateError('Unexpected location call: ${call.method}');
      });
      messenger.setMockMethodCallHandler(permissionChannel, (call) async {
        if (call.method == 'checkPermissionStatus') return 1;
        throw StateError('Unexpected permission call: ${call.method}');
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(locationChannel, null);
        messenger.setMockMethodCallHandler(permissionChannel, null);
      });

      final sounds = PreviewSounds();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmSettingsProvider.overrideWith(() => PreviewSettings(false)),
            alarmEngineProvider.overrideWith(
              (ref) => AlarmEngine(ref, sounds: sounds),
            ),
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
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AlarmSettingsTab)),
      );
      final titles = [
        'Distància',
        'Fita',
        'Cotes',
        'Desnivell ↑',
        'Desnivell ↓',
        'Temps',
      ];
      List<bool> enabled() {
        final settings = container.read(alarmSettingsProvider);
        return [
          settings.distanceEnabled,
          settings.fitaEnabled,
          settings.cotaEnabled,
          settings.accEnabled,
          settings.accDownEnabled,
          settings.timeEnabled,
        ];
      }

      await tester.tap(find.text(titles.first));
      await tester.pumpAndSettle();
      expect(enabled(), everyElement(isFalse));
      permissionGranted = true;

      for (var i = 0; i < titles.length; i++) {
        final title = find.text(titles[i]);
        await tester.ensureVisible(title);
        final card = find.ancestor(
          of: title,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == titles[i],
          ),
        );
        expect(
          tester.getCenter(title).dy,
          closeTo(tester.getCenter(card).dy, 0.1),
        );
        await tester.tap(title);
        await tester.pumpAndSettle();
        expect(enabled()[i], isTrue);
        expect(tester.widget<Semantics>(card).properties.toggled, isTrue);
        await tester.tapAt(tester.getBottomRight(card) - const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(enabled()[i], isFalse);
        expect(tester.widget<Semantics>(card).properties.toggled, isFalse);
      }
      expect(find.text('ON'), findsNothing);
      expect(find.text('OFF'), findsNothing);

      await tester.ensureVisible(find.byIcon(Icons.route));
      final checksBeforeButtons = permissionChecks;
      await tester.tap(find.byIcon(Icons.route));
      await tester.pump();
      expect(sounds.played, ['distance']);
      expect(enabled(), everyElement(isFalse));
      await tester.tap(find.byIcon(Icons.tune).first);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(enabled(), everyElement(isFalse));
      expect(permissionChecks, checksBeforeButtons);
      expect(tester.takeException(), isNull);
    },
  );

  for (final enabled in [false, true]) {
    testWidgets('fita icon matches other alarm icons when enabled=$enabled', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmSettingsProvider.overrideWith(
              () => PreviewSettings(enabled, fitaEnabled: enabled),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AlarmSettingsTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Finder iconArea(IconData icon) => find
          .ancestor(
            of: find.byIcon(icon),
            matching: find.byType(GestureDetector),
          )
          .first;

      final distanceSize = tester.getRect(iconArea(Icons.route)).size;
      final fitaSize = tester.getRect(iconArea(Icons.location_on)).size;
      expect(fitaSize.width, closeTo(distanceSize.width, 0.01));
      expect(fitaSize.height, closeTo(distanceSize.height, 0.01));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('map controls fit in supported locales', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final directory = Directory.systemTemp.createTempSync('fita-locale-test-');
    File('${directory.path}/glyphs/test/0-255.pbf').createSync(recursive: true);
    addTearDown(() => directory.deleteSync(recursive: true));
    final messenger = tester.binding.defaultBinaryMessenger;
    const locationChannel = MethodChannel('flutter.baseflow.com/geolocator');
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(locationChannel, (call) async {
      if (call.method == 'isLocationServiceEnabled') return false;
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

    for (final locale in AppLocalizations.supportedLocales.where(
      GlobalMaterialLocalizations.delegate.isSupported,
    )) {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(locale),
          overrides: [locationProvider.overrideWith(_NoLocation.new)],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const FitaWaypointSelectionScreen(
              selectedPoint: LatLng(41.9831, -122.8663),
              initialMeters: 50,
            ),
          ),
        ),
      );
      await tester.pump();
      final screen = find.byType(FitaWaypointSelectionScreen);
      final label = AppLocalizations.of(
        tester.element(screen),
      )!.alarmsFitaLabel;
      expect(find.text(label), findsOneWidget, reason: '$locale');
      expect(find.text('50 m'), findsOneWidget, reason: '$locale');
      final reticle = find.byType(MapFullScreenReticle);
      expect(
        tester.getBottomLeft(reticle).dy,
        lessThan(tester.getTopLeft(find.text(label)).dy),
        reason: '$locale',
      );
      expect(tester.takeException(), isNull, reason: '$locale');
    }
  });

  testWidgets('alarm names and values are centered, including with counts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final count in [0, 7]) {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(count),
          overrides: [
            alarmSettingsProvider.overrideWith(
              () => PreviewSettings(
                true,
                fitaEnabled: true,
                fitaPoint: const LatLng(41, 2),
                alarmCount: count,
              ),
            ),
            alarmProgressProvider.overrideWith(
              (ref) => Stream.value(
                const AlarmProgress(
                  distance: 0,
                  cotaProgress: 0,
                  accProgress: 0,
                  accDownProgress: 0,
                  time: 0,
                  fitaDistance: 320,
                  fitaProgress: 0,
                ),
              ),
            ),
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
      for (final (title, values) in [
        ('Distància', ['100 m']),
        ('Fita', ['320 m', '< 50 m']),
        ('Cotes', ['Cota 500 m']),
        ('Desnivell ↑', ['+ 100 m']),
        ('Desnivell ↓', ['- 100 m']),
        ('Temps', ['1 min']),
      ]) {
        final card = find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.label == title,
        );
        final center = tester.getCenter(card).dx;
        for (final text in [title, ...values]) {
          final label = find.descendant(of: card, matching: find.text(text));
          expect(label, findsOneWidget);
          expect(
            tester.getCenter(label).dx,
            closeTo(center, 0.1),
            reason: '$title: $text, count $count',
          );
        }
      }
    }
  });

  testWidgets('fita distance and threshold use separate lines', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final progress = StreamController<AlarmProgress>.broadcast();
    addTearDown(progress.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          alarmSettingsProvider.overrideWith(
            () => PreviewSettings(
              true,
              fitaEnabled: true,
              fitaPoint: const LatLng(41.9831, 2.8663),
            ),
          ),
          alarmProgressProvider.overrideWith((ref) => progress.stream),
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
    expect(find.text('41.9831, 2.8663'), findsNothing);
    expect(find.text('--'), findsOneWidget);
    progress.add(
      const AlarmProgress(
        distance: 0,
        cotaProgress: 0,
        accProgress: 0,
        accDownProgress: 0,
        time: 0,
        fitaDistance: 320,
        fitaProgress: 0.4,
      ),
    );
    await tester.pumpAndSettle();
    final currentDistance = find.text('320 m');
    final distance = find.text('< 50 m');
    expect(currentDistance, findsOneWidget);
    expect(distance, findsOneWidget);
    expect(
      tester.getBottomLeft(currentDistance).dy,
      lessThanOrEqualTo(tester.getTopLeft(distance).dy),
    );
    expect(
      tester.getBottomLeft(find.text('Fita')).dy,
      lessThanOrEqualTo(tester.getTopLeft(currentDistance).dy),
    );
    for (final value in [
      '100 m',
      '320 m',
      'Cota 500 m',
      '+ 100 m',
      '- 100 m',
      '1 min',
    ]) {
      final text = find.text(value).first;
      await tester.ensureVisible(text);
      expect(tester.widget<Text>(text).style!.fontSize, 18, reason: value);
    }
    expect(tester.widget<Text>(distance).style!.fontSize, 14);
    final card = find.ancestor(
      of: find.text('Fita'),
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == 'Fita',
      ),
    );
    final fill = tester.widget<FractionallySizedBox>(
      find.descendant(of: card, matching: find.byType(FractionallySizedBox)),
    );
    expect(fill.widthFactor, 0.4);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reached fita has a distinct state and can be reactivated', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final messenger = tester.binding.defaultBinaryMessenger;
    const locationChannel = MethodChannel('flutter.baseflow.com/geolocator');
    const permissionChannel = MethodChannel(
      'flutter.baseflow.com/permissions/methods',
    );
    messenger.setMockMethodCallHandler(locationChannel, (call) async {
      if (call.method == 'isLocationServiceEnabled') return true;
      if (call.method == 'checkPermission' ||
          call.method == 'requestPermission') {
        return 3;
      }
      throw StateError('Unexpected location call: ${call.method}');
    });
    messenger.setMockMethodCallHandler(permissionChannel, (call) async {
      if (call.method == 'checkPermissionStatus') return 1;
      throw StateError('Unexpected permission call: ${call.method}');
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(locationChannel, null);
      messenger.setMockMethodCallHandler(permissionChannel, null);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          alarmSettingsProvider.overrideWith(
            () => PreviewSettings(
              false,
              fitaPoint: const LatLng(41, 2),
              fitaReached: true,
            ),
          ),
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
    expect(find.text('Fita assolida'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    final card = find.ancestor(
      of: find.text('Fita'),
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == 'Fita',
      ),
    );
    expect(
      find.descendant(
        of: card,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).color ==
                  const Color(0xFFE4F4E8),
        ),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Fita'));
    await tester.pumpAndSettle();
    expect(find.text('Fita assolida'), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsNothing);
    final settings = ProviderScope.containerOf(
      tester.element(find.byType(AlarmSettingsTab)),
    ).read(alarmSettingsProvider);
    expect(settings.fitaEnabled, isTrue);
    expect(settings.fitaReached, isFalse);
    expect(settings.fitaLatitude, 41);
  });

  testWidgets('reached label fits in supported locales', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final locale in AppLocalizations.supportedLocales.where(
      GlobalMaterialLocalizations.delegate.isSupported,
    )) {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(locale),
          overrides: [
            alarmSettingsProvider.overrideWith(
              () => PreviewSettings(
                false,
                fitaPoint: const LatLng(41, 2),
                fitaReached: true,
              ),
            ),
          ],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const AlarmSettingsTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final t = AppLocalizations.of(
        tester.element(find.byType(AlarmSettingsTab)),
      )!;
      final title = find.text(t.alarmsFitaTitle);
      final label = find.text(t.alarmsFitaReached);
      expect(label, findsOneWidget, reason: '$locale');
      expect(
        tester.getBottomLeft(title).dy,
        lessThanOrEqualTo(tester.getTopLeft(label).dy),
        reason: '$locale',
      );
      expect(tester.takeException(), isNull, reason: '$locale');
    }
  });

  testWidgets('fita details remain separate at larger text scales', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final progress = StreamController<AlarmProgress>.broadcast();
    addTearDown(progress.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          alarmSettingsProvider.overrideWith(
            () => PreviewSettings(
              true,
              fitaEnabled: true,
              fitaPoint: const LatLng(41.9831, -122.8663),
            ),
          ),
          alarmProgressProvider.overrideWith((ref) => progress.stream),
        ],
        child: MaterialApp(
          locale: const Locale('ca'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: const AlarmSettingsTab(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    progress.add(
      const AlarmProgress(
        distance: 0,
        cotaProgress: 0,
        accProgress: 0,
        accDownProgress: 0,
        time: 0,
        fitaDistance: 12500,
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('Fita');
    final currentDistance = find.text('12.5 km');
    final distance = find.text('< 50 m');
    final card = find.ancestor(
      of: title,
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == 'Fita',
      ),
    );
    expect(
      tester.getRect(currentDistance).right,
      lessThanOrEqualTo(tester.getRect(card).right),
    );
    expect(
      tester.getBottomLeft(title).dy,
      lessThanOrEqualTo(tester.getTopLeft(currentDistance).dy),
    );
    expect(
      tester.getBottomLeft(currentDistance).dy,
      lessThanOrEqualTo(tester.getTopLeft(distance).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'disabled alarm can be configured and dismissal discards changes',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmEngineProvider.overrideWith(
              (ref) => AlarmEngine(ref, sounds: PreviewSounds()),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AlarmSettingsTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AlarmSettingsTab)),
      );
      await tester.tap(find.byIcon(Icons.tune).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      expect(container.read(alarmSettingsProvider).distanceMeters, 100);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(container.read(alarmSettingsProvider).distanceMeters, 100);

      await tester.tap(find.byIcon(Icons.tune).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      await tester.tap(
        find.text(
          MaterialLocalizations.of(
            tester.element(find.byType(AlertDialog)),
          ).saveButtonLabel,
        ),
      );
      await tester.pumpAndSettle();
      expect(container.read(alarmSettingsProvider).distanceMeters, 200);
      expect(container.read(alarmSettingsProvider).distanceEnabled, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getDouble('alarm_distance_meters'), 200);
      expect(prefs.getBool('alarm_distance_enabled'), isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('altitude slider hides ticks while retaining its steps', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          alarmSettingsProvider.overrideWith(() => PreviewSettings(false)),
          alarmEngineProvider.overrideWith(
            (ref) => AlarmEngine(ref, sounds: PreviewSounds()),
          ),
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
    await tester.tap(find.byIcon(Icons.tune).at(2));
    await tester.pumpAndSettle();
    final slider = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(Slider),
    );
    expect(tester.widget<Slider>(slider).divisions, 19);
    expect(
      SliderTheme.of(tester.element(slider)).tickMarkShape,
      same(SliderTickMarkShape.noTickMark),
    );
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(find.text('Cota 550 m'), findsOneWidget);
    await tester.tap(find.text('Desa'));
    await tester.pumpAndSettle();
    final settings = ProviderScope.containerOf(
      tester.element(find.byType(AlarmSettingsTab)),
    ).read(alarmSettingsProvider);
    expect(settings.cotaMeters, 550);
  });

  testWidgets('alarm volume is adjustable from the page body', (tester) async {
    SharedPreferences.setMockInitialValues({'alarm_volume': 0.75});
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final sounds = PreviewSounds();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          alarmEngineProvider.overrideWith(
            (ref) => AlarmEngine(ref, sounds: sounds),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AlarmSettingsTab(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final appBar = find.byType(Scaffold);
    final slider = find.byType(Slider).first;
    expect(find.byType(Slider), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.byType(Slider)),
      findsNothing,
    );
    expect(
      find.descendant(of: appBar, matching: find.text('75%')),
      findsOneWidget,
    );
    expect(sounds.volume, 0.75);
    expect(tester.takeException(), isNull);

    await tester.tapAt(tester.getCenter(slider));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: appBar, matching: find.text('50%')),
      findsOneWidget,
    );
    expect(sounds.volume, 0.5);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('alarm_volume'), 0.5);
  });

  for (final enabled in [false, true]) {
    testWidgets('each alarm icon previews its sound when enabled=$enabled', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sounds = PreviewSounds();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmSettingsProvider.overrideWith(() => PreviewSettings(enabled)),
            alarmEngineProvider.overrideWith(
              (ref) => AlarmEngine(ref, sounds: sounds),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AlarmSettingsTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final icons = [
        Icons.route,
        Icons.location_on,
        Icons.height_outlined,
        Icons.trending_up,
        Icons.trending_down,
        Icons.timer,
      ];
      final expected = [
        'distance',
        'fita',
        'cota',
        'ascent',
        'descent',
        'time',
      ];
      for (var i = 0; i < icons.length; i++) {
        await tester.tapAt(tester.getCenter(find.byIcon(icons[i])));
        final speakerIcon = find
            .byWidgetPredicate(
              (widget) =>
                  widget is Icon &&
                  widget.icon == Icons.volume_up &&
                  widget.size == 11,
            )
            .at(i);
        final speaker = tester.getCenter(speakerIcon);
        final badge = find
            .ancestor(of: speakerIcon, matching: find.byType(Container))
            .first;
        final scale =
            (tester.getBottomRight(badge).dx - tester.getTopLeft(badge).dx) /
            20;
        await tester.tapAt(speaker);
        await tester.tapAt(speaker + Offset(8 * scale, 8 * scale));
        expect(sounds.played, [
          for (final sound in expected.take(i + 1)) ...[sound, sound, sound],
        ]);
      }
    });
  }

  for (final enabled in [false, true]) {
    testWidgets('row backgrounds reflect progress when enabled=$enabled', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final progress = StreamController<AlarmProgress>.broadcast();
      addTearDown(progress.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmSettingsProvider.overrideWith(() => PreviewSettings(enabled)),
            alarmProgressProvider.overrideWith((ref) => progress.stream),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AlarmSettingsTab(),
          ),
        ),
      );
      progress.add(
        const AlarmProgress(
          distance: 0,
          cotaProgress: 0.25,
          accProgress: 0.5,
          accDownProgress: 0.75,
          time: 1,
        ),
      );
      await tester.pump();

      final backgrounds = find.byWidgetPredicate(
        (widget) =>
            widget is FractionallySizedBox && widget.child is DecoratedBox,
      );
      expect(backgrounds, findsNWidgets(6));
      final expected = enabled
          ? [0.0, 0.0, 0.25, 0.5, 0.75, 1.0]
          : List.filled(6, 0.0);
      for (var i = 0; i < expected.length; i++) {
        final background = backgrounds.at(i);
        final fill = find.descendant(
          of: background,
          matching: find.byType(DecoratedBox),
        );
        expect(
          tester.getSize(fill).width,
          closeTo(tester.getSize(background).width * expected[i], 0.01),
        );
      }
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(Slider), findsOneWidget);
      expect(tester.takeException(), isNull);

      if (enabled) {
        await tester.tap(find.byIcon(Icons.tune).first);
        await tester.pumpAndSettle();
        final minus = find.ancestor(
          of: find.byIcon(Icons.remove).first,
          matching: find.byType(IconButton),
        );
        final plus = find.ancestor(
          of: find.byIcon(Icons.add).first,
          matching: find.byType(IconButton),
        );
        for (final finder in [minus, plus]) {
          final button = tester.widget<IconButton>(finder);
          final isDisabled = button.onPressed == null;
          final states = isDisabled ? {WidgetState.disabled} : <WidgetState>{};
          expect(
            button.style!.backgroundColor!.resolve(states),
            isDisabled
                ? Colors.grey.shade100
                : const Color(0xFF4A90E2).withAlpha(20),
          );
          expect(
            button.style!.foregroundColor!.resolve(states),
            isDisabled ? Colors.grey.shade400 : const Color(0xFF4A90E2),
          );
          expect(button.style!.shape!.resolve(states), isA<CircleBorder>());
        }
        expect(tester.widget<IconButton>(minus).onPressed, isNull);

        await tester.tap(find.byIcon(Icons.add).first);
        await tester.pump();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(AlarmSettingsTab)),
        );
        expect(container.read(alarmSettingsProvider).distanceMeters, 100);
        expect(find.text('200 m'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.remove).first);
        await tester.pump();
        await tester.tap(find.byIcon(Icons.add).first);
        await tester.pump();
        await tester.tap(
          find.text(
            MaterialLocalizations.of(
              tester.element(find.byType(AlertDialog)),
            ).saveButtonLabel,
          ),
        );
        await tester.pumpAndSettle();
        expect(container.read(alarmSettingsProvider).distanceMeters, 200);
      }

      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget);
      expect(tester.takeException(), isNull);

      progress.add(
        const AlarmProgress(
          distance: 0,
          cotaProgress: 0,
          accProgress: 0,
          accDownProgress: 0,
          time: 0,
        ),
      );
      await tester.pump();
      await tester.pump();
      for (var i = 0; i < 6; i++) {
        final fill = find.descendant(
          of: backgrounds.at(i),
          matching: find.byType(DecoratedBox),
        );
        expect(tester.getSize(fill).width, 0);
      }
    });
  }
}
