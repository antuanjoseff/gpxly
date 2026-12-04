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
}

class _TestAltitude extends GpsAltitudeNotifier {
  @override
  double build() => 0;

  void setAltitude(double altitude) => state = altitude;
}

class _FakeSounds implements TrackSounds {
  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> playDistanceAlarm() async {}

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

      final location = container.read(locationProvider.notifier) as _TestLocation;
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

      final location = container.read(locationProvider.notifier) as _TestLocation;
      location.moveTo(0.0, 0.0, 0);
      location.moveTo(0.00027, 0.0, 1); // ~30 m north

      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 1100)));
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
