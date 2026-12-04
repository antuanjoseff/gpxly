import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:strack_rec/l10n/app_localizations.dart';
import 'package:strack_rec/models/alarm_progress.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/notifiers/helpers/alarm_engine.dart';
import 'package:strack_rec/notifiers/helpers/track_sounds.dart';
import 'package:strack_rec/screens/settings/tabs/alarm_settings_tab.dart';

class PreviewSettings extends AlarmSettingsNotifier {
  PreviewSettings(this.enabled, {this.fitaEnabled = false});

  final bool enabled;
  final bool fitaEnabled;

  @override
  AlarmSettings build() => AlarmSettings(
    distanceEnabled: enabled,
    cotaEnabled: enabled,
    accEnabled: enabled,
    accDownEnabled: enabled,
    timeEnabled: enabled,
    fitaEnabled: fitaEnabled,
  );

  @override
  void setDistanceAlarm(bool enabled, double meters) {
    state = state.copyWith(distanceEnabled: enabled, distanceMeters: meters);
  }
}

class PreviewSounds implements TrackSounds {
  final played = <String>[];
  double? volume;

  @override
  void setVolume(double value) => volume = value;

  @override
  Future<void> playDistanceAlarm() async => played.add('distance');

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

  testWidgets('fita slider appears with the standard alarm controls', (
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
            () => PreviewSettings(false, fitaEnabled: true),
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

    expect(find.byType(Slider), findsNWidgets(2));
    expect(find.byIcon(Icons.remove), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(tester.takeException(), isNull);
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
    expect(find.byType(Scrollable), findsNothing);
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
        'distance',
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
      expect(find.byType(Scrollable), findsNothing);
      expect(find.byType(Slider), findsNWidgets(enabled ? 6 : 1));
      expect(tester.takeException(), isNull);

      if (enabled) {
        final minus = find.ancestor(
          of: find.byIcon(Icons.remove).first,
          matching: find.byType(IconButton),
        );
        final plus = find.ancestor(
          of: find.byIcon(Icons.add).first,
          matching: find.byType(IconButton),
        );
        expect(
          tester.getTopLeft(minus).dx,
          closeTo(tester.getTopLeft(find.text('100 m').first).dx, 0.01),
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
        expect(container.read(alarmSettingsProvider).distanceMeters, 200);
        await tester.tap(find.byIcon(Icons.remove).first);
        await tester.pump();
        expect(container.read(alarmSettingsProvider).distanceMeters, 100);
      }

      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      expect(find.byType(Scrollable), findsNothing);
      expect(find.byType(Slider), findsNWidgets(enabled ? 6 : 1));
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
