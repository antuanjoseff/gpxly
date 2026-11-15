aquesta aplicació permet gravar un track i dibuixar-lo en el mapa. Per estalviar consum de ram el track es dibuixa fent servir dues layers. D'aquesta manera només els últims 100 metres (variable #sym:mapTrackConsolidationDistanceMeters ) fa la animació mentre que la part inicial del track roman fixa.
El problema està en l'eïna que permet selecccionar només una part del tram. Aquesta eïna s'activa amb el widget #sym:MapScissorsButtons
El fet que el track estigui dividit en dos layers fa que no es pugui seleccionar la part final del track.
És correcte això que dic?
