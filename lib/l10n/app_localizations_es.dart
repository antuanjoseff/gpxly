// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'STRec';

  @override
  String get startRecording => 'Grabar';

  @override
  String get stopRecording => 'Detener grabación';

  @override
  String get gpsDisabled => 'El GPS está desactivado';

  @override
  String get locationPermissionRequired => 'Se requieren permisos de ubicación';

  @override
  String get exitWarning => 'Pulsa atrás otra vez para salir';

  @override
  String get exitWhileRecording => 'Para salir, primero debes finalizar la grabación';

  @override
  String get exitWhileFollowing => 'Para salir, primero debes finalizar el seguimiento';

  @override
  String get exitWhileRecordingAndFollowing => 'Para salir, primero debes finalizar la grabación y el seguimiento';

  @override
  String get longPressToFinish => 'Mantén pulsado para finalizar la grabación';

  @override
  String get gpsDisabledTitle => 'GPS';

  @override
  String get gpsDisabledMessage => 'GPS';

  @override
  String get cancel => 'CANCELAR';

  @override
  String get close => 'CERRAR';

  @override
  String get ok => 'ACEPTAR';

  @override
  String get settings => 'Configuración';

  @override
  String get recoverTrackTitle => 'Ruta pendiente';

  @override
  String get recoverTrackMessage => 'Se ha detectado una grabación que no se cerró correctamente. ¿Quieres continuarla o empezar una nueva?';

  @override
  String get discard => 'DESCARTAR';

  @override
  String get recover => 'RECUPERAR';

  @override
  String get exportTitle => 'Exportar GPX';

  @override
  String get exportMessage => '¿Quieres exportar el track ahora?';

  @override
  String get export => 'EXPORTAR';

  @override
  String get importGpxTitle => 'Importar GPX';

  @override
  String get importGpxMessage => 'Ya tienes una ruta activa o datos cargados. ¿Quieres sustituirlos por el archivo GPX?';

  @override
  String get import => 'IMPORTAR';

  @override
  String get viewModeTitle => 'Modo visualización';

  @override
  String get viewModeMessage => '¿Quieres entrar en modo visualización? No se añadirán puntos nuevos y la grabación quedará desactivada.';

  @override
  String get no => 'NO';

  @override
  String get activate => 'ACTIVAR';

  @override
  String get permissionNeededTitle => 'Permiso necesario';

  @override
  String get continueLabel => 'CONTINUAR';

  @override
  String get locationPermissionTitle => 'Permiso de ubicación';

  @override
  String get locationPermissionMessage => 'La aplicación no tiene permisos para acceder a la ubicación. ¿Quieres abrir la configuración para concederlos?';

  @override
  String get offTrack => 'Te estás alejando de la ruta';

  @override
  String get backOnTrack => 'Estás sobre el track';

  @override
  String get elevationFixing => 'Corrigiendo altitudes';

  @override
  String get error => 'Error';

  @override
  String get gpsRecordByTime => 'Grabación por tiempo';

  @override
  String get gpsRecordByDistance => 'Grabación por distancia';

  @override
  String get gpsMaxAccuracy => 'Precisión máxima';

  @override
  String get gpsRecordingMethod => 'Método de grabación';

  @override
  String get gpsSignalQuality => 'Calidad de la señal';

  @override
  String get gpsDiagnosticMode => 'Modo de diagnóstico GPS';

  @override
  String get gpsDiagnosticDescription => 'Registra telemetría detallada. Puede aumentar el consumo de batería.';

  @override
  String get gpxIncludeExtraData => 'Incluir datos extra en el archivo GPX';

  @override
  String get gpxAccuracyPerPoint => 'Precisión por punto';

  @override
  String get gpxSpeed => 'Velocidad';

  @override
  String get gpxHeading => 'Rumbo (Heading)';

  @override
  String get gpxSatellites => 'Satélites';

  @override
  String get gpxVerticalAccuracy => 'Precisión vertical';

  @override
  String get gpxSelectAll => 'Marcar todo';

  @override
  String get gpxDeselectAll => 'Desmarcar todo';

  @override
  String get gpxSaveTrack => 'Guardar track ahora';

  @override
  String get gpxTrackSaved => 'Track guardado';

  @override
  String get switchOn => 'ON';

  @override
  String get switchOff => 'OFF';

  @override
  String get trackColor => 'Color del track';

  @override
  String get changeTrackColor => 'CAMBIAR COLOR DEL TRAZO';

  @override
  String get trackWidth => 'Grosor del trazo';

  @override
  String get trackPreview => 'Previsualización del trazo:';

  @override
  String get pickColor => 'Elige un color';

  @override
  String get trackStatsTitle => 'Datos de la ruta';

  @override
  String get statTime => 'Tiempo total';

  @override
  String get statDistance => 'Distancia total';

  @override
  String get statSpeed => 'Velocidad actual';

  @override
  String get statMaxElevation => 'Cota máxima';

  @override
  String get statMinElevation => 'Cota mínima';

  @override
  String get statAscent => 'Desnivel acumulado +';

  @override
  String get statDescent => 'Desnivel acumulado -';

  @override
  String get mapStatDistance => 'DIST.';

  @override
  String get mapStatRemaining => 'REST.';

  @override
  String get mapStatTime => 'TIEMPO';

  @override
  String get mapStatMoving => 'MOV.';

  @override
  String get mapStatStopped => 'PAR.';

  @override
  String get mapStatWaypoint => 'HITO';

  @override
  String get mapStatSpeed => 'VEL.';

  @override
  String get mapStatSpeedAvg => 'MEDIA';

  @override
  String get mapStatSpeedTotal => 'TOTAL';

  @override
  String get mapStatSpeedMax => 'MÁX.';

  @override
  String get mapStatPace => 'RITMO';

  @override
  String get mapStatPaceAvg => 'RITMO M.';

  @override
  String get mapStatAltitude => 'COTA';

  @override
  String get mapStatAltMax => 'COTA MÁX.';

  @override
  String get mapStatAltMin => 'COTA MÍN.';

  @override
  String get mapStatAscent => 'SUBIDA';

  @override
  String get mapStatDescent => 'BAJADA';

  @override
  String get mapStatPosition => 'POS.';

  @override
  String get mapStatPositionDms => 'POS. DMS';

  @override
  String get mapStatPressure => 'PRES.';

  @override
  String get mapStatGps => 'GPS';

  @override
  String get mapStatGpsAccuracy => 'PRECISIÓN GPS';

  @override
  String get statRemaining => 'Restante';

  @override
  String get elevationProfile => 'Perfil de elevación';

  @override
  String get noData => 'Sin datos';

  @override
  String get recordingTrack => 'Track';

  @override
  String get importedTrack => 'Ruta';

  @override
  String get resume => 'REANUDAR';

  @override
  String get stopFollowing => 'DETENER';

  @override
  String get follow => 'SEGUIR RUTA';

  @override
  String get pause => 'PAUSA';

  @override
  String get apply => 'APLICAR';

  @override
  String get pendingChangesTitle => 'Cambios pendientes';

  @override
  String get pendingChangesMessage => 'Has realizado cambios que no has aplicado. ¿Quieres aplicarlos antes de volver al mapa?';

  @override
  String get settingsApplied => '¡Configuración aplicada!';

  @override
  String get gpsTab => 'GPS';

  @override
  String get gpxTab => 'GPX';

  @override
  String get trackTab => 'Track';

  @override
  String get applyUpper => 'APLICAR';

  @override
  String get endOfTrack => 'Has llegado al final del track';

  @override
  String get reverseTrackTitle => 'Dirección inversa';

  @override
  String get reverseTrackMessage => 'Parece que estás siguiendo el track en dirección inversa. ¿Quieres invertirlo para mejorar la navegación?';

  @override
  String get reverseTrackConfirm => 'Si, invertir';

  @override
  String get ignoreTrackReverse => 'No, continuar';

  @override
  String get gpxFilenameTitle => 'Nombre del archivo GPX';

  @override
  String get gpxFilenameLabel => 'Nombre del archivo';

  @override
  String get gpxFilenameHint => 'Introduce el nombre del archivo';

  @override
  String get recording => 'Grabando..';

  @override
  String get paused => 'PAUSADO';

  @override
  String get following => 'SIGUIENDO';

  @override
  String get followPaused => 'RUTA EN PAUSA';

  @override
  String get track => 'Track';

  @override
  String get followShort => 'Follow';

  @override
  String get followingTitle => 'FOLLOWING';

  @override
  String get recordingTitle => 'RECORDING';

  @override
  String get pauseShort => 'Pause';

  @override
  String get stopShort => 'Stop';

  @override
  String get stopFollowingTitle => 'Detener seguimiento';

  @override
  String get stopFollowingMessage => '¿Quieres detener el seguimiento? Se quitará la ruta del mapa.';

  @override
  String get stopFollowingConfirm => 'DETENER RUTA';

  @override
  String get waypointNameTitle => 'Nombre del waypoint';

  @override
  String get waypointNameHint => 'Introduce un nombre';

  @override
  String get finishRecordingTitle => 'Finalizar grabación';

  @override
  String get finishRecordingMessage => '¿Qué quieres hacer con la grabación actual?';

  @override
  String get finishRecordingConfirm => 'FINALIZAR';

  @override
  String get shareTrack => 'COMPARTIR';

  @override
  String get continueRecording => 'Continuar grabando';

  @override
  String get deleteTrackTitle => 'Eliminar ruta';

  @override
  String get deleteTrackMessage => '¿Estás seguro de que quieres eliminar esta ruta? Esta acción no se puede deshacer.';

  @override
  String get deleteTrackConfirm => 'ELIMINAR';

  @override
  String get waypointDetailsTitle => 'Detalles del waypoint';

  @override
  String get waypointName => 'Nombre';

  @override
  String get waypointAltitude => 'Altitud';

  @override
  String get waypointTrackPoint => 'Punto de la ruta';

  @override
  String get waypointDistance => 'Distancia acumulada';

  @override
  String get waypointTime => 'Tiempo transcurrido';

  @override
  String get gpsOptimizationTitle => 'Optimización GPS';

  @override
  String get gpsOptimizationMessage => 'Para un seguimiento preciso, activaremos el modo de alta fidelidad. Esto puede aumentar el consumo de batería.';

  @override
  String get confirm => 'CONFIRMAR';

  @override
  String get notificationPermissionTitle => 'Notificaciones de seguimiento';

  @override
  String get understood => 'ENTENDIDO';

  @override
  String get permissionNeededMessage => 'Esta aplicación requiere que selecciones la opción \'Permitir siempre\' para poder recopilar los datos de ubicación durante la ejecución de la app. Esto permite registrar y hacer el seguimiento de tus rutas en tiempo real, incluso cuando la tienes minimizada o trabaja en segundo plano.';

  @override
  String get notificationPermissionMessage => 'Esta aplicación ejecuta un servicio en primer plano para garantizar un seguimiento GPS continuo mientras registras tu ruta. Se mostrará una notificación persistente para informarte de que la aplicación está recopilando datos de ubicación de forma activa, evitando que el sistema interrumpa tu viaje.';

  @override
  String get gpxErrorInvalidExtension => 'El archivo seleccionado no es un GPX';

  @override
  String get gpxErrorRead => 'No se ha podido leer el archivo GPX';

  @override
  String get gpxErrorInvalidXml => 'El archivo no parece ser un XML GPX válido';

  @override
  String get gpxErrorNoGpxTag => 'El archivo no contiene datos GPX';

  @override
  String get alarms => 'Alarmas';

  @override
  String get alarmsDistanceTitle => 'Distancia';

  @override
  String get alarmsDistanceLabel => 'Metros recorridos';

  @override
  String get alarmsAltitudeTitle => 'Altitud';

  @override
  String get alarmsAltitudeLabel => 'Metros de desnivel (+/-)';

  @override
  String get alarmsTimeTitle => 'Tiempo';

  @override
  String get alarmsTimeLabel => 'Segundos';

  @override
  String get alarmsAccSegmentLabel => 'Desnivel';

  @override
  String get alarmsCotaSegmentLabel => 'Cotas';

  @override
  String alarmsCotaValue(int meters) {
    return 'Cota $meters m';
  }

  @override
  String get alarmsVolume => 'Volumen de las alarmas';

  @override
  String get alarmsReorderHint => 'Mantén pulsada una alarma para moverla';

  @override
  String get alarmsOrderError => 'No se ha podido cargar o guardar el orden de las alarmas';

  @override
  String get gpsAutoConfigInfo => 'Cuando sigues un track o activas la alarma por distancia, el GPS se autoconfigura para mejorar la precisión.';

  @override
  String get gpsLockedMessage => 'Configuración bloqueada: Seguimiento o Alarma activa';

  @override
  String get reasonAlarm => 'Alarma activa';

  @override
  String get reasonTrack => 'Seguimiento en curso';

  @override
  String get barometerTitle => 'Barómetro';

  @override
  String get fusedAltitude => 'Altitud corregida';

  @override
  String get manualCalibration => 'Calibración manual';

  @override
  String get recalibrateGpsDem => 'Recalibrar con GPS/DEM';

  @override
  String get currentGpsAccuracy => 'Precisión GPS actual';

  @override
  String get insufficientCoverage => 'Cobertura insuficiente para calibrar bien.';

  @override
  String get waitingValidAltitude => 'Esperando señal de altitud válida...';

  @override
  String get barometerCalibratedSuccess => 'Barómetro calibrado con éxito';

  @override
  String get autoCalibrationInterval => 'Intervalo de calibración automático';

  @override
  String get howOften => '¿Cada cuánto tiempo?';

  @override
  String get barometerExplanation => 'El barómetro se recalibrará automáticamente cada vez que pase este tiempo, siempre que la cobertura GPS sea buena.';

  @override
  String get statDetailRecordingData => 'Datos de la grabación';

  @override
  String get statDetailRealTrackSubtitle => 'Track en tiempo real';

  @override
  String get statDetailReferenceData => 'Datos de referencia';

  @override
  String get statDetailImportedTrackSubtitle => 'Track importado';

  @override
  String get statDetailBackButton => 'VOLVER A ESTADÍSTICAS';

  @override
  String statDetailChartTitle(Object label) {
    return 'PERFIL DE $label';
  }

  @override
  String statDetailChartProfile(String label) {
    return 'PERFIL DE $label';
  }

  @override
  String get waypointsRecorded => 'Waypoints track';

  @override
  String get waypointsImported => 'Waypoints ruta';

  @override
  String get noRecordedTrack => 'No hay ningún track disponible';

  @override
  String get usingImportedTrack => 'Mostrando ruta importada';

  @override
  String get statTimeTotal => 'Tiempo total';

  @override
  String get statTimeMoving => 'Tiempo en movimiento';

  @override
  String get statTimeStopped => 'Tiempo detenido';

  @override
  String get statTimeToWaypoint => 'Tiempo hasta el siguiente waypoint';

  @override
  String get statTimeSinceWaypoint => 'Tiempo desde el último waypoint';

  @override
  String get maxSpeedThreshold => 'Umbral de velocidad';

  @override
  String get maxSpeedThresholdDescription => 'Hasta este límite, la velocidad máxima debe mantenerse 30 segundos. Por encima, se utiliza la velocidad suavizada.';

  @override
  String get statDistanceSinceWaypoint => 'Distancia desde el último waypoint';

  @override
  String get statSpeedCurrent => 'Velocidad actual';

  @override
  String get statSpeedAverage => 'Velocidad media';

  @override
  String get statSpeedTotal => 'Velocidad media total';

  @override
  String get statElevation => 'Altitud';

  @override
  String get statElevationCurrent => 'Altitud actual';

  @override
  String get statGps => 'GPS';

  @override
  String get statHeading => 'Rumbo';

  @override
  String get statSatellites => 'Satélites';

  @override
  String get statAccuracy => 'Precisión';

  @override
  String get satelliteSkyplotTitle => 'Carta celeste';

  @override
  String get satelliteFlagsMode => 'Banderas';

  @override
  String get satelliteGeometryMode => 'Geometrías';

  @override
  String get satelliteSearching => 'Buscando satélites... Asegúrate de tener el GPS activo al aire libre.';

  @override
  String get satelliteNoVisible => 'No hay satélites visibles';

  @override
  String get satelliteUtcTime => 'Hora UTC';

  @override
  String get satelliteFixType => 'Tipo de fix';

  @override
  String get satelliteFix3dRtk => 'Fix 3D/RTK';

  @override
  String get satelliteNoFix => 'Sin fix';

  @override
  String get satelliteSatellitesInView => 'Satélites a la vista';

  @override
  String get satelliteSatellitesInUse => 'Satélites en uso';

  @override
  String get satelliteConstellationGps => 'GPS';

  @override
  String get satelliteConstellationGlonass => 'GLONASS';

  @override
  String get satelliteConstellationGalileo => 'GALILEO';

  @override
  String get satelliteConstellationBeidou => 'BEIDOU';

  @override
  String get deleteWaypoint => 'Eliminar hito';

  @override
  String get deleteWaypointTitle => '¿Eliminar hito?';

  @override
  String get deleteWaypointMessage => '¿Estás seguro de que quieres borrar este punto de interés definitivamente?';

  @override
  String get deleteConfirm => 'ELIMINAR';

  @override
  String get waypointDeletedSuccess => 'Hito borrado correctamente';

  @override
  String get statSpeedMax => 'Velocidad Máxima';

  @override
  String get statPaceAverage => 'Ritmo Medio';

  @override
  String get statPace => 'Ritmo';

  @override
  String get statBarometerPressure => 'Presión atmosférica';

  @override
  String get statRangeSelectedTitle => 'Rango seleccionado';

  @override
  String get statRangeDistance => 'Distancia';

  @override
  String get statRangeAscent => 'Desnivel +';

  @override
  String get statRangeDescent => 'Desnivel -';

  @override
  String get statRangeTime => 'Tiempo del tramo';

  @override
  String get statPositionDecimal => 'Posición GD';

  @override
  String get statPositionDMS => 'Posición DMS';

  @override
  String get demManagerTitle => 'Gestor de Celdas DEM';

  @override
  String get demManagerDesc => 'Strack Rec descarga automáticamente la altitud si hay cobertura. Acércate al mapa para guardar manualmente hasta 8 zonas de 0.2° para usar offline.';

  @override
  String get demCellDownloaded => 'Celda descargada en local';

  @override
  String get demCellAvailable => 'Celda disponible para descargar';

  @override
  String get demDeleteConfirm => '¿Quieres eliminar esta celda del disco?';

  @override
  String get demLimitReached => 'Techo alcanzado. Elimina una celda antigua para bajar una nueva.';

  @override
  String get offlineTab => 'Offline';

  @override
  String get offlineTapRegion => 'Toca dentro del rectángulo para descargar el mapa de Cataluña para uso offline.';

  @override
  String offlineTapRegionInfo(String name, String size) {
    return 'Toca para descargar «$name» ($size) para uso offline.';
  }

  @override
  String get offlineDownloadTitle => 'Mapa offline';

  @override
  String get offlineDownloadConfirm => '¿Quieres descargar el mapa de Cataluña (~200 MB)? Recomendamos hacerlo con Wi-Fi.';

  @override
  String get offlineDownloadDone => 'Mapa descargado correctamente';

  @override
  String get offlineDownloadError => 'Error en la descarga. Inténtalo de nuevo.';

  @override
  String get offlineDownloaded => 'Mapa de Cataluña descargado';

  @override
  String get offlineUseOffline => 'Usar el mapa offline';

  @override
  String get offlineDelete => 'Eliminar';

  @override
  String get offlineUseAllDownloaded => 'Usar los mapas descargados como cartografía offline';

  @override
  String get offlineModeLabel => 'Modo sin conexión';

  @override
  String get onlineLabel => 'En línea';

  @override
  String get offlineEnableAfterDownload => '¿Quieres activar ahora el modo sin conexión para usar el mapa descargado?';

  @override
  String get offlineActivate => 'Activar';

  @override
  String get offlineModeActive => 'Offline activo';

  @override
  String get offlineModeInactive => 'Offline inactivo';

  @override
  String get offlineExpandPanel => 'Expandir panel';

  @override
  String get offlineCollapsePanel => 'Minimizar panel';

  @override
  String get offlineDownloadedBadge => 'Descargado';

  @override
  String get offlineDownloadedMapsTitle => 'Mapas descargados';

  @override
  String get download => 'Descargar';

  @override
  String get downloading => 'Descargando...';

  @override
  String get offlineDownloadInProgress => 'Hay una descarga en curso';

  @override
  String get offlineExitCancelConfirm => 'Hay una descarga de cartografía en curso.\n\nSi sales ahora, la descarga se cancelará. ¿Quieres cancelarla y salir?';

  @override
  String get offlineKeepDownloading => 'Seguir descargando';

  @override
  String get offlineCancelAndExit => 'Cancelar y salir';

  @override
  String get offlineRegionAlreadyGenerated => 'Esta zona ya está generada';

  @override
  String get offlineRegionsLoadFailed => 'No se han podido cargar las zonas disponibles para generar';

  @override
  String get offlineRegionUnavailable => 'No se puede generar esta zona';

  @override
  String get offlineRequestFailed => 'No se ha podido enviar la solicitud';

  @override
  String offlineRequestFailedDetails(String error) {
    return 'No se ha podido enviar la solicitud.\n\n$error';
  }

  @override
  String get offlineAvailableRegionHint => 'Disponible: toca para descargar';

  @override
  String get offlineDownloadedRegionHint => 'Descargada: toca para eliminar';

  @override
  String get offlineEnableHint => 'Descarga una zona para activar el modo offline';

  @override
  String get offlineLongPressHint => 'Mantén pulsado en una zona vacía para solicitar un mapa';

  @override
  String offlineRequestConfirm(String regionName) {
    return '¿Quieres iniciar la generación de un mapa offline para $regionName?';
  }

  @override
  String get offlineContinue => 'Continuar';

  @override
  String get offlineEmailRequestHint => 'Introduce tu correo electrónico para recibir el enlace.';

  @override
  String get offlineEmailLabel => 'Correo electrónico';

  @override
  String get offlineEmailInvalid => 'Introduce un correo válido';

  @override
  String get offlineSend => 'Enviar';

  @override
  String offlineRequestTitle(String regionName) {
    return 'Solicitud: $regionName';
  }

  @override
  String get offlineRequestSent => 'Solicitud enviada';

  @override
  String get record => 'Grabar';

  @override
  String get recordPaused => 'Pausado';

  @override
  String get recordStart => 'Iniciar grabación';

  @override
  String get recordPause => 'Pausar';

  @override
  String get recordResume => 'Reanudar';

  @override
  String get recordStop => 'Finalizar';

  @override
  String get navigationLoadTrack => 'Cargar track';

  @override
  String get navigationFollow => 'Seguir';

  @override
  String get navigationFollowing => 'Siguiendo...';

  @override
  String get navigationPaused => 'Pausado';

  @override
  String get navigationStart => 'Iniciar';

  @override
  String get navigationCancel => 'Eliminar';

  @override
  String get navigationStop => 'Finalizar';

  @override
  String get menuProfile => 'Perfil';

  @override
  String get menuSettings => 'Ajustes';

  @override
  String get submenuImportGpx => 'Importar GPX';

  @override
  String get submenuCancel => 'Cancelar';

  @override
  String get submenuStop => 'Finalizar';

  @override
  String get submenuPause => 'Pausar';

  @override
  String get submenuResume => 'Reanudar';

  @override
  String get submenuFollowingPause => 'Pausar';

  @override
  String get submenuFollowingResume => 'Reanudar';

  @override
  String get submenuFollowingStop => 'Finalizar';

  @override
  String get gpsDisabledAppBar => 'SIN GPS';

  @override
  String get recoverTrackDialogBody => 'Se han detectado datos de una ruta anterior no guardada. ¿Quieres recuperarla o prefieres empezar una nueva desde cero?';

  @override
  String get waypointNoGps => 'Esperando señal GPS...';

  @override
  String get waypointDefaultPrefix => 'P';

  @override
  String get gpsSearching => 'Buscando...';

  @override
  String get fixStart => 'Punto de inicio';

  @override
  String get fixEnd => 'Punto final';

  @override
  String get deleteCurrentTrackTitle => '¿Eliminar datos?';

  @override
  String get deleteCurrentTrackMessage => '¿Quieres eliminar la información actual del track?';

  @override
  String get deleteCurrentTrackKeep => 'MANTENER';

  @override
  String get alarmsFitaTitle => 'Hito';

  @override
  String get alarmsFitaLabel => 'Metros del punto';

  @override
  String get alarmsFitaSelectMap => 'Selecciona en el mapa';

  @override
  String get alarmsFitaNoPoint => '--';

  @override
  String get alarmsFitaReached => 'Hito alcanzado';

  @override
  String get selectFitaMapTitle => 'Hitos';

  @override
  String get selectFitaMapButton => 'Aceptar';

  @override
  String get selectFitaMapCancel => 'CANCELAR';

  @override
  String get selectFitaMapAddedPoints => 'puntos añadidos';

  @override
  String get selectFitaMapNewPoint => 'Nuevo';

  @override
  String get selectFitaMapNewPointRadius => 'Radio de proximidad';

  @override
  String get selectFitaMapDragHint => 'Modo edición: arrastra el punto morado';

  @override
  String get selectFitaMapEditingWaypoint => 'Editando punto';

  @override
  String get selectFitaMapNewWaypoint => 'Nuevo punto';

  @override
  String get selectFitaMapEditingHelp => 'Arrastra el icono en el mapa para moverlo o ajusta el radio.';

  @override
  String get selectFitaMapAddPoint => 'Añadir';

  @override
  String get selectFitaMapDeletePoint => 'Eliminar punto seleccionado';

  @override
  String get selectFitaMapDeleteAll => 'Borrar todo';

  @override
  String get selectFitaMapDeleteAllConfirm => '¿Quieres eliminar todos los hitos?';

  @override
  String get alarmsFitaResetConfirm => '¿Quieres reiniciar todos los hitos? Los ya alcanzados volverán a estar pendientes.';

  @override
  String get alarmsFitaResetYes => 'REINICIAR';

  @override
  String get alarmsFitaResetKeep => 'MANTENER';
}
