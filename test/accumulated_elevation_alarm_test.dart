import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:strack_rec/models/user_position.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/notifiers/gps_altitude_notifier.dart';
import 'package:strack_rec/notifiers/helpers/alarm_engine.dart';
import 'package:strack_rec/notifiers/helpers/track_sounds.dart';
import 'package:strack_rec/notifiers/location_notifier.dart';

class TestLocation extends LocationNotifier {
  @override
  UserPosition? build() => null;

  void update(int second) {
    state = UserPosition(
      position: const LatLng(0, 0),
      altitude: 0,
      isHgtFixed: false,
      timestamp: DateTime.utc(2024).add(Duration(seconds: second)),
      accuracy: 1,
    );
  }
}

class TestAltitude extends GpsAltitudeNotifier {
  @override
  double build() => 0;

  void setAltitude(double altitude) => state = altitude;
}

class TestAlarmSettings extends AlarmSettingsNotifier {
  @override
  AlarmSettings build() => const AlarmSettings(accEnabled: true, accMeters: 2);
}

class TestSounds implements TrackSounds {
  final List<String> played = [];

  @override
  Future<void> playAccumulatedAscentAlarm() async => played.add('ascent');

  @override
  Future<void> playAccumulatedDescentAlarm() async => played.add('descent');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected sound call: ${invocation.memberName}');
}

void main() {
  testWidgets('accumulated ascent and descent trigger different sounds', (
    tester,
  ) async {
    final sounds = TestSounds();
    final container = ProviderContainer(
      overrides: [
        locationProvider.overrideWith(TestLocation.new),
        gpsAltitudeProvider.overrideWith(TestAltitude.new),
        alarmSettingsProvider.overrideWith(TestAlarmSettings.new),
        alarmEngineProvider.overrideWith(
          (ref) => AlarmEngine(ref, sounds: sounds),
        ),
      ],
    );
    final engine = container.read(alarmEngineProvider);
    await engine.start();
    final location = container.read(locationProvider.notifier) as TestLocation;
    final altitude =
        container.read(gpsAltitudeProvider.notifier) as TestAltitude;

    altitude.setAltitude(100);
    location.update(0);
    altitude.setAltitude(120);
    location.update(1);
    altitude.setAltitude(80);
    location.update(2);

    expect(sounds.played, ['ascent', 'descent']);
    expect(container.read(alarmSettingsProvider).accAlarmCount, 2);
    engine.stop();
    container.dispose();
    await tester.pump();
  });

  testWidgets(
    'both elevation alarm assets are bundled and initially identical',
    (tester) async {
      final ascent = await rootBundle.load('assets/sound/alarm_ascent.mp3');
      final descent = await rootBundle.load('assets/sound/alarm_descent.mp3');
      expect(ascent.lengthInBytes, greaterThan(0));
      expect(ascent.buffer.asUint8List(), descent.buffer.asUint8List());
    },
  );
}
