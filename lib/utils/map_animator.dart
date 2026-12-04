// lib/utils/map_animator.dart
import 'dart:async';
import 'dart:math';

import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:strack_rec/models/track.dart';
import 'package:strack_rec/notifiers/helpers/thresholds.dart';
import 'package:strack_rec/utils/map_layers.dart';

class MapAnimator {
  final MapLibreMapController controller;

  LatLng? _lastUserPos;
  List<List<double>>? _lastTrack;
  List<List<double>>? _lastAnimatedSegment;

  // ─── ARQUITECTURA DE DUES CAPES PER A CONTROL DE RAM ───
  int _lastConsolidatedIndex = 0;
  double _lastConsolidatedDistance = 0.0;

  // ─── CONTROL DEL SEMÁFORO DE ANIMACIÓN CRÍTICO ───
  Timer? _activeTimer;
  Timer? _userAnimTimer;
  bool isAnimating = false;

  // 🛡️ Mentre l'estil es recarrega (canvi online↔offline) els sources/layers
  // natius es destrueixen i es recreen. Si un Future.delayed o Timer.periodic
  // pendent d'aquesta classe intenta escriure-hi durant aquesta finestra, el
  // renderer natiu peta amb SIGABRT (JNI). Aquest flag talla en sec totes les
  // escriptures mentre l'estil no és estable.
  bool _suspended = false;

  MapAnimator(this.controller);

  void suspend() {
    _suspended = true;
    _activeTimer?.cancel();
    _activeTimer = null;
    _userAnimTimer?.cancel();
    _userAnimTimer = null;
    isAnimating = false;
  }

  void resume() {
    _suspended = false;
  }

  void clear() {
    _activeTimer?.cancel();
    _activeTimer = null;
    _userAnimTimer?.cancel();
    _userAnimTimer = null;
    isAnimating = false;
    _lastConsolidatedIndex = 0;
    _lastConsolidatedDistance = 0.0;
    _lastTrack = null;
    _lastAnimatedSegment = null;
    setTrackLineGeometry(controller, []);
    setAnimatingSegmentGeometry(controller, []);
  }

  // ─────────────────────────────────────────────────────────────
  // 🛰️ 0. NOU CENTRE DE MAPA SEGONS PADDING INFERIOR
  // ─────────────────────────────────────────────────────────────
  LatLng _calculateOffsetTarget(LatLng position, double padding) {
    // 1. Obtenim el zoom real actual de la càmera
    final double currentZoom = controller.cameraPosition?.zoom ?? 14.0;

    // 2. Calculem els píxels que volem desplaçar cap avall (la meitat de l'espai visible ocupat)
    final double pixelsToMove = padding / 2;

    // 3. Convertim la latitud de l'usuari a radiants per calcular el cosinus (escala Mercator)
    final double latRadians = position.latitude * (pi / 180.0);

    // 4. Mida geomètrica exacta: 1.40625 graus multiplicat per la deformació de la pantalla
    final double degreesPerPixel =
        (1.40625 * cos(latRadians)) / (1 << currentZoom.toInt());

    // 5. Multipliquem els píxels de marge per l'escala final de graus
    final double latOffset = pixelsToMove * degreesPerPixel;

    // 6. Restem els graus exactes a la latitud per moure la càmera al sud
    return LatLng(position.latitude - latOffset, position.longitude);
  }

  static double _distanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double p = 0.017453292519943295; // pi / 180
    final double a =
        0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742000 * asin(sqrt(a.clamp(0.0, 1.0)));
  }

  // ─────────────────────────────────────────────────────────────
  // 🛰️ 1. LLISCAMENT DEL CERCLE BLAU (Mantenim l'oient A del GPS)
  // ─────────────────────────────────────────────────────────────
  void animateUserPosition(
    LatLng? newPos, {
    double bottomPadding = 0.0,
    bool isForeground = true,
  }) {
    if (newPos == null || isAnimating || _suspended) {
      return; // Si està corrent la gravació, el bucle unificat ja ho mourà
    }

    _userAnimTimer?.cancel();
    _userAnimTimer = null;

    if (_lastUserPos == null || !isForeground) {
      setUserLocationGeometry(controller, newPos.latitude, newPos.longitude);
      _lastUserPos = newPos;
      return;
    }

    final from = _lastUserPos!;
    final to = newPos;

    final dist = _distanceMeters(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    );
    if (dist < 1.0) {
      setUserLocationGeometry(controller, to.latitude, to.longitude);
      _lastUserPos = to;
      return;
    }

    const steps = 4;
    const dt = Duration(milliseconds: 50);
    int currentStep = 0;

    _userAnimTimer = Timer.periodic(dt, (timer) {
      if (isAnimating || _suspended) {
        timer.cancel();
        if (identical(_userAnimTimer, timer)) {
          _userAnimTimer = null;
        }
        return;
      }

      currentStep++;
      final t = currentStep / steps;
      final lat = from.latitude + (to.latitude - from.latitude) * t;
      final lon = from.longitude + (to.longitude - from.longitude) * t;
      setUserLocationGeometry(controller, lat, lon);
      _lastUserPos = LatLng(lat, lon);

      if (currentStep >= steps) {
        timer.cancel();
        if (identical(_userAnimTimer, timer)) {
          _userAnimTimer = null;
        }
      }
    });
  }

  // ─────────────────────────────────────────────────────────────
  // 📊 2. MOTOR UNIFICAT FLUID DE CREIXEMENT DE LA RUTA (Batec Track)
  // ─────────────────────────────────────────────────────────────
  void updateFromTrack(
    Track track,
    bool userMovedMap, {
    bool isForeground = true,
  }) {
    _animateTrackProgress(track, userMovedMap, isForeground: isForeground);
  }

  void _animateTrackProgress(
    Track track,
    bool userMovedMap, {
    bool isForeground = true,
  }) {
    final coords = track.coordinates;
    final state = track.recordingState;

    if (state != RecordingState.recording) {
      _updateFullTrack(coords);
      _lastConsolidatedIndex = coords.isEmpty ? 0 : coords.length - 1;
      _lastConsolidatedDistance = track.distance;
      setAnimatingSegmentGeometry(controller, []);
      if (coords.isNotEmpty) {
        _lastUserPos = LatLng(coords.last[1], coords.last[0]);
        setUserLocationGeometry(
          controller,
          _lastUserPos!.latitude,
          _lastUserPos!.longitude,
        );
      }
      return;
    }

    if (coords.length < 2) {
      _updateFullTrack(coords);
      _lastConsolidatedIndex = 0;
      _lastConsolidatedDistance = 0.0;
      setAnimatingSegmentGeometry(controller, []);
      return;
    }

    final lastTwo = coords.sublist(coords.length - 2);

    // Evitem re-animar si el fragment del segon és exactament el mateix
    if (_lastAnimatedSegment != null &&
        _lastAnimatedSegment![0][0] == lastTwo[0][0] &&
        _lastAnimatedSegment![0][1] == lastTwo[0][1] &&
        _lastAnimatedSegment![1][0] == lastTwo[1][0] &&
        _lastAnimatedSegment![1][1] == lastTwo[1][1]) {
      return;
    }

    _lastAnimatedSegment = lastTwo;

    // Si hi ha una animació de posició lliure o de segment anterior, l'aturem
    _userAnimTimer?.cancel();
    _userAnimTimer = null;
    if (_activeTimer != null) {
      _activeTimer!.cancel();
      _activeTimer = null;
    }

    final double startLon = lastTwo[0][0];
    final double startLat = lastTwo[0][1];
    final double endLon = lastTwo[1][0];
    final double latFinalDesti = lastTwo[1][1];

    final double distMeters = _distanceMeters(
      startLat,
      startLon,
      latFinalDesti,
      endLon,
    );

    // ─────────────────────────────────────────────────────────────
    // 🧱 ARQUITECTURA DE DUES CAPES: CONSOLIDACIÓ CADA N METRES
    // ─────────────────────────────────────────────────────────────
    final double currentDistance = track.distance;
    final double distSinceLastConsolidation =
        currentDistance - _lastConsolidatedDistance;

    // Si hem recorregut més de 100 metres (configurable) des de l'última consolidació,
    // passem els punts acumulats a la Capa Base (track_line)
    if (distSinceLastConsolidation >=
        TrackThresholds.mapTrackConsolidationDistanceMeters) {
      final int newConsolidatedIdx = coords.length - 2;
      if (newConsolidatedIdx > _lastConsolidatedIndex) {
        _lastConsolidatedIndex = newConsolidatedIdx;
        _lastConsolidatedDistance = currentDistance;
        setTrackLineGeometry(
          controller,
          coords.sublist(0, _lastConsolidatedIndex + 1),
        );
        _lastTrack = coords.sublist(0, _lastConsolidatedIndex + 1);
      }
    }

    // La cua viva només conté els punts des del punt d'unió fins a l'últim
    final int safeStartIdx = _lastConsolidatedIndex.clamp(0, coords.length - 1);
    final liveTail = coords.sublist(safeStartIdx);

    // 🛡️ CONDICIÓ D'ESTALVI DE MEMÒRIA:
    // Si l'app està en segon pla (pantalla apagada) O la distància és menor a 1.5 metres (mòbil aturat / soroll GPS),
    // NO fem cap animació. Només actualitzem la posició i la cua viva (uns pocs punts, < 1 KB)!
    if (!isForeground || distMeters < 1.5) {
      isAnimating = false;
      _lastUserPos = LatLng(latFinalDesti, endLon);
      setUserLocationGeometry(controller, latFinalDesti, endLon);

      if (liveTail.length >= 2) {
        setAnimatingSegmentGeometry(controller, liveTail);
      }

      if (!userMovedMap && isForeground) {
        controller.animateCamera(CameraUpdate.newLatLng(_lastUserPos!));
      }
      return;
    }

    // 🏃 ANIMACIÓ DE LA CUA VIVA (NOMÉS EN PRIMER PLA I EN MOVIMENT REAL)
    int currentStep = 0;
    const int totalSteps = 4; // 4 passos suaus de 75 ms
    const dt = Duration(milliseconds: 75);

    isAnimating = true;

    // NO reenviem mai la línia base de milers de punts! Només animem la petita cua viva!
    _activeTimer = Timer.periodic(dt, (timer) {
      // 🛡️ Si l'estil s'està recarregant, aturem el rellotge immediatament.
      if (_suspended) {
        timer.cancel();
        _activeTimer = null;
        isAnimating = false;
        return;
      }
      currentStep++;
      final double t = currentStep / totalSteps;

      // Calculem la posició interpolada exacta del microsegon actual 't'
      final double animatedLat = startLat + (latFinalDesti - startLat) * t;
      final double animatedLon = startLon + (endLon - startLon) * t;

      // A) Punt blau
      setUserLocationGeometry(controller, animatedLat, animatedLon);
      _lastUserPos = LatLng(animatedLat, animatedLon);

      // B) Cua viva creixent
      final animatedTail = [
        ...coords.sublist(safeStartIdx, coords.length - 1),
        [animatedLon, animatedLat],
      ];
      setAnimatingSegmentGeometry(controller, animatedTail);

      // 🏁 FINAL DE LA TRANSICIÓ D'AQUEST SEGMENT
      if (currentStep >= totalSteps) {
        timer.cancel();
        _activeTimer = null;

        // Actualitzem la cua viva amb la posició final confirmada
        if (liveTail.length >= 2) {
          setAnimatingSegmentGeometry(controller, liveTail);
        }

        // 🎥 GESTIÓ SMART CENTER: Si l'usuari no ha mogut el mapa, acompanyem el desplaçament
        if (!userMovedMap) {
          controller.animateCamera(CameraUpdate.newLatLng(_lastUserPos!)).then((
            _,
          ) {
            Future.delayed(const Duration(milliseconds: 100), () {
              isAnimating = false; // Alliberem el semàfor de control
            });
          });
        } else {
          isAnimating = false;
        }
      }
    });
  }

  void _updateFullTrack(List<List<double>> coords) {
    if (_lastTrack == coords) return;
    setTrackLineGeometry(controller, coords);
    _lastTrack = coords;
  }
}
