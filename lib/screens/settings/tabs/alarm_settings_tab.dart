import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:reorderable_grid_view/reorderable_grid_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:strack_rec/l10n/app_localizations.dart';
import 'package:strack_rec/notifiers/alarm_settings_notifier.dart';
import 'package:strack_rec/notifiers/offline_maps_notifier.dart';
import 'package:strack_rec/screens/fita_waypoint_selection_screen.dart';
import 'package:strack_rec/screens/settings/widgets/fita_alarm_icon.dart';
import 'package:strack_rec/services/permissions_service.dart';
import 'package:strack_rec/theme/app_colors.dart';

enum _AlarmCardId { distance, fita, cota, ascent, descent, time }

class AlarmSettingsTab extends ConsumerStatefulWidget {
  const AlarmSettingsTab({super.key});

  @override
  ConsumerState<AlarmSettingsTab> createState() => _AlarmSettingsTabState();
}

class _AlarmSettingsTabState extends ConsumerState<AlarmSettingsTab> {
  static const _orderKey = 'alarm_card_order';
  static Future<void>? _pendingOrderSave;
  List<_AlarmCardId> _cardOrder = List.of(_AlarmCardId.values);
  SharedPreferences? _orderPreferences;

  @override
  void initState() {
    super.initState();
    _loadCardOrder();
  }

  Future<void> _loadCardOrder() async {
    try {
      final pendingSave = _pendingOrderSave;
      if (pendingSave != null) await pendingSave;
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_orderKey) ?? const <String>[];
      final byName = {for (final id in _AlarmCardId.values) id.name: id};
      final order = <_AlarmCardId>[];
      for (final name in stored) {
        final id = byName[name];
        if (id != null && !order.contains(id)) order.add(id);
      }
      for (final id in _AlarmCardId.values) {
        if (!order.contains(id)) order.add(id);
      }
      if (!mounted) return;
      setState(() {
        _cardOrder = order;
        _orderPreferences = prefs;
      });
    } on Exception catch (error) {
      _showOrderError(error);
    }
  }

  void _reorderCards(int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    final prefs = _orderPreferences;
    if (prefs == null) return;
    final order = List<_AlarmCardId>.of(_cardOrder);
    order.insert(newIndex, order.removeAt(oldIndex));
    setState(() => _cardOrder = order);
    final names = order.map((id) => id.name).toList();
    final previousSave = _pendingOrderSave ?? Future<void>.value();
    final save = previousSave.then((_) async {
      try {
        if (!await prefs.setStringList(_orderKey, names)) {
          throw Exception('SharedPreferences rejected the alarm order');
        }
      } on Exception catch (error) {
        _showOrderError(error);
      }
    });
    _pendingOrderSave = save;
    save.whenComplete(() {
      if (identical(_pendingOrderSave, save)) _pendingOrderSave = null;
    });
  }

  void _showOrderError(Object error) {
    debugPrint('Error storing or loading alarm order: $error');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.alarmsOrderError)),
    );
  }

  String _formatDistance(double m) =>
      m < 1000 ? '${m.toInt()} m' : '${(m / 1000).toStringAsFixed(1)} km';

  String _formatTime(int s) {
    if (s < 60) return '$s s';
    if (s < 3600) return '${(s / 60).round()} min';
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    return m == 0 ? '$h h' : '$h h $m min';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final settings = ref.watch(alarmSettingsProvider);
    final progress = ref.watch(alarmProgressProvider).value;
    final notifier = ref.read(alarmSettingsProvider.notifier);
    final sounds = ref.read(alarmEngineProvider).sounds;
    final fitaWaypoints = settings.configuredFitaWaypoints;
    final point = fitaWaypoints.isEmpty
        ? null
        : LatLng(fitaWaypoints.first.latitude, fitaWaypoints.first.longitude);
    final fitaMeters = fitaWaypoints.isEmpty
        ? settings.fitaMeters
        : fitaWaypoints.first.meters;

    Widget card({
      required bool active,
      required IconData icon,
      required String title,
      required String valueText,
      String? detailText,
      required int count,
      required double progressValue,
      required double value,
      required double min,
      required double max,
      required double step,
      required String Function(double) format,
      required ValueChanged<double> onSave,
      required VoidCallback onToggle,
      required VoidCallback onPlaySound,
      bool fita = false,
      bool reached = false,
      int waypointTotal = 0,
      int waypointReached = 0,
    }) {
      return _buildAlarmCard(
        active: active,
        icon: icon,
        title: title,
        valueText: valueText,
        detailText: detailText,
        count: count,
        progress: progressValue,
        onToggle: () => _handleToggle(onToggle),
        onPlaySound: onPlaySound,
        fita: fita,
        reached: reached,
        waypointTotal: waypointTotal,
        waypointReached: waypointReached,
        onConfigure: fita
            ? () => _configureFita(point, value)
            : () => _showConfiguration(
                title: title,
                value: value,
                min: min,
                max: max,
                step: step,
                format: format,
                onSave: onSave,
              ),
      );
    }

    final cards = {
      _AlarmCardId.distance: card(
        active: settings.distanceEnabled,
        icon: Icons.route,
        title: t.alarmsDistanceTitle,
        valueText: _formatDistance(settings.distanceMeters),
        count: settings.distanceAlarmCount,
        progressValue: progress?.distance ?? 0,
        value: settings.distanceMeters,
        min: 100,
        max: 5000,
        step: 100,
        format: _formatDistance,
        onSave: (v) => notifier.setDistanceAlarm(
          ref.read(alarmSettingsProvider).distanceEnabled,
          v,
        ),
        onToggle: () {
          final s = ref.read(alarmSettingsProvider);
          notifier.setDistanceAlarm(!s.distanceEnabled, s.distanceMeters);
        },
        onPlaySound: sounds.playDistanceAlarm,
      ),
      _AlarmCardId.fita: card(
        active: settings.fitaEnabled,
        icon: Icons.location_on,
        title: t.alarmsFitaTitle,
        valueText: point == null
            ? t.alarmsFitaNoPoint
            : progress?.fitaDistance == null
            ? '--'
            : _formatDistance(progress!.fitaDistance!),
        detailText: '< ${_formatDistance(fitaMeters)}',
        count: settings.fitaAlarmCount,
        progressValue: point == null ? 0 : progress?.fitaProgress ?? 0,
        value: fitaMeters,
        min: 10,
        max: 500,
        step: 10,
        format: (v) => '< ${_formatDistance(v)}',
        onSave: (v) => notifier.setFitaAlarm(
          ref.read(alarmSettingsProvider).fitaEnabled,
          v,
        ),
        onToggle: () async {
          final s = ref.read(alarmSettingsProvider);
          if (!s.fitaEnabled && s.configuredFitaWaypoints.isEmpty) return;
          var resetReached = true;
          if (!s.fitaEnabled &&
              s.configuredFitaWaypoints.every((w) => w.reached)) {
            final answer = await _askResetFitaWaypoints();
            if (answer == null) return;
            resetReached = answer;
          }
          notifier.setFitaAlarm(
            !s.fitaEnabled,
            s.fitaMeters,
            resetReached: resetReached,
          );
        },
        onPlaySound: sounds.playFitaAlarm,
        fita: true,
        reached: settings.fitaReached,
        waypointTotal: fitaWaypoints.length,
        waypointReached: fitaWaypoints.where((w) => w.reached).length,
      ),
      _AlarmCardId.cota: card(
        active: settings.cotaEnabled,
        icon: Icons.height_outlined,
        title: t.alarmsCotaSegmentLabel,
        valueText: t.alarmsCotaValue(settings.cotaMeters.toInt()),
        count: settings.cotaAlarmCount,
        progressValue: progress?.cotaProgress ?? 0,
        value: settings.cotaMeters,
        min: 50,
        max: 1000,
        step: 50,
        format: (v) => t.alarmsCotaValue(v.toInt()),
        onSave: (v) => notifier.setCotaAlarm(
          ref.read(alarmSettingsProvider).cotaEnabled,
          v,
        ),
        onToggle: () {
          final s = ref.read(alarmSettingsProvider);
          notifier.setCotaAlarm(!s.cotaEnabled, s.cotaMeters);
        },
        onPlaySound: sounds.playCotaAlarm,
      ),
      _AlarmCardId.ascent: card(
        active: settings.accEnabled,
        icon: Icons.trending_up,
        title: '${t.alarmsAccSegmentLabel} ↑',
        valueText: '+ ${settings.accMeters.toInt()} m',
        count: settings.accAlarmCount,
        progressValue: progress?.accProgress ?? 0,
        value: settings.accMeters,
        min: 10,
        max: 1000,
        step: 10,
        format: (v) => '+ ${v.toInt()} m',
        onSave: (v) =>
            notifier.setAccAlarm(ref.read(alarmSettingsProvider).accEnabled, v),
        onToggle: () {
          final s = ref.read(alarmSettingsProvider);
          notifier.setAccAlarm(!s.accEnabled, s.accMeters);
        },
        onPlaySound: sounds.playAccumulatedAscentAlarm,
      ),
      _AlarmCardId.descent: card(
        active: settings.accDownEnabled,
        icon: Icons.trending_down,
        title: '${t.alarmsAccSegmentLabel} ↓',
        valueText: '- ${settings.accDownMeters.toInt()} m',
        count: settings.accDownAlarmCount,
        progressValue: progress?.accDownProgress ?? 0,
        value: settings.accDownMeters,
        min: 10,
        max: 1000,
        step: 10,
        format: (v) => '- ${v.toInt()} m',
        onSave: (v) => notifier.setAccDownAlarm(
          ref.read(alarmSettingsProvider).accDownEnabled,
          v,
        ),
        onToggle: () {
          final s = ref.read(alarmSettingsProvider);
          notifier.setAccDownAlarm(!s.accDownEnabled, s.accDownMeters);
        },
        onPlaySound: sounds.playAccumulatedDescentAlarm,
      ),
      _AlarmCardId.time: card(
        active: settings.timeEnabled,
        icon: Icons.timer,
        title: t.alarmsTimeTitle,
        valueText: _formatTime(settings.timeSeconds),
        count: settings.timeAlarmCount,
        progressValue: progress?.time ?? 0,
        value: settings.timeSeconds.toDouble(),
        min: 60,
        max: 3600,
        step: 60,
        format: (v) => _formatTime(v.round()),
        onSave: (v) => notifier.setTimeAlarm(
          ref.read(alarmSettingsProvider).timeEnabled,
          v.round(),
        ),
        onToggle: () {
          final s = ref.read(alarmSettingsProvider);
          notifier.setTimeAlarm(!s.timeEnabled, s.timeSeconds);
        },
        onPlaySound: sounds.playTimeAlarm,
      ),
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: Text(t.alarms, style: const TextStyle(color: Colors.white)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildVolumeControl(context, t, settings.volume),
              const SizedBox(height: 8),
              Text(
                t.alarms.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade500,
                  letterSpacing: 1.1,
                ),
              ),
              Text(
                t.alarmsReorderHint,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final textScale =
                        MediaQuery.textScalerOf(context).scale(18) / 18;
                    final minHeight =
                        150.0 * (textScale > 1.0 ? textScale : 1.0);
                    final height = ((constraints.maxHeight - 24) / 3).clamp(
                      minHeight,
                      minHeight > 220.0 ? minHeight : 220.0,
                    );
                    return ReorderableGridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: height,
                      ),
                      dragEnabled: _orderPreferences != null,
                      onReorder: _reorderCards,
                      itemCount: _cardOrder.length,
                      itemBuilder: (context, index) {
                        final id = _cardOrder[index];
                        return KeyedSubtree(
                          key: ValueKey(id.name),
                          child: cards[id]!,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVolumeControl(
    BuildContext context,
    AppLocalizations t,
    double volume,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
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
          const Icon(Icons.volume_up, color: AppColors.primary, size: 24),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                tickMarkShape: SliderTickMarkShape.noTickMark,
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: AppColors.primary.withAlpha(30),
                thumbColor: AppColors.primary,
              ),
              child: Semantics(
                label: t.alarmsVolume,
                child: Slider(
                  value: volume,
                  divisions: 100,
                  onChanged: (value) =>
                      ref.read(alarmSettingsProvider.notifier).setVolume(value),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '${(volume * 100).round()}%',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmCard({
    required bool active,
    required IconData icon,
    required String title,
    required String valueText,
    required String? detailText,
    required int count,
    required double progress,
    required VoidCallback onToggle,
    required VoidCallback onPlaySound,
    required VoidCallback onConfigure,
    required bool fita,
    required bool reached,
    int waypointTotal = 0,
    int waypointReached = 0,
  }) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: title,
      toggled: active,
      button: true,
      onTap: onToggle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onToggle,
        child: Container(
          decoration: BoxDecoration(
            color: reached
                ? const Color(0xFFE4F4E8)
                : active
                ? const Color(0xFFE4F0FC)
                : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: reached
                ? Border.all(color: Colors.green.shade700, width: 1.5)
                : active
                ? Border.all(color: AppColors.primary, width: 1.5)
                : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(15),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: active ? progress.clamp(0.0, 1.0) : 0,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Stack(
                    children: [
                      Align(
                        alignment: Alignment.topCenter,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            fita
                                ? FitaAlarmIcon(
                                    isActive: active,
                                    onPlaySound: onPlaySound,
                                  )
                                : _buildSoundIcon(icon, active, onPlaySound),
                            // GestureDetector opac amb àrea ampla: evita que el toc
                            // arribi al GestureDetector de la cel·la (onToggle).
                            Tooltip(
                              message:
                                  '${AppLocalizations.of(context)!.settings}: $title',
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: onConfigure,
                                child: const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: Icon(
                                    Icons.settings,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Align(
                        alignment: Alignment.center,
                        child: ExcludeSemantics(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Row(
                          children: [
                            if (active && count > 0)
                              Visibility(
                                visible: false,
                                maintainState: true,
                                maintainAnimation: true,
                                maintainSize: true,
                                child: _buildAlarmCount(count),
                              ),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  if (reached)
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.center,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.check_circle,
                                            size: 16,
                                            color: Colors.green.shade800,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            AppLocalizations.of(
                                              context,
                                            )!.alarmsFitaReached,
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.green.shade800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else if (fita && waypointTotal > 0)
                                    _buildWaypointCounts(
                                      waypointTotal,
                                      waypointReached,
                                    )
                                  else
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.center,
                                      child: Text(
                                        active ? valueText : '--',
                                        maxLines: 1,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                  if (active && detailText != null && !reached)
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.center,
                                      child: Text(
                                        detailText,
                                        maxLines: 1,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.normal,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (active && count > 0) _buildAlarmCount(count),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWaypointCounts(int total, int reached) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_on, size: 20, color: Colors.black54),
          Text(
            '$total',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(width: 14),
          Icon(Icons.check_circle, size: 20, color: Colors.green.shade700),
          Text(
            '$reached',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.green.shade800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmCount(int count) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.notifications_active_outlined,
          size: 13,
          color: AppColors.primary,
        ),
        Text(
          '$count',
          style: const TextStyle(fontSize: 11, color: AppColors.primary),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildSoundIcon(IconData icon, bool active, VoidCallback onPlaySound) {
    return GestureDetector(
      onTap: onPlaySound,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 46,
        height: 46,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? Colors.white : const Color(0xFFF2F2F7),
                border: active
                    ? Border.all(color: AppColors.primary.withAlpha(100))
                    : null,
              ),
              child: Icon(
                icon,
                size: 22,
                color: active ? AppColors.skyBlueDark : Colors.black87,
              ),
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
                  border: Border.all(color: Colors.white, width: 1.5),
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
    );
  }

  Future<void> _configureFita(LatLng? point, double meters) async {
    final waypoints = ref.read(alarmSettingsProvider).configuredFitaWaypoints;
    final result = await Navigator.of(context).push<List<FitaWaypoint>>(
      MaterialPageRoute(
        builder: (_) => FitaWaypointSelectionScreen(
          isOfflineMode: ref.read(offlineMapsProvider).enabled,
          selectedPoint: point,
          initialMeters: meters,
          initialWaypoints: waypoints,
        ),
      ),
    );
    if (!mounted || result == null) return;
    final notifier = ref.read(alarmSettingsProvider.notifier);
    notifier.setFitaWaypoints(result);
  }

  Future<bool?> _askResetFitaWaypoints() {
    final t = AppLocalizations.of(context)!;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(t.alarmsFitaResetConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t.alarmsFitaResetKeep),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(t.alarmsFitaResetYes),
          ),
        ],
      ),
    );
  }

  Future<void> _showConfiguration({
    required String title,
    required double value,
    required double min,
    required double max,
    required double step,
    required String Function(double) format,
    required ValueChanged<double> onSave,
  }) async {
    var selectedValue = value.clamp(min, max);
    final t = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            '${t.settings}: $title',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                format(selectedValue),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Row(
                children: [
                  _buildStepButton(Icons.remove, selectedValue > min, () {
                    setDialogState(
                      () => selectedValue = (selectedValue - step).clamp(
                        min,
                        max,
                      ),
                    );
                  }),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(
                        context,
                      ).copyWith(tickMarkShape: SliderTickMarkShape.noTickMark),
                      child: Slider(
                        value: selectedValue,
                        min: min,
                        max: max,
                        divisions: ((max - min) / step).round(),
                        activeColor: AppColors.primary,
                        onChanged: (v) =>
                            setDialogState(() => selectedValue = v),
                      ),
                    ),
                  ),
                  _buildStepButton(Icons.add, selectedValue < max, () {
                    setDialogState(
                      () => selectedValue = (selectedValue + step).clamp(
                        min,
                        max,
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  if (selectedValue != value) onSave(selectedValue);
                  Navigator.of(dialogContext).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: Text(MaterialLocalizations.of(context).saveButtonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepButton(IconData icon, bool enabled, VoidCallback onPressed) {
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
        minimumSize: const Size(32, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: enabled
          ? () {
              HapticFeedback.lightImpact();
              onPressed();
            }
          : null,
    );
  }

  Future<void> _handleToggle(VoidCallback action) async {
    if (await PermissionsService.ensurePermissions(context)) {
      HapticFeedback.mediumImpact();
      action();
    }
  }
}
