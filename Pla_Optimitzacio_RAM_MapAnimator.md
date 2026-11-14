# Pla d'Optimització de RAM a MapAnimator (Prevenció de tancament per LOW_MEMORY)

### Context del problema
Quan es grava un track (per exemple cada 2 segons), la memòria RSS a Android s'infla a un ritme de ~32 MiB/minut fins a arribar als 3,1 - 3,4 GB a la fila "Unknown", moment en què el sistema operatiu mata el procés.
La causa és que `MapAnimator` (`lib/utils/map_animator.dart`) executava un temporitzador de 15 passos cada 30 ms a cada punt GPS, fent 32 crides natives `setGeoJsonSource` i `setLayerProperties` al motor C++ de MapLibre, fins i tot quan l'app estava en segon pla (pantalla apagada) o quan el mòbil estava quiet (soroll del GPS).

### Objectiu dels canvis
Mantenir l'animació suau de l'últim segment quan l'usuari estigui mirant el mapa i caminant, però eliminant el 95% del malbaratament de memòria nativa:

1. **A `lib/screens/main_map/map_screen.dart`**:
   - Enviar a `mapAnimator.updateFromTrack` si l'aplicació està en primer pla (`isForeground`), comprovant `WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed`.

2. **A `lib/utils/map_animator.dart`**:
   - Afegir el paràmetre `bool isForeground` a `updateFromTrack` (i `_animateTrackProgress`).
   - **Condició de salt directe (sense animació)** si:
     a) L'aplicació NO està en primer pla (`!isForeground`).
     b) O la distància entre la penúltima i l'última coordenada és inferior a 1,5 metres (mòbil aturat o soroll de GPS).
     -> En aquests casos, actualitzar la línia directament en un sol pas: cridar `setTrackLineGeometry(controller, coords)` i `setUserLocationGeometry(controller, lat, lon)` una sola vegada i sortir.
   - **Quan s'animi el tram (en primer pla i en moviment real > 1,5 m)**:
     a) **ELIMINAR** la crida `setTrackLineGeometry(controller, baseCoords)` abans d'iniciar el temporitzador (evita reserialitzar i tessal·lar milers de punts de la línia base).
     b) **ELIMINAR** la crida `controller.setLayerProperties("track_animating_layer", ...)` de dins del bucle (evita forçar el motor C++ a re-avaluar l'estil a cada pas; deixar les propietats definides de forma fixa).
     c) **Reduir els passos** de 15 a 4 passos (interval de ~75 ms en comptes de 30 ms). L'animació es veu igual de fluida i redueix les crides JNI un 70%.
     d) Al final dels 4 passos, fixar la línia final amb `setTrackLineGeometry(controller, coords)` i buidar el segment d'animació.

3. **A `lib/screens/elevations/widgets/elevation_chart_widget.dart`**:
   - Al giny `LineChart(...)`, especificar `duration: Duration.zero` per evitar que la llibreria de gràfics faci animacions d'interpolació intermèdies cada 2 segons.
