# Grand Prix e Thunder Alley

Versione digitale in Godot 4.7 dei due giochi di corse di Jeff e Carla Horger (GMT Games):
**Grand Prix** (2016, monoposto) e **Thunder Alley** (2014, stock car). Le regole sono quelle ufficiali;
le piste di un gioco si possono usare con l'altro, come prevedono i regolamenti.

Si gioca su https://tannoiser2.github.io/Grand-Prix/

## Cosa c'è

- **Due regolamenti** in un solo motore (`scripts/motore.gd`): movimento Solitario, In fila / In scia,
  Inseguimento e Di testa con aggancio, spinte in avanti e laterali (avanti in GP, indietro in TA),
  Rischio, usura e penalità, gomme morbide/dure/bagnato e cambio obbligatorio, meteo, carte Evento con
  bandiere, zona di sicurezza, NPC di squadra e neutrali, soste ai box, ripartenze con gialla, doppia gialla
  e rossa, linea verde, doppiaggi, punteggi (GP 25-18-15..., TA 46-42-41... con i bonus di testa).
- **Sedici piste** ricostruite casella per casella dalle immagini originali (`tools/piste`, analisi con
  OpenCV): Bucketeyo Park, Niedra Cebulskie Speedway, Circuito Dr. Tomás Gómez, Vasel Towers Circuit,
  Yunta Brothers Velodrome, Saint Adriana Speedway, Pullinger's Pyramid, Verghn's Grove, Launius Raceway
  e, dall'espansione delle piste, Fraley & Sons Dirt Oval, Snug Harbor e Wellington (ovale e stradale) e
  Renay Heckman Memorial Speedway (anello esterno e percorso interno). Ogni percorso è una pista a sé.
- **Tutte le carte** (78 Corsa + 32 Evento di GP, 84 Corsa + 26 Evento di TA) tradotte in italiano
  sulla grafica originale.
- **IA** per ogni posto (Facile, Media, Forte), anche gare di sole IA. Valuta le mosse con i punti che
  porterebbero all'arrivo, l'usura e i Rischio; gioca le carte con usura sugli NPC, va ai box quando
  l'usura rallenta, pensa al cambio gomme. Nel browser ragiona a pezzi, senza bloccare lo schermo.
- **Tutorial** a turni guidati, **regolamento illustrato** completo (a pagine, con catalogo delle carte).
- **Online**: TV come pista e telefoni come mano di carte (QR code, `web/telefono.html`), oppure ospiti
  con il gioco completo e il codice della stanza. Firebase (progetto della ludoteca, radice `grandprix`).
- Salvataggio automatico della gara, replay continuo a fine gara, LOG delle decisioni da scaricare
  per allenare la IA.

## Comandi

Pista: un dito (o il mouse) trascina, due dita pizzicano per ingrandire e ruotano nel verso delle dita;
rotellina per lo zoom, tasto destro per ruotare. Le carte in mano sono i comandi: carta + auto, poi un numero
sulla pista e «Conferma».

## Sviluppo

- `tools/costruisci_web.sh` esporta in `build/web` con la pagina dei telefoni.
- `tools/controlla_glifi.py` controlla che ogni carattere esista nei font.
- Prove senza grafica: `godot --headless -s tests/raffica.gd` (partite fra IA su tutte le piste, con
  salvataggio e ripresa), `tests/prova_ia.gd`, fotografie dell'interfaccia con `tests/foto.gd`.
- Pubblicazione: Actions → Pubblica → Run workflow, oppure un commit con `[pubblica]` nel messaggio.

## Da fare

- Renay Heckman e i percorsi stradali (infield) di Snug Harbor e Wellington: hanno tratti in comune e incroci
  con l'ovale, che il motore a settori in fila non gestisce ancora.
- Espansione Crew Chief di Thunder Alley.
