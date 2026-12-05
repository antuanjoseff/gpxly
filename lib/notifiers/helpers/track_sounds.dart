import 'dart:math';

import 'package:audioplayers/audioplayers.dart';

class TrackSounds {
  final AudioPlayer player = AudioPlayer();
  final Random _random = Random();
  double _volume = 1.0;

  void setVolume(double volume) {
    _volume = volume.clamp(0.0, 1.0);
  }

  static final _alarmContext = AudioContext(
    android: const AudioContextAndroid(
      usageType: AndroidUsageType.alarm,
      contentType: AndroidContentType.music,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: const {AVAudioSessionOptions.mixWithOthers},
    ),
  );

  // Sense gestió de focus, una trucada no deixa el reproductor aturat; abans
  // de cada so es reinicia l'estat per recuperar-se d'una interrupció.
  Future<void> _play(Source source) async {
    try {
      await player.stop();
    } catch (_) {}
    await player.setAudioContext(_alarmContext);
    await player.play(source, volume: _volume, ctx: _alarmContext);
  }

  Future<void> playOffTrackSound() async {
    try {
      await _play(AssetSource('sound/alarm_off_track.mp3'));
    } catch (e) {
      print("Error playing off-track sound: $e");
    }
  }

  Future<void> playBackOnTrackSound() async {
    try {
      await _play(AssetSource('sound/alarm_back_on_track.mp3'));
    } catch (e) {
      print("Error playing back-on-track sound: $e");
    }
  }

  Future<void> playReversedTrackSound() async {
    try {
      final fileName = _random.nextInt(2) == 0
          ? 'sound/alarm_reverse_direction_1.mp3'
          : 'sound/alarm_reverse_direction_2.mp3';

      await _play(AssetSource(fileName));
    } catch (e) {
      print("Error playing reversed-track sound: $e");
    }
  }

  Future<void> playEndTrackSound() async {
    try {
      final fileName = _random.nextInt(2) == 0
          ? 'sound/alarm_track_end_1.mp3'
          : 'sound/alarm_track_end_2.mp3';

      await _play(AssetSource(fileName));
    } catch (e) {
      print("Error playing end-track sound: $e");
    }
  }

  Future<void> playDistanceAlarm() async {
    try {
      await _play(AssetSource('sound/alarm_distance.mp3'));
    } catch (e) {
      print("Error playing distance alarm: $e");
    }
  }

  Future<void> playWaypointAlarm() async {
    try {
      await _play(AssetSource('sound/alarm_waypoint.mp3'));
    } catch (e) {
      print("Error playing waypoint alarm: $e");
    }
  }

  Future<void> playFitaAlarm() async {
    try {
      await _play(AssetSource('sound/alarm_waypoint_reached.mp3'));
    } catch (e) {
      print("Error playing fita alarm: $e");
    }
  }

  Future<void> playCotaAlarm() async {
    try {
      await _play(AssetSource('sound/alarm_elevation_level.mp3'));
    } catch (e) {
      print("Error playing altitude alarm: $e");
    }
  }

  Future<void> playAccumulatedAscentAlarm() async {
    try {
      await _play(AssetSource('sound/alarm_ascent.mp3'));
    } catch (e) {
      print("Error playing accumulated ascent alarm: $e");
    }
  }

  Future<void> playAccumulatedDescentAlarm() async {
    try {
      await _play(AssetSource('sound/alarm_descent.mp3'));
    } catch (e) {
      print("Error playing accumulated descent alarm: $e");
    }
  }

  Future<void> playTimeAlarm() async {
    try {
      await _play(AssetSource('sound/alarm_time.mp3'));
    } catch (e) {
      print("Error playing time alarm: $e");
    }
  }
}
