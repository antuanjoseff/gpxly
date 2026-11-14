# Solució de Memòria per a MapLibre: Arquitectura de Dues Capes (Base + Cua Viva)

## 1. Descripció del Problema
Quan es grava un track llarg (milers de punts), enviar tota la geometria acumulada (`coords` de 1.000 a 8.000+ punts) al motor natiu de MapLibre cada 2 segons provoca que MapLibre C++ (`libmapbox-gl.so`) destrueixi i re-creï els buffers de vèrtexs OpenGL per a tots els punts contínuament.
A causa de la fragmentació de memòria a l'assignador natiu d'Android (`jemalloc`), aquestes reassignacions freqüents no retornen la memòria al sistema operatiu, acumulant-se com a memòria `Unknown` (fins a 3,4 GB) fins que el sistema operatiu mata l'aplicació per `LOW_MEMORY`.

---

## 2. L'Arquitectura de Dues Capes

En lloc de reconstruir tot el track des del punt 0 cada 2 segons, dividim la visualització del track al mapa en dues capes que comparteixen el mateix estil visual (línia vermella, gruix 4.0, extrems arrodonits):

```
[Inici del track] ====== CAPA 1: TRACK BASE (Consolidada) ======> [Punt K] ====== CAPA 2: CUA VIVA ======> [Posició actual]
                                                                        ^
                                                                        Punt d'unió
```

### Capa 1: Track Base (`track_line`)
- Conté la ruta consolidada des del primer punt fins a l'últim punt consolidat $K$.
- **Només s'actualitza un cop cada 100 metres** (o el llindar configurat).
- Per a una sortida de 10 km, s'actualitza només 100 vegades en tota la ruta (en lloc de 7.200 vegades).

### Capa 2: Cua Viva (`track_animating_segment`)
- Conté únicament els punts recents des del punt d'unió $K$ fins a la posició actual de l'usuari.
- Com que es buida i es consolida a la base cada 100 metres, aquesta cua **només conté entre 2 i ~40 punts**.
- A cada punt GPS (cada 2 segons) i durant l'animació suau, **només s'actualitza aquesta petita cua**.
- Actualitzar 10 o 20 punts requereix menys d'1 KB de memòria nativa en C++, de manera que la fuga de memòria és pràcticament nul·la.

### Punt d'unió perfecte
Com que la Capa 2 comença exactament a la coordenada del punt $K$ (on acaba la Capa 1) i ambdues capes tenen idèntic color, gruix i unió arrodonida (`round`), per a l'usuari el track es veu com una **única línia contínua, sense talls ni salts**, amb el 100% de la precisió vectorial en fer zoom.

---

## 3. Paràmetre Configurable
El llindar de distància per a la consolidació es defineix a:
`lib/notifiers/helpers/thresholds.dart`:
```dart
static const double mapTrackConsolidationDistanceMeters = 100.0;
```
Aquest valor es pot ajustar fàcilment si en el futur es vol consolidar amb més o menys freqüència (p. ex. 50 m o 200 m).

---

## 4. Cicle de Vida i Finalització
- **En pausar o finalitzar la gravació:** Tot el recorregut es consolida a la Capa 1 (`track_line`) i la Capa 2 es buida.
- **En recuperar un track o carregar un GPX:** Es carrega complet a la Capa 1.
