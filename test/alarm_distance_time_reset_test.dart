import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:strack_rec/models/alarm_progress.dart';
import 'package:strack_rec/models/user_position.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/notifiers/gps_altitude_notifier.dart';
import 'package:strack_rec/notifiers/helpers/alarm_engine.dart';
import 'package:strack_rec/notifiers/helpers/track_sounds.dart';
import 'package:strack_rec/notifiers/location_notifier.dart';

class _TestLocation extends LocationNotifier {
  @override
  UserPosition? build() => null;

  void moveTo(double lat, double lng, int second) {
    state = UserPosition(
      position: LatLng(lat, lng),
      altitude: 0,
      isHgtFixed: false,
      timestamp: DateTime.utc(2024).add(Duration(seconds: second)),
      accuracy: 1,
    );
  }

  void clear() => state = null;
}

class _TestAltitude extends GpsAltitudeNotifier {
  @override
  double build() => 0;

  void setAltitude(double altitude) => state = altitude;
}

class _FakeSounds implements TrackSounds {
  int distanceCalls = 0;
  int fitaCalls = 0;

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> playDistanceAlarm() async => distanceCalls++;

  @override
  Future<void> playFitaAlarm() async => fitaCalls++;

  @override
  Future<void> playTimeAlarm() async {}

  @override
  Future<void> playAccumulatedAscentAlarm() async {}

  @override
  Future<void> playAccumulatedDescentAlarm() async {}

  @override
  Future<void> playCotaAlarm() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  testWidgets(
    'reaching the fita persists completion without stopping other alarms',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final sounds = _FakeSounds();
      ProviderContainer createContainer() => ProviderContainer(
        overrides: [
          locationProvider.overrideWith(_TestLocation.new),
          gpsAltitudeProvider.overrideWith(_TestAltitude.new),
          alarmEngineProvider.overrideWith(
            (ref) => AlarmEngine(ref, sounds: sounds),
          ),
        ],
      );
      final container = createContainer();
      addTearDown(container.dispose);
      final notifier = container.read(alarmSettingsProvider.notifier);
      await notifier.initialized;
      notifier.setDistanceAlarm(true, 100);
      notifier.setFitaLocation(0, 0);
      notifier.setFitaAlarm(true, 50);
      final location =
          container.read(locationProvider.notifier) as _TestLocation;
      location.moveTo(0.0004, 0, 1);
      await tester.pump();
      location.moveTo(0.0003, 0, 2);
      await tester.pumpAndSettle();
      expect(sounds.fitaCalls, 1);
      expect(sounds.distanceCalls, 0);
      expect(container.read(alarmSettingsProvider).distanceEnabled, isTrue);
      expect(container.read(alarmSettingsProvider).fitaEnabled, isFalse);
      expect(container.read(alarmSettingsProvider).fitaReached, isTrue);
      container.read(alarmEngineProvider).stop();

      final restored = createContainer();
      addTearDown(restored.dispose);
      await restored.read(alarmSettingsProvider.notifier).initialized;
      final settings = restored.read(alarmSettingsProvider);
      expect(settings.fitaEnabled, isFalse);
      expect(settings.fitaReached, isTrue);
      expect(settings.fitaLatitude, 0);
      expect(settings.fitaLongitude, 0);
      expect(settings.fitaMeters, 50);
      restored.read(alarmEngineProvider).stop();
      await tester.pump();
    },
  );

  testWidgets(
    'fita distance and progress follow location and reset for a new target',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [
          locationProvider.overrideWith(_TestLocation.new),
          gpsAltitudeProvider.overrideWith(_TestAltitude.new),
          alarmEngineProvider.overrideWith(
            (ref) => AlarmEngine(ref, sounds: _FakeSounds()),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(alarmSettingsProvider.notifier);
      await notifier.initialized;
      final engine = container.read(alarmEngineProvider);
      AlarmProgress? latest;
      final sub = engine.progressStream.listen((value) => latest = value);
      addTearDown(sub.cancel);

      notifier.setFitaLocation(0, 0);
      notifier.setFitaAlarm(true, 50);
      await tester.pump();
      expect(latest!.fitaDistance, isNull);
      expect(latest!.fitaProgress, 0);

      final location =
          container.read(locationProvider.notifier) as _TestLocation;
      location.moveTo(0.01, 0, 1);
      await tester.pump();
      expect(latest!.fitaDistance, closeTo(1112, 1));
      expect(latest!.fitaProgress, 0);

      location.moveTo(0.005, 0, 2);
      await tester.pump();
      expect(latest!.fitaDistance, closeTo(556, 1));
      expect(latest!.fitaProgress, closeTo(0.524, 0.002));
      notifier.setCotaAlarm(true, 500);
      notifier.setCotaAlarm(true, 600);
      await tester.pump();
      expect(latest!.fitaProgress, closeTo(0.524, 0.002));

      location.moveTo(0.0004, 0, 3);
      await tester.pump();
      var settings = container.read(alarmSettingsProvider);
      expect(settings.fitaEnabled, isFalse);
      expect(settings.fitaReached, isTrue);
      expect(settings.fitaAlarmCount, 1);
      expect(settings.fitaLatitude, 0);
      expect(settings.fitaLongitude, 0);
      expect(settings.fitaMeters, 50);
      expect(latest!.fitaDistance, isNull);

      notifier.setFitaLocation(0.02, 0);
      expect(container.read(alarmSettingsProvider).fitaReached, isFalse);
      notifier.setFitaAlarm(true, 50);
      await tester.pump();
      expect(latest!.fitaDistance, closeTo(2179, 2));
      expect(latest!.fitaProgress, 0);

      location.clear();
      await tester.pump(const Duration(seconds: 1));
      expect(latest!.fitaDistance, isNull);
      expect(latest!.fitaProgress, 0);

      location.moveTo(0.0199, 0, 4);
      await tester.pump();
      settings = container.read(alarmSettingsProvider);
      expect(settings.fitaEnabled, isFalse);
      expect(settings.fitaReached, isTrue);
      expect(settings.fitaAlarmCount, 1);
      expect(latest!.fitaDistance, isNull);
      notifier.setFitaAlarm(true, 50);
      await tester.pump();
      expect(container.read(alarmSettingsProvider).fitaReached, isFalse);
      expect(latest!.fitaProgress, 1);
      engine.stop();
      await tester.pump();
    },
  );

  testWidgets(
    'distance alarm resets progress on reactivation while leaving other alarms untouched',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [
          locationProvider.overrideWith(_TestLocation.new),
          gpsAltitudeProvider.overrideWith(_TestAltitude.new),
          alarmEngineProvider.overrideWith(
            (ref) => AlarmEngine(ref, sounds: _FakeSounds()),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(alarmSettingsProvider.notifier);
      await notifier.initialized;
      final engine = container.read(alarmEngineProvider);

      AlarmProgress? latest;
      final sub = engine.progressStream.listen((p) => latest = p);
      addTearDown(sub.cancel);

      notifier.setDistanceAlarm(true, 100);
      notifier.setAccAlarm(true, 100);

      final location =
          container.read(locationProvider.notifier) as _TestLocation;
      final altitude =
          container.read(gpsAltitudeProvider.notifier) as _TestAltitude;

      altitude.setAltitude(100);
      location.moveTo(0.0, 0.0, 0);
      altitude.setAltitude(200);
      location.moveTo(0.00027, 0.0, 1); // ~30 m north

      await tester.pump();
      expect(latest, isNotNull);
      final accBefore = latest!.accProgress;
      expect(latest!.distance, greaterThan(0.2));
      expect(accBefore, greaterThan(0.0));

      // Disable and re-enable distance: only distance resets to 0.
      notifier.setDistanceAlarm(false, 100);
      notifier.setDistanceAlarm(true, 100);
      await tester.pump();

      expect(latest!.distance, 0.0);
      expect(latest!.accProgress, closeTo(accBefore, 0.0001));

      // Disable and re-enable acc: existing behavior does not force-reset accProgress.
      notifier.setAccAlarm(false, 100);
      notifier.setAccAlarm(true, 100);
      await tester.pump();

      expect(latest!.accProgress, closeTo(accBefore, 0.0001));

      engine.stop();
      await tester.pump();
    },
  );

  testWidgets(
    'time alarm resets progress on reactivation without resetting active distance alarm',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [
          locationProvider.overrideWith(_TestLocation.new),
          gpsAltitudeProvider.overrideWith(_TestAltitude.new),
          alarmEngineProvider.overrideWith(
            (ref) => AlarmEngine(ref, sounds: _FakeSounds()),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(alarmSettingsProvider.notifier);
      await notifier.initialized;
      final engine = container.read(alarmEngineProvider);

      AlarmProgress? latest;
      final sub = engine.progressStream.listen((p) => latest = p);
      addTearDown(sub.cancel);

      notifier.setDistanceAlarm(true, 100);
      notifier.setTimeAlarm(true, 2);

      final location =
          container.read(locationProvider.notifier) as _TestLocation;
      location.moveTo(0.0, 0.0, 0);
      location.moveTo(0.00027, 0.0, 1); // ~30 m north

      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 1100)),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(latest, isNotNull);
      final distBefore = latest!.distance;
      expect(distBefore, greaterThan(0.2));
      expect(latest!.time, greaterThanOrEqualTo(0.5));

      notifier.setTimeAlarm(false, 2);
      notifier.setTimeAlarm(true, 2);
      await tester.pump();

      expect(latest!.time, 0.0);
      expect(latest!.distance, closeTo(distBefore, 0.0001));

      engine.stop();
      await tester.pump();
    },
  );
}
