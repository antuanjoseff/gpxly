import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:strack_rec/l10n/app_localizations.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/notifiers/offline_maps_notifier.dart';
import 'package:strack_rec/screens/fita_waypoint_selection_screen.dart';
import 'package:strack_rec/services/permissions_service.dart';
import 'package:strack_rec/theme/app_colors.dart';

class AlarmSettingsTab extends ConsumerStatefulWidget {
  const AlarmSettingsTab({super.key});

  @override
  ConsumerState<AlarmSettingsTab> createState() => _AlarmSettingsTabState();
}

class _AlarmSettingsTabState extends ConsumerState<AlarmSettingsTab> {
  String _formatDistance(double m) {
    if (m < 1000) return "${m.toInt()} m";
    return "${(m / 1000).toStringAsFixed(1)} km";
  }

  String _formatTime(int s) {
    if (s < 60) return "$s s";
    if (s < 3600) return "${(s / 60).round()} min";
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    if (m == 0) return "$h h";
    return "$h h $m min";
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final settings = ref.watch(alarmSettingsProvider);
    final progress = ref.watch(alarmProgressProvider).value;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          t.alarms,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🔊 CONTROL DE VOLUMEN (Cápsula independiente y fija superior)
              _buildVolumeControl(context, ref, t, settings.volume),

              const SizedBox(height: 14),

              Text(
                t.alarms.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade500,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),

              // 📦 CONTENEDOR PRINCIPAL DE ALARMAS (Flexible sin provocar scroll)
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Column(
                      children: [
                        // 📊 1. DISTANCIA
                        Expanded(
                          child: _buildRowAlarm(
                            isActive: settings.distanceEnabled,
                            icon: Icons.route,
                            title: t.alarmsDistanceTitle,
                            triggerCount: settings.distanceAlarmCount,
                            valueText: _formatDistance(settings.distanceMeters),
                            value: settings.distanceMeters,
                            min: 100,
                            max: 5000,
                            step: 100,
                            progressValue: settings.distanceEnabled
                                ? (progress?.distance ?? 0.0)
                                : 0.0,
                            onChanged: (val) => ref
                                .read(alarmSettingsProvider.notifier)
                                .setDistanceAlarm(
                                  settings.distanceEnabled,
                                  val,
                                ),
                            onToggle: () => _handleToggle(
                              () => ref
                                  .read(alarmSettingsProvider.notifier)
                                  .setDistanceAlarm(
                                    !settings.distanceEnabled,
                                    settings.distanceMeters,
                                  ),
                            ),
                            onPlaySound: () => ref
                                .read(alarmEngineProvider)
                                .sounds
                                .playDistanceAlarm(),
                          ),
                        ),

                        // 📊 2. COTA (ALTITUD ABSOLUTA)
                        Expanded(
                          child: _buildRowAlarm(
                            isActive: settings.cotaEnabled,
                            icon: Icons.height_outlined,
                            title: t.alarmsCotaSegmentLabel,
                            triggerCount: settings.cotaAlarmCount,
                            valueText: t.alarmsCotaValue(
                              settings.cotaMeters.toInt(),
                            ),
                            value: settings.cotaMeters,
                            min: 50.0,
                            max: 1000.0,
                            step: 50.0,
                            progressValue: settings.cotaEnabled
                                ? (progress?.cotaProgress ?? 0.0)
                                : 0.0,
                            onChanged: (val) => ref
                                .read(alarmSettingsProvider.notifier)
                                .setCotaAlarm(settings.cotaEnabled, val),
                            onToggle: () => _handleToggle(
                              () => ref
                                  .read(alarmSettingsProvider.notifier)
                                  .setCotaAlarm(
                                    !settings.cotaEnabled,
                                    settings.cotaMeters,
                                  ),
                            ),
                            onPlaySound: () => ref
                                .read(alarmEngineProvider)
                                .sounds
                                .playCotaAlarm(),
                          ),
                        ),

                        // 📊 3. DESNIVEL ACUMULADO
                        Expanded(
                          child: _buildRowAlarm(
                            isActive: settings.accEnabled,
                            icon: Icons.trending_up,
                            title: "${t.alarmsAccSegmentLabel} ↑",
                            triggerCount: settings.accAlarmCount,
                            valueText: "+ ${settings.accMeters.toInt()} m",
                            value: settings.accMeters,
                            min: 10.0,
                            max: 1000.0,
                            step: 10.0,
                            progressValue: settings.accEnabled
                                ? (progress?.accProgress ?? 0.0)
                                : 0.0,
                            onChanged: (val) => ref
                                .read(alarmSettingsProvider.notifier)
                                .setAccAlarm(settings.accEnabled, val),
                            onToggle: () => _handleToggle(
                              () => ref
                                  .read(alarmSettingsProvider.notifier)
                                  .setAccAlarm(
                                    !settings.accEnabled,
                                    settings.accMeters,
                                  ),
                            ),
                            onPlaySound: () => ref
                                .read(alarmEngineProvider)
                                .sounds
                                .playAccumulatedAscentAlarm(),
                          ),
                        ),

                        // 📊 3b. DESNIVEL NEGATIVO
                        Expanded(
                          child: _buildRowAlarm(
                            isActive: settings.accDownEnabled,
                            icon: Icons.trending_down,
                            title: "${t.alarmsAccSegmentLabel} ↓",
                            triggerCount: settings.accDownAlarmCount,
                            valueText: "- ${settings.accDownMeters.toInt()} m",
                            value: settings.accDownMeters,
                            min: 10.0,
                            max: 1000.0,
                            step: 10.0,
                            progressValue: settings.accDownEnabled
                                ? (progress?.accDownProgress ?? 0.0)
                                : 0.0,
                            onChanged: (val) => ref
                                .read(alarmSettingsProvider.notifier)
                                .setAccDownAlarm(settings.accDownEnabled, val),
                            onToggle: () => _handleToggle(
                              () => ref
                                  .read(alarmSettingsProvider.notifier)
                                  .setAccDownAlarm(
                                    !settings.accDownEnabled,
                                    settings.accDownMeters,
                                  ),
                            ),
                            onPlaySound: () => ref
                                .read(alarmEngineProvider)
                                .sounds
                                .playAccumulatedDescentAlarm(),
                          ),
                        ),

                        // 📊 4. TIEMPO
                        Expanded(
                          child: _buildRowAlarm(
                            isActive: settings.timeEnabled,
                            icon: Icons.timer,
                            title: t.alarmsTimeTitle,
                            triggerCount: settings.timeAlarmCount,
                            valueText: _formatTime(settings.timeSeconds),
                            value: settings.timeSeconds.toDouble(),
                            min: 60,
                            max: 3600,
                            step: 60,
                            progressValue: settings.timeEnabled
                                ? (progress?.time ?? 0.0)
                                : 0.0,
                            onChanged: (val) => ref
                                .read(alarmSettingsProvider.notifier)
                                .setTimeAlarm(
                                  settings.timeEnabled,
                                  val.round(),
                                ),
                            onToggle: () => _handleToggle(
                              () => ref
                                  .read(alarmSettingsProvider.notifier)
                                  .setTimeAlarm(
                                    !settings.timeEnabled,
                                    settings.timeSeconds,
                                  ),
                            ),
                            onPlaySound: () => ref
                                .read(alarmEngineProvider)
                                .sounds
                                .playTimeAlarm(),
                            showBottomBorder: true,
                          ),
                        ),

                        // 📊 5. FITA (WAYPOINT)
                        Expanded(
                          child: _buildFitaAlarmRow(
                            isActive: settings.fitaEnabled,
                            triggerCount: settings.fitaAlarmCount,
                            valueText: settings.fitaLatitude != null &&
                                    settings.fitaLongitude != null
                                ? _formatCoordinates(
                                    settings.fitaLatitude!,
                                    settings.fitaLongitude!,
                                  )
                                : t.alarmsFitaNoPoint,
                            distanceMeters: settings.fitaMeters,
                            onToggle: () => _handleToggle(
                              () => ref
                                  .read(alarmSettingsProvider.notifier)
                                  .setFitaAlarm(
                                    !settings.fitaEnabled,
                                    settings.fitaMeters,
                                  ),
                            ),
                            onSelectPoint: () => _selectFitaPoint(ref),
                            onDistanceChanged: (val) => ref
                                .read(alarmSettingsProvider.notifier)
                                .setFitaAlarm(
                                  settings.fitaEnabled,
                                  val,
                                ),
                            onPlaySound: () => ref
                                .read(alarmEngineProvider)
                                .sounds
                                .playDistanceAlarm(),
                            context: context,
                            t: t,
                            showBottomBorder: false,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatCoordinates(double lat, double lng) {
    return '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
  }

  Future<void> _selectFitaPoint(WidgetRef ref) async {
    final offlineState = ref.watch(offlineMapsProvider);
    final isOfflineMode = offlineState.enabled && offlineState.hasDownloadedRegions;
    
    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (context) => FitaWaypointSelectionScreen(
          isOfflineMode: isOfflineMode,
        ),
      ),
    );

    if (result != null) {
      ref
          .read(alarmSettingsProvider.notifier)
          .setFitaLocation(result.latitude, result.longitude);
      HapticFeedback.mediumImpact();
    }
  }

  Widget _buildVolumeControl(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
    double volume,
  ) {
    final percentage = (volume * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.volume_up, color: AppColors.primary, size: 26),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t.alarmsVolume,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  '$percentage%',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade600,
                  ),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 8,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 14,
                    ),
                    activeTrackColor: AppColors.primary,
                    inactiveTrackColor: AppColors.primary.withAlpha(30),
                    thumbColor: AppColors.primary,
                  ),
                  child: SizedBox(
                    height: 28,
                    child: Slider(
                      value: volume,
                      min: 0.0,
                      max: 1.0,
                      divisions: 20,
                      onChanged: (value) => ref
                          .read(alarmSettingsProvider.notifier)
                          .setVolume(value),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRowAlarm({
    required bool isActive,
    required IconData icon,
    required String title,
    required int triggerCount,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required double step,
    required double progressValue,
    required ValueChanged<double> onChanged,
    required VoidCallback onToggle,
    required VoidCallback onPlaySound,
    bool showBottomBorder = true,
  }) {
    final color = isActive ? AppColors.skyBlueDark : Colors.black87;

    return Container(
      decoration: showBottomBorder
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 0.5),
              ),
            )
          : null,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: isActive ? progressValue.clamp(0.0, 1.0) : 0.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withAlpha(75),
                        AppColors.primary.withAlpha(38),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: LayoutBuilder(
              builder: (context, constraints) => Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: constraints.maxWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ─── LÍNEA 1: ICONO, TÍTULO, MÉTRICA Y SWITCH ANIMADO ───
                        Row(
                          children: [
                            GestureDetector(
                              onTap: onPlaySound,
                              behavior: HitTestBehavior.opaque,
                              child: SizedBox(
                                width: 46,
                                height: 46,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isActive
                                            ? Colors.white
                                            : const Color(0xFFF2F2F7),
                                        border: isActive
                                            ? Border.all(
                                                color: AppColors.primary
                                                    .withAlpha(100),
                                              )
                                            : null,
                                      ),
                                      child: Icon(icon, size: 22, color: color),
                                    ),
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.primary,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.volume_up,
                                          size: 11,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    isActive ? valueText : "--",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isActive
                                          ? AppColors.primary
                                          : Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            if (isActive) ...[
                              const SizedBox(width: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.notifications_active_outlined,
                                    size: 15,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '($triggerCount)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(width: 10),

                            GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                onToggle();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 54,
                                height: 26,
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? AppColors.primary.withAlpha(40)
                                      : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isActive
                                        ? AppColors.primary
                                        : Colors.grey.shade300,
                                    width: 1,
                                  ),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned(
                                      left: 6,
                                      child: Text(
                                        "ON",
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: isActive
                                              ? AppColors.primary
                                              : Colors.transparent,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 6,
                                      child: Text(
                                        "OFF",
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: !isActive
                                              ? Colors.grey.shade600
                                              : Colors.transparent,
                                        ),
                                      ),
                                    ),
                                    AnimatedAlign(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      curve: Curves.easeInOut,
                                      alignment: isActive
                                          ? Alignment.centerRight
                                          : Alignment.centerLeft,
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          color: isActive
                                              ? AppColors.primary
                                              : Colors.grey.shade500,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withAlpha(20),
                                              blurRadius: 2,
                                              offset: const Offset(0, 1),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        // ─── LÍNEA 2: BOTONES DE CONTROL (+ / -) Y SLIDER DE ALTURA FIJA ───
                        AnimatedSize(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeInOut,
                          alignment: Alignment.topCenter,
                          child: isActive
                              ? Column(
                                  children: [
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const SizedBox(width: 58),
                                        // 1.- Botón Menos Rápido
                                        _buildStepButton(
                                          icon: Icons.remove,
                                          enabled: isActive && value > min,
                                          onPressed: () {
                                            HapticFeedback.lightImpact();
                                            onChanged(
                                              (value - step).clamp(min, max),
                                            );
                                          },
                                        ),

                                        // 2.- Slider Adaptativo
                                        Expanded(
                                          child: SliderTheme(
                                            data: SliderTheme.of(context).copyWith(
                                              trackHeight: 3,
                                              thumbShape:
                                                  const RoundSliderThumbShape(
                                                    enabledThumbRadius: 6,
                                                  ),
                                              overlayShape:
                                                  const RoundSliderOverlayShape(
                                                    overlayRadius: 12,
                                                  ),
                                              activeTrackColor:
                                                  AppColors.primary,
                                              inactiveTrackColor:
                                                  Colors.grey.shade200,
                                              thumbColor: AppColors.primary,
                                            ),
                                            child: SizedBox(
                                              height:
                                                  24, // Limita estrictamente el alto para evitar desbordes
                                              child: Slider(
                                                value: value.clamp(min, max),
                                                min: min,
                                                max: max,
                                                divisions: ((max - min) / step)
                                                    .round(),
                                                onChanged: onChanged,
                                              ),
                                            ),
                                          ),
                                        ),

                                        // 3.- Botón Más Rápido
                                        _buildStepButton(
                                          icon: Icons.add,
                                          enabled: isActive && value < max,
                                          onPressed: () {
                                            HapticFeedback.lightImpact();
                                            onChanged(
                                              (value + step).clamp(min, max),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFitaAlarmRow({
    required bool isActive,
    required int triggerCount,
    required String valueText,
    required double distanceMeters,
    required VoidCallback onToggle,
    required VoidCallback onSelectPoint,
    required ValueChanged<double> onDistanceChanged,
    required VoidCallback onPlaySound,
    required BuildContext context,
    required AppLocalizations t,
    bool showBottomBorder = true,
  }) {
    final color = isActive ? AppColors.skyBlueDark : Colors.black87;

    return Container(
      decoration: showBottomBorder
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 0.5),
              ),
            )
          : null,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withAlpha(75),
                        AppColors.primary.withAlpha(38),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: LayoutBuilder(
              builder: (context, constraints) => Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: constraints.maxWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: onPlaySound,
                              behavior: HitTestBehavior.opaque,
                              child: SizedBox(
                                width: 46,
                                height: 46,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isActive
                                            ? Colors.white
                                            : const Color(0xFFF2F2F7),
                                        border: isActive
                                            ? Border.all(
                                                color: AppColors.primary
                                                    .withAlpha(100),
                                              )
                                            : null,
                                      ),
                                      child: Icon(Icons.location_on,
                                          size: 22, color: color),
                                    ),
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.primary,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.volume_up,
                                          size: 11,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    t.alarmsFitaTitle,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    isActive ? valueText : "--",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isActive
                                          ? AppColors.primary
                                          : Colors.grey.shade600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),

                            if (isActive) ...[
                              const SizedBox(width: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.notifications_active_outlined,
                                    size: 15,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '($triggerCount)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(width: 10),

                            GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                onToggle();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 54,
                                height: 26,
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? AppColors.primary.withAlpha(40)
                                      : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isActive
                                        ? AppColors.primary
                                        : Colors.grey.shade300,
                                    width: 1,
                                  ),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned(
                                      left: 6,
                                      child: Text(
                                        "ON",
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: isActive
                                              ? AppColors.primary
                                              : Colors.transparent,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 6,
                                      child: Text(
                                        "OFF",
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: !isActive
                                              ? Colors.grey.shade600
                                              : Colors.transparent,
                                        ),
                                      ),
                                    ),
                                    AnimatedAlign(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      curve: Curves.easeInOut,
                                      alignment: isActive
                                          ? Alignment.centerRight
                                          : Alignment.centerLeft,
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          color: isActive
                                              ? AppColors.primary
                                              : Colors.grey.shade500,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withAlpha(20),
                                              blurRadius: 2,
                                              offset: const Offset(0, 1),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        AnimatedSize(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeInOut,
                          alignment: Alignment.topCenter,
                          child: isActive
                              ? Column(
                                  children: [
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const SizedBox(width: 58),
                                        Expanded(
                                          flex: 1,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 2),
                                            child: ElevatedButton.icon(
                                              onPressed: onSelectPoint,
                                              icon: const Icon(Icons.map,
                                                  size: 16),
                                              label: Text(
                                                t.alarmsFitaSelectMap,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                              ),
                                              style:
                                                  ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppColors.primary
                                                        .withAlpha(40),
                                                foregroundColor:
                                                    AppColors.primary,
                                                padding: const EdgeInsets
                                                    .symmetric(vertical: 8),
                                                textStyle: const TextStyle(
                                                    fontSize: 11),
                                              ),
                                            ),
                                          ),
                                        ),

                                        Expanded(
                                          flex: 2,
                                          child: SliderTheme(
                                            data: SliderTheme.of(context)
                                                .copyWith(
                                              trackHeight: 3,
                                              thumbShape:
                                                  const RoundSliderThumbShape(
                                                    enabledThumbRadius: 6,
                                                  ),
                                              overlayShape:
                                                  const RoundSliderOverlayShape(
                                                    overlayRadius: 12,
                                                  ),
                                              activeTrackColor:
                                                  AppColors.primary,
                                              inactiveTrackColor:
                                                  Colors.grey.shade200,
                                              thumbColor: AppColors.primary,
                                            ),
                                            child: SizedBox(
                                              height: 24,
                                              child: Slider(
                                                value: distanceMeters
                                                    .clamp(10.0, 500.0),
                                                min: 10.0,
                                                max: 500.0,
                                                divisions: 49,
                                                onChanged: onDistanceChanged,
                                              ),
                                            ),
                                          ),
                                        ),

                                        Padding(
                                          padding: const EdgeInsets.only(
                                              left: 8, right: 4),
                                          child: Text(
                                            '${distanceMeters.toInt()}m',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primary,
                                            ),
                                            textAlign: TextAlign.right,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      icon: Icon(icon, size: 14),
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.primary.withAlpha(20),
        disabledForegroundColor: Colors.grey.shade400,
        disabledBackgroundColor: Colors.grey.shade100,
        shape: CircleBorder(
          side: BorderSide(
            color: enabled
                ? AppColors.primary.withAlpha(50)
                : Colors.grey.shade300,
            width: 0.8,
          ),
        ),
        minimumSize: const Size(22, 22),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
      onPressed: enabled ? onPressed : null,
    );
  }

  Future<void> _handleToggle(VoidCallback action) async {
    if (await PermissionsService.ensurePermissions(context)) {
      HapticFeedback.mediumImpact();
      action();
    }
  }
}
