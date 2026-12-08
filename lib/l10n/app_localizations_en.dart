// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'STRec';

  @override
  String get startRecording => 'Record';

  @override
  String get stopRecording => 'Stop recording';

  @override
  String get gpsDisabled => 'GPS is disabled';

  @override
  String get locationPermissionRequired => 'Location permission is required';

  @override
  String get exitWarning => 'Press back again to exit';

  @override
  String get exitWhileRecording => 'To exit, you must first finish the recording';

  @override
  String get exitWhileFollowing => 'To exit, you must first finish following the track';

  @override
  String get exitWhileRecordingAndFollowing => 'To exit, you must first finish the recording and following the track';

  @override
  String get longPressToFinish => 'Long press to finish recording';

  @override
  String get gpsDisabledTitle => 'GPS disabled';

  @override
  String get gpsDisabledMessage => 'GPS is disabled';

  @override
  String get cancel => 'CANCEL';

  @override
  String get close => 'CLOSE';

  @override
  String get ok => 'OK';

  @override
  String get settings => 'Settings';

  @override
  String get recoverTrackTitle => 'Pending route';

  @override
  String get recoverTrackMessage => 'A previous recording was not closed properly. Do you want to continue it or start a new one?';

  @override
  String get discard => 'DISCARD';

  @override
  String get recover => 'RECOVER';

  @override
  String get exportTitle => 'Export GPX';

  @override
  String get exportMessage => 'Do you want to export the track now?';

  @override
  String get export => 'EXPORT';

  @override
  String get importGpxTitle => 'Import GPX';

  @override
  String get importGpxMessage => 'You already have an active route or loaded data. Do you want to replace it with the GPX file?';

  @override
  String get import => 'IMPORT';

  @override
  String get viewModeTitle => 'View mode';

  @override
  String get viewModeMessage => 'Do you want to enter view mode? No new points will be added and recording will be disabled.';

  @override
  String get no => 'NO';

  @override
  String get activate => 'ACTIVATE';

  @override
  String get permissionNeededTitle => 'Permission required';

  @override
  String get continueLabel => 'CONTINUE';

  @override
  String get locationPermissionTitle => 'Location permission';

  @override
  String get locationPermissionMessage => 'The app does not have permission to access location. Do you want to open settings to grant it?';

  @override
  String get offTrack => 'You are drifting away from the route';

  @override
  String get backOnTrack => 'You are on the track';

  @override
  String get elevationFixing => 'Fixing altitudes';

  @override
  String get error => 'Error';

  @override
  String get gpsRecordByTime => 'Time-based recording';

  @override
  String get gpsRecordByDistance => 'Distance-based recording';

  @override
  String get gpsMaxAccuracy => 'Maximum accuracy';

  @override
  String get gpsRecordingMethod => 'Recording method';

  @override
  String get gpsSignalQuality => 'Signal quality';

  @override
  String get gpsDiagnosticMode => 'GPS diagnostic mode';

  @override
  String get gpsDiagnosticDescription => 'Records detailed telemetry. It may increase battery consumption.';

  @override
  String get gpxIncludeExtraData => 'Include extra data in GPX file';

  @override
  String get gpxAccuracyPerPoint => 'Accuracy per point';

  @override
  String get gpxSpeed => 'Speed';

  @override
  String get gpxHeading => 'Heading';

  @override
  String get gpxSatellites => 'Satellites';

  @override
  String get gpxVerticalAccuracy => 'Vertical accuracy';

  @override
  String get gpxSelectAll => 'Select all';

  @override
  String get gpxDeselectAll => 'Deselect all';

  @override
  String get gpxSaveTrack => 'Save track now';

  @override
  String get gpxTrackSaved => 'Track saved';

  @override
  String get switchOn => 'ON';

  @override
  String get switchOff => 'OFF';

  @override
  String get trackColor => 'Track color';

  @override
  String get changeTrackColor => 'CHANGE TRACK COLOR';

  @override
  String get trackWidth => 'Track width';

  @override
  String get trackPreview => 'Track preview:';

  @override
  String get pickColor => 'Pick a color';

  @override
  String get trackStatsTitle => 'Route data';

  @override
  String get statTime => 'Total time';

  @override
  String get statDistance => 'Total distance';

  @override
  String get statSpeed => 'Current speed';

  @override
  String get statMaxElevation => 'Maximum altitude';

  @override
  String get statMinElevation => 'Minimum altitude';

  @override
  String get statAscent => 'Accumulated ascent +';

  @override
  String get statDescent => 'Accumulated descent -';

  @override
  String get mapStatDistance => 'DIST.';

  @override
  String get mapStatRemaining => 'LEFT';

  @override
  String get mapStatTime => 'TIME';

  @override
  String get mapStatMoving => 'MOV.';

  @override
  String get mapStatStopped => 'STOP.';

  @override
  String get mapStatWaypoint => 'WPT';

  @override
  String get mapStatSpeed => 'SPD';

  @override
  String get mapStatSpeedAvg => 'AVG';

  @override
  String get mapStatSpeedTotal => 'TOTAL';

  @override
  String get mapStatSpeedMax => 'MAX';

  @override
  String get mapStatPace => 'PACE';

  @override
  String get mapStatPaceAvg => 'AVG PACE';

  @override
  String get mapStatAltitude => 'ALT';

  @override
  String get mapStatAltMax => 'MAX ALT';

  @override
  String get mapStatAltMin => 'MIN ALT';

  @override
  String get mapStatAscent => 'ASCENT';

  @override
  String get mapStatDescent => 'DESCENT';

  @override
  String get mapStatPosition => 'POS.';

  @override
  String get mapStatPositionDms => 'POS. DMS';

  @override
  String get mapStatPressure => 'PRESS.';

  @override
  String get mapStatGps => 'GPS';

  @override
  String get mapStatGpsAccuracy => 'GPS ACCURACY';

  @override
  String get statRemaining => 'Remaining';

  @override
  String get elevationProfile => 'Elevation profile';

  @override
  String get noData => 'No data';

  @override
  String get recordingTrack => 'Track';

  @override
  String get importedTrack => 'Route';

  @override
  String get resume => 'RESUME';

  @override
  String get stopFollowing => 'STOP';

  @override
  String get follow => 'FOLLOW ROUTE';

  @override
  String get pause => 'PAUSE';

  @override
  String get apply => 'APPLY';

  @override
  String get pendingChangesTitle => 'Pending changes';

  @override
  String get pendingChangesMessage => 'You have unsaved changes. Do you want to apply them before returning to the map?';

  @override
  String get settingsApplied => 'Settings applied!';

  @override
  String get gpsTab => 'GPS';

  @override
  String get gpxTab => 'GPX';

  @override
  String get trackTab => 'Track';

  @override
  String get applyUpper => 'APPLY';

  @override
  String get endOfTrack => 'You have reached the end of the track';

  @override
  String get reverseTrackTitle => 'Reverse direction';

  @override
  String get reverseTrackMessage => 'It looks like you are following the track in reverse. Do you want to invert it for better navigation?';

  @override
  String get reverseTrackConfirm => 'Yes, flip it';

  @override
  String get ignoreTrackReverse => 'No, keep it';

  @override
  String get gpxFilenameTitle => 'GPX file name';

  @override
  String get gpxFilenameLabel => 'File name';

  @override
  String get gpxFilenameHint => 'Enter the file name';

  @override
  String get recording => 'Recording...';

  @override
  String get paused => 'PAUSED';

  @override
  String get following => 'FOLLOWING';

  @override
  String get followPaused => 'TRACK PAUSED';

  @override
  String get track => 'Ruta';

  @override
  String get followShort => 'Seguir';

  @override
  String get followingTitle => 'SEGUIMIENTO';

  @override
  String get recordingTitle => 'GRABACIÓN';

  @override
  String get pauseShort => 'Pausa';

  @override
  String get stopShort => 'Detener';

  @override
  String get stopFollowingTitle => 'Stop Following';

  @override
  String get stopFollowingMessage => 'Do you want to stop following? The route will be removed from the map.';

  @override
  String get stopFollowingConfirm => 'STOP ROUTE';

  @override
  String get waypointNameTitle => 'Waypoint name';

  @override
  String get waypointNameHint => 'Enter a name';

  @override
  String get finishRecordingTitle => 'Finish recording';

  @override
  String get finishRecordingMessage => 'What would you like to do with the current recording?';

  @override
  String get finishRecordingConfirm => 'FINISH';

  @override
  String get shareTrack => 'SHARE';

  @override
  String get continueRecording => 'Continue recording';

  @override
  String get deleteTrackTitle => 'Delete track';

  @override
  String get deleteTrackMessage => 'Are you sure you want to delete this route? This action cannot be undone.';

  @override
  String get deleteTrackConfirm => 'DELETE';

  @override
  String get waypointDetailsTitle => 'Waypoint details';

  @override
  String get waypointName => 'Name';

  @override
  String get waypointAltitude => 'Altitude';

  @override
  String get waypointTrackPoint => 'Track point';

  @override
  String get waypointDistance => 'Accumulated distance';

  @override
  String get waypointTime => 'Time elapsed';

  @override
  String get gpsOptimizationTitle => 'GPS Optimization';

  @override
  String get gpsOptimizationMessage => 'For precise tracking, high-fidelity mode will be activated. This may increase battery consumption.';

  @override
  String get confirm => 'CONFIRM';

  @override
  String get notificationPermissionTitle => 'Tracking Notifications';

  @override
  String get understood => 'UNDERSTOOD';

  @override
  String get permissionNeededMessage => 'This application requires you to select the \'Allow all the time\' option to collect location data while the app is running. This allows us to record and track your routes in real time, even when the app is minimized or running in the background.';

  @override
  String get notificationPermissionMessage => 'This app runs a foreground service to ensure continuous GPS tracking while recording your route. A persistent notification will be displayed to keep you informed that the app is actively collecting location data, preventing the system from interrupting your trip.';

  @override
  String get gpxErrorInvalidExtension => 'The selected file is not a GPX file';

  @override
  String get gpxErrorRead => 'The GPX file could not be read';

  @override
  String get gpxErrorInvalidXml => 'The file does not appear to be valid GPX XML';

  @override
  String get gpxErrorNoGpxTag => 'The file contains no GPX data';

  @override
  String get alarms => 'Alarms';

  @override
  String get alarmsDistanceTitle => 'Distance';

  @override
  String get alarmsDistanceLabel => 'Meters traveled';

  @override
  String get alarmsAltitudeTitle => 'Altitude';

  @override
  String get alarmsAltitudeLabel => 'Elevation change (+/-)';

  @override
  String get alarmsTimeTitle => 'Time';

  @override
  String get alarmsTimeLabel => 'Seconds';

  @override
  String get alarmsAccSegmentLabel => 'Elevation';

  @override
  String get alarmsCotaSegmentLabel => 'Altitude';

  @override
  String alarmsCotaValue(int meters) {
    return 'Alt. $meters m';
  }

  @override
  String get alarmsVolume => 'Alarm volume';

  @override
  String get alarmsReorderHint => 'Touch and hold an alarm to move it';

  @override
  String get alarmsOrderError => 'Could not load or save the alarm order';

  @override
  String get gpsAutoConfigInfo => 'When following a track or enabling the distance alarm, the GPS automatically adjusts to improve accuracy.';

  @override
  String get gpsLockedMessage => 'Settings locked: Tracking or Alarm active';

  @override
  String get reasonAlarm => 'Alarm active';

  @override
  String get reasonTrack => 'Tracking in progress';

  @override
  String get barometerTitle => 'Barometer';

  @override
  String get fusedAltitude => 'Corrected Altitude';

  @override
  String get manualCalibration => 'Manual calibration';

  @override
  String get recalibrateGpsDem => 'Recalibrate with GPS/DEM';

  @override
  String get currentGpsAccuracy => 'Current GPS accuracy';

  @override
  String get insufficientCoverage => 'Insufficient coverage to calibrate properly.';

  @override
  String get waitingValidAltitude => 'Waiting for valid altitude signal...';

  @override
  String get barometerCalibratedSuccess => 'Barometer calibrated successfully';

  @override
  String get autoCalibrationInterval => 'Auto calibration interval';

  @override
  String get howOften => 'How often?';

  @override
  String get barometerExplanation => 'The barometer will automatically recalibrate after this time, provided GPS coverage is good.';

  @override
  String get statDetailRecordingData => 'Recording data';

  @override
  String get statDetailRealTrackSubtitle => 'Real-time track';

  @override
  String get statDetailReferenceData => 'Reference data';

  @override
  String get statDetailImportedTrackSubtitle => 'Imported track';

  @override
  String get statDetailBackButton => 'BACK TO STATISTICS';

  @override
  String statDetailChartTitle(Object label) {
    return '$label PROFILE';
  }

  @override
  String statDetailChartProfile(String label) {
    return '$label PROFILE';
  }

  @override
  String get waypointsRecorded => 'Track waypoints';

  @override
  String get waypointsImported => 'Route waypoints';

  @override
  String get noRecordedTrack => 'No track available';

  @override
  String get usingImportedTrack => 'Showing imported route';

  @override
  String get statTimeTotal => 'Total time';

  @override
  String get statTimeMoving => 'Moving time';

  @override
  String get statTimeStopped => 'Stopped time';

  @override
  String get statTimeToWaypoint => 'Time to next waypoint';

  @override
  String get statTimeSinceWaypoint => 'Time since last waypoint';

  @override
  String get maxSpeedThreshold => 'Speed threshold';

  @override
  String get maxSpeedThresholdDescription => 'At or below this limit, maximum speed must be sustained for 30 seconds. Above it, the smoothed speed is used.';

  @override
  String get statDistanceSinceWaypoint => 'Distance since last waypoint';

  @override
  String get statSpeedCurrent => 'Current speed';

  @override
  String get statSpeedAverage => 'Average speed';

  @override
  String get statSpeedTotal => 'Total average speed';

  @override
  String get statElevation => 'Elevation';

  @override
  String get statElevationCurrent => 'Current elevation';

  @override
  String get statGps => 'GPS';

  @override
  String get statHeading => 'Heading';

  @override
  String get statSatellites => 'Satellites';

  @override
  String get statAccuracy => 'Accuracy';

  @override
  String get satelliteSkyplotTitle => 'Skyplot';

  @override
  String get satelliteFlagsMode => 'Flags';

  @override
  String get satelliteGeometryMode => 'Geometries';

  @override
  String get satelliteSearching => 'Searching satellites... Make sure GPS is active outdoors.';

  @override
  String get satelliteNoVisible => 'No visible satellites';

  @override
  String get satelliteUtcTime => 'UTC Time';

  @override
  String get satelliteFixType => 'Fix Type';

  @override
  String get satelliteFix3dRtk => '3D/RTK Fix';

  @override
  String get satelliteNoFix => 'No Fix';

  @override
  String get satelliteSatellitesInView => 'Satellites in View';

  @override
  String get satelliteSatellitesInUse => 'Satellites in Use';

  @override
  String get satelliteConstellationGps => 'GPS';

  @override
  String get satelliteConstellationGlonass => 'GLONASS';

  @override
  String get satelliteConstellationGalileo => 'GALILEO';

  @override
  String get satelliteConstellationBeidou => 'BEIDOU';

  @override
  String get deleteWaypoint => 'Delete waypoint';

  @override
  String get deleteWaypointTitle => 'Delete waypoint?';

  @override
  String get deleteWaypointMessage => 'Are you sure you want to delete this point of interest permanently?';

  @override
  String get deleteConfirm => 'DELETE';

  @override
  String get waypointDeletedSuccess => 'Waypoint successfully deleted';

  @override
  String get statSpeedMax => 'Max Speed';

  @override
  String get statPaceAverage => 'Average Pace';

  @override
  String get statPace => 'Pace';

  @override
  String get statBarometerPressure => 'Atmospheric pressure';

  @override
  String get statRangeSelectedTitle => 'Selected range';

  @override
  String get statRangeDistance => 'Distance';

  @override
  String get statRangeAscent => 'Ascent';

  @override
  String get statRangeDescent => 'Descent';

  @override
  String get statRangeTime => 'Split time';

  @override
  String get statPositionDecimal => 'DD Position';

  @override
  String get statPositionDMS => 'DMS Position';

  @override
  String get demManagerTitle => 'DEM Cell Manager';

  @override
  String get demManagerDesc => 'Strack Rec automatically downloads elevation data when connected. Zoom in on the map to manually save up to 8 zones of 0.2° for offline use.';

  @override
  String get demCellDownloaded => 'Cell downloaded locally';

  @override
  String get demCellAvailable => 'Cell available to download';

  @override
  String get demDeleteConfirm => 'Do you want to delete this cell from disk?';

  @override
  String get demLimitReached => 'Limit reached. Delete an old cell to download a new one.';

  @override
  String get offlineTab => 'Offline';

  @override
  String get offlineTapRegion => 'Tap inside the rectangle to download the map of Catalonia for offline use.';

  @override
  String offlineTapRegionInfo(String name, String size) {
    return 'Tap to download \"$name\" ($size) for offline use.';
  }

  @override
  String get offlineDownloadTitle => 'Offline map';

  @override
  String get offlineDownloadConfirm => 'Download the map of Catalonia (~200 MB)? We recommend using Wi-Fi.';

  @override
  String get offlineDownloadDone => 'Map downloaded successfully';

  @override
  String get offlineDownloadError => 'Download failed. Please try again.';

  @override
  String get offlineDownloaded => 'Map of Catalonia downloaded';

  @override
  String get offlineUseOffline => 'Use the offline map';

  @override
  String get offlineDelete => 'Delete';

  @override
  String get offlineUseAllDownloaded => 'Use downloaded maps as offline cartography';

  @override
  String get offlineModeLabel => 'Offline mode';

  @override
  String get onlineLabel => 'Online';

  @override
  String get offlineEnableAfterDownload => 'Would you like to activate offline mode now to use the downloaded map?';

  @override
  String get offlineActivate => 'Activate';

  @override
  String get offlineModeActive => 'Offline active';

  @override
  String get offlineModeInactive => 'Offline inactive';

  @override
  String get offlineExpandPanel => 'Expand panel';

  @override
  String get offlineCollapsePanel => 'Minimize panel';

  @override
  String get offlineDownloadedBadge => 'Downloaded';

  @override
  String get offlineDownloadedMapsTitle => 'Downloaded maps';

  @override
  String get download => 'Download';

  @override
  String get downloading => 'Downloading...';

  @override
  String get offlineDownloadInProgress => 'A download is in progress';

  @override
  String get offlineExitCancelConfirm => 'A map download is in progress.\n\nIf you leave now, the download will be cancelled. Do you want to cancel and leave?';

  @override
  String get offlineKeepDownloading => 'Keep downloading';

  @override
  String get offlineCancelAndExit => 'Cancel and leave';

  @override
  String get offlineRegionAlreadyGenerated => 'This area has already been generated';

  @override
  String get offlineRegionsLoadFailed => 'Could not load areas available for generation';

  @override
  String get offlineRegionUnavailable => 'This area cannot be generated';

  @override
  String get offlineRequestFailed => 'Could not send the request';

  @override
  String offlineRequestFailedDetails(String error) {
    return 'Could not send the request.\n\n$error';
  }

  @override
  String get offlineAvailableRegionHint => 'Available: tap to download';

  @override
  String get offlineDownloadedRegionHint => 'Downloaded: tap to delete';

  @override
  String get offlineEnableHint => 'Download an area to enable offline mode';

  @override
  String get offlineLongPressHint => 'Long-press an empty area to request a map';

  @override
  String offlineRequestConfirm(String regionName) {
    return 'Start generating an offline map for $regionName?';
  }

  @override
  String get offlineContinue => 'Continue';

  @override
  String get offlineEmailRequestHint => 'Enter your email address to receive the link.';

  @override
  String get offlineEmailLabel => 'Email address';

  @override
  String get offlineEmailInvalid => 'Enter a valid email address';

  @override
  String get offlineSend => 'Send';

  @override
  String offlineRequestTitle(String regionName) {
    return 'Request: $regionName';
  }

  @override
  String get offlineRequestSent => 'Request sent';

  @override
  String get record => 'Record';

  @override
  String get recordPaused => 'Paused';

  @override
  String get recordStart => 'Start recording';

  @override
  String get recordPause => 'Pause';

  @override
  String get recordResume => 'Resume';

  @override
  String get recordStop => 'Stop';

  @override
  String get navigationLoadTrack => 'Load track';

  @override
  String get navigationFollow => 'Follow';

  @override
  String get navigationFollowing => 'Following...';

  @override
  String get navigationPaused => 'Paused';

  @override
  String get navigationStart => 'Start';

  @override
  String get navigationCancel => 'Remove';

  @override
  String get navigationStop => 'Stop';

  @override
  String get menuProfile => 'Profile';

  @override
  String get menuSettings => 'Settings';

  @override
  String get submenuImportGpx => 'Import GPX';

  @override
  String get submenuCancel => 'Cancel';

  @override
  String get submenuStop => 'Stop';

  @override
  String get submenuPause => 'Pause';

  @override
  String get submenuResume => 'Resume';

  @override
  String get submenuFollowingPause => 'Pause';

  @override
  String get submenuFollowingResume => 'Resume';

  @override
  String get submenuFollowingStop => 'Stop';

  @override
  String get gpsDisabledAppBar => 'NO GPS';

  @override
  String get recoverTrackDialogBody => 'An unsaved previous recording has been detected. Do you want to recover it or start a new one from scratch?';

  @override
  String get waypointNoGps => 'Waiting for GPS signal...';

  @override
  String get waypointDefaultPrefix => 'P';

  @override
  String get gpsSearching => 'Searching...';

  @override
  String get fixStart => 'Start point';

  @override
  String get fixEnd => 'End point';

  @override
  String get deleteCurrentTrackTitle => 'Delete data?';

  @override
  String get deleteCurrentTrackMessage => 'Do you want to delete the current track information?';

  @override
  String get deleteCurrentTrackKeep => 'KEEP';

  @override
  String get alarmsFitaTitle => 'Waypoint';

  @override
  String get alarmsFitaLabel => 'Meters from point';

  @override
  String get alarmsFitaSelectMap => 'Select on map';

  @override
  String get alarmsFitaNoPoint => '--';

  @override
  String get alarmsFitaReached => 'Waypoint reached';

  @override
  String get selectFitaMapTitle => 'Waypoints';

  @override
  String get selectFitaMapButton => 'Accept';

  @override
  String get selectFitaMapCancel => 'CANCEL';

  @override
  String get selectFitaMapAddedPoints => 'points added';

  @override
  String get selectFitaMapNewPoint => 'New';

  @override
  String get selectFitaMapNewPointRadius => 'Proximity radius';

  @override
  String get selectFitaMapDragHint => 'Edit mode: drag the purple point';

  @override
  String get selectFitaMapEditingWaypoint => 'Editing waypoint';

  @override
  String get selectFitaMapNewWaypoint => 'New waypoint';

  @override
  String get selectFitaMapEditingHelp => 'Drag the icon on the map to move it or adjust the radius.';

  @override
  String get selectFitaMapAddPoint => 'Add';

  @override
  String get selectFitaMapDeletePoint => 'Delete selected point';

  @override
  String get selectFitaMapDeleteAll => 'Delete all';

  @override
  String get selectFitaMapDeleteAllConfirm => 'Do you want to delete all waypoints?';

  @override
  String get alarmsFitaResetConfirm => 'Do you want to reset all waypoints? Those already reached will become pending again.';

  @override
  String get alarmsFitaResetYes => 'RESET';

  @override
  String get alarmsFitaResetKeep => 'KEEP';
}
