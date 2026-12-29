class_name Regole
## Regolamento illustrato di Grand Prix e Thunder Alley, a pagine (niente barre di scorrimento):
## a sinistra l'indice dei capitoli, a destra la pagina su due colonne con immagini, carte, segnalini e schemi.
## Se una colonna non entra, il testo si rimpicciolisce finché sta nella pagina.

static var _pagine: Array = []

## blocchi: ["h", titolo] ["t", testo con [b]] ["img", percorso, altezza] ["carte", gioco, tipo, [id...]]
## ["segn", gioco, [[nome, didascalia]...]] ["schema", tipo] ["col"] = passa alla seconda colonna ["catalogo", gioco, tipo, da, a]
static func pagine() -> Array:
	if not _pagine.is_empty():
		return _pagine
	var P := []
	P.append({"cap": "Benvenuti", "t": "Due giochi, una pista", "b": [
		["img", "img/splash.webp", 250],
		["t", "[b]Grand Prix[/b] (GMT Games, 2016) e [b]Thunder Alley[/b] (GMT Games, 2014) sono due giochi di corse di Jeff e Carla Horger che condividono lo stesso cuore: le auto non si muovono da sole, ma in gruppo. Spingi chi hai davanti, trascini chi ti segue in scia, chiudi la strada e cerchi il varco giusto."],
		["t", "In [b]Grand Prix[/b] guidi una scuderia di Formula: due monoposto per giocatore, più le auto non giocanti (NPC) che completano la griglia di 22 auto. Contano le gomme, il meteo e il cambio gomme obbligatorio."],
		["col"],
		["t", "In [b]Thunder Alley[/b] guidi una squadra di stock car, da 3 a 6 auto per giocatore secondo il numero di giocatori. L'usura è temporanea o permanente, le gialle fanno ripartire il gruppo compatto e chi sta in testa a fine turno guadagna punti bonus."],
		["h", "Obiettivo"],
		["t", "Vince il giocatore che, sommando i punti delle posizioni d'arrivo di tutte le sue auto (e i bonus in Thunder Alley), totalizza di più. Una gara dura da 1 a 4 giri secondo la pista."],
		["h", "In questa versione"],
		["t", "Tutte le carte sono tradotte in italiano con la grafica originale. Puoi correre contro la IA, con più persone sullo stesso schermo, con la TV come tavolo e i telefoni come mano di carte (QR code), oppure online con il codice della stanza. Le piste di Grand Prix e Thunder Alley si possono usare con entrambi i regolamenti, come previsto dalle regole ufficiali."],
		["t", "Snug Harbor, Wellington e Renay Heckman hanno due percorsi sullo stesso tabellone: l'ovale (o l'anello esterno) e il percorso stradale o interno. Nell'app sono due piste distinte da scegliere nella preparazione."],
	]})
	P.append({"cap": "La pista", "t": "Caselle, settori e corsie", "b": [
		["img", "piste/mini/bucketeyo.webp", 260],
		["t", "[b]Casella[/b]: ogni rettangolo della pista. In una casella ci sta una sola auto, tranne che nella corsia box, dove possono fermarsi più auto una sull'altra."],
		["t", "[b]Settore[/b]: la fila di caselle (da 2 a 5) che va dalla corsia box al muro esterno, tutte alla stessa distanza dal traguardo. Le posizioni in gara si contano per settori."],
		["t", "[b]Corsia[/b]: una fila di caselle in lunghezza. In curva le corsie possono restringersi (corsie che convergono) o allargarsi (corsie che divergono): quando c'è una scelta, decide il giocatore attivo."],
		["col"],
		["t", "[b]Corsia box[/b] (Grand Prix) o [b]banchina[/b] (Thunder Alley): la corsia interna dove si va solo per le soste ai box, alla fine del turno."],
		["t", "[b]Muro esterno[/b]: il bordo esterno della pista. Nessuna auto può uscire oltre il muro, tranne per l'evento «Uscita di pista»."],
		["t", "[b]Traguardo[/b]: la linea dietro cui si schiera la griglia di partenza e che si attraversa per completare un giro. Vince la prima auto che lo attraversa dopo aver completato tutti i giri."],
		["t", "[b]Corsie di ripartenza[/b]: le due corsie più interne della pista, usate per ricompattare il gruppo dopo le bandiere gialle e rosse."],
		["t", "[b]Linea verde[/b]: all'ultimo giro, se il leader è a 8 caselle o meno dal traguardo (7 in Thunder Alley), le ripartenze non si fanno più."],
	]})
	P.append({"cap": "Preparazione GP", "t": "Preparazione di Grand Prix", "b": [
		["t", "Grand Prix si gioca da 2 a 11. In pista ci sono sempre [b]22 auto[/b]: le due auto di ogni giocatore e gli NPC che servono per arrivare a 22."],
		["h", "Auto e carte per numero di giocatori"],
		["t", "2 giocatori: 4 NPC di squadra a testa, 10 NPC neutrali, mano di 12 carte\n3 giocatori: 3 NPC di squadra, 7 neutrali, 8 carte\n4 giocatori: 3 NPC di squadra, 2 neutrali, 6 carte\n5 giocatori: 2 NPC di squadra, 2 neutrali, 5 carte\n6 giocatori: 10 neutrali, 4 carte\n7 giocatori: 8 neutrali, 4 carte\n8 giocatori: 6 neutrali, 3 carte\n9 giocatori: 4 neutrali, 3 carte\n10 giocatori: 2 neutrali, 3 carte\n11 giocatori: nessun NPC, 3 carte"],
		["segn", "GP", [["npc_control_gray", "Stella grigia"], ["npc_control_blue", "Rombo blu"], ["npc_control_green", "Cerchio verde"], ["npc_control_yellow", "Quadrato giallo"], ["npc_control_purple", "Triangolo viola"]]],
		["col"],
		["h", "Gli NPC"],
		["t", "Gli [b]NPC di squadra[/b] hanno il simbolo del giocatore (stella, rombo, cerchio, quadrato, triangolo): solo lui li può attivare, una volta per turno. Gli [b]NPC neutrali[/b] li attiva chi arriva prima. Gli NPC non prendono mai segnalini Usura o Rischio e non danno punti a nessuno."],
		["h", "La griglia"],
		["t", "Si estrae a sorte una sola auto per squadra: la prima estratta parte in pole, la seconda al secondo posto e così via. Poi le seconde auto di ogni squadra si mettono in ordine inverso a partire dal 12° posto. Gli NPC, estratti a sorte, riempiono i posti liberi. Si può anche scegliere la griglia tutta a sorte."],
		["h", "Gomme e meteo"],
		["t", "Si parte con la pista asciutta (oppure bagnata o a sorte). Ogni giocatore sceglie in segreto le gomme di ogni sua auto: morbide (rosse), dure (bianche) o da bagnato (blu, solo se piove)."],
	]})
	P.append({"cap": "Preparazione TA", "t": "Preparazione di Thunder Alley", "b": [
		["t", "Thunder Alley si gioca da 2 a 7. Ogni giocatore guida una squadra di stock car con il proprio colore."],
		["h", "Auto per giocatore"],
		["t", "2 giocatori: 6 auto a testa\n3 giocatori: 5 auto\n4 giocatori: 4 auto\n5, 6 o 7 giocatori: 3 auto\nLa mano di carte è sempre uguale al numero di auto più una."],
		["h", "La griglia e la Barra squadre"],
		["t", "Si gira la prima carta Corsa: in basso c'è la [b]Barra squadre[/b], una fila di colori. La prima squadra della barra mette la sua prima auto in pole, la seconda squadra al secondo posto e così via; poi si torna indietro nell'ordine inverso (a serpentina) finché tutte le auto sono in griglia."],
		["col"],
		["img", "img/arte_ta.webp", 230],
		["h", "La Barra squadre negli eventi"],
		["t", "Quando un evento colpisce più auto di giocatori diversi alla pari, si gira una carta Corsa e si guarda la Barra squadre: tocca alla prima squadra della barra fra quelle coinvolte. Se quella squadra ha più auto colpibili, sceglie il proprietario. In Grand Prix al posto della barra si fa un [b]sorteggio della squadra[/b] con il sacchetto."],
	]})
	P.append({"cap": "Il turno", "t": "Sequenza di gioco", "b": [
		["t", "Un [b]turno[/b] è composto da tante [b]attivazioni[/b]: ogni auto in gara viene attivata una volta per turno. In ogni turno:"],
		["t", "[b]1. Riempire la mano.[/b] A partire dal primo giocatore, tutti pescano carte Corsa fino ad avere la mano piena. Se il mazzo finisce, si rimescolano gli scarti."],
		["t", "[b]2. Fase delle azioni.[/b] A partire dal primo giocatore e in senso orario, ognuno fa una sola azione e passa la mano al successivo. Si continua finché tutte le auto sono state attivate o nessuno può più agire."],
		["t", "[b]3. Fine del turno.[/b] Si pesca e si risolve una carta Evento (non se un'auto ha già tagliato il traguardo finale); si fanno le soste ai box; il primo giocatore diventa chi ha l'auto in testa; si tolgono le auto doppiate; ognuno può scartare le carte che non vuole."],
		["col"],
		["h", "Le azioni possibili"],
		["t", "[b]Giocare una carta[/b] su una propria auto, su un proprio NPC di squadra o su un NPC neutrale non ancora attivato, e muoverla."],
		["t", "[b]Passare[/b]: si può fare solo «attivando» un'auto della propria squadra già uscita dalla gara."],
		["t", "[b]Eliminare[/b] un'auto con sei o più segnalini Usura (non conta il Rischio), quando la si attiva."],
		["t", "[b]Ritirare[/b] volontariamente una propria auto non ancora attivata."],
		["t", "Attenzione: se usi tutte le carte per muovere gli NPC, potresti restare senza carte per le tue auto! In Thunder Alley, alla fine di ogni turno, l'auto in testa riceve un segnalino [b]Leader del turno[/b] (se più auto sono nello stesso settore in testa, lo ricevono tutte)."],
	]})
	P.append({"cap": "Concetti", "t": "Leader, ordine di gara, doppiati", "b": [
		["segn", "GP", [["current_leader", "Leader"], ["lapped_car", "Doppiata"], ["current_lap", "Giro"]]],
		["t", "[b]Leader[/b]: l'auto che ha completato più giri ed è più vicina al traguardo. Se due auto sono nello stesso settore, è in testa quella più interna."],
		["t", "[b]Ordine di gara[/b]: si calcola come il leader, per tutte le auto. Le auto ai box contano come dietro alle auto in pista dello stesso settore, ma possono essere davanti ad auto più indietro. Nell'app l'ordine di gara è sempre visibile a sinistra."],
		["col"],
		["t", "[b]Doppiaggio[/b]: quando il leader entra nel settore di un'auto che ha completato meno giri, quell'auto è doppiata. Se torna davanti al leader non lo è più. A fine turno le auto ancora doppiate escono dalla gara e prendono la posizione più bassa rimasta. Dopo una doppia gialla o una rossa nessuno è più doppiato."],
		["t", "[b]Ritiro ed eliminazione[/b]: un'auto ritirata o eliminata prende la posizione più bassa ancora libera. Con le auto ritirate si può passare il turno."],
		["t", "[b]Curve[/b]: non hanno regole speciali, a parte le corsie che convergono e divergono. In curva si cambia corsia, si spinge di lato e si va ai box come in rettilineo."],
	]})
	P.append({"cap": "Carte Corsa", "t": "Com'è fatta una carta Corsa", "b": [
		["carte", "GP", "corsa", [0, 52]],
		["t", "[b]Nome[/b]: se lo sfondo del nome è colorato, l'auto giocatore attivata prende un segnalino Usura di quel colore (gli NPC no). Sfondo bianco: nessuna usura."],
		["t", "[b]Velocità in pista[/b] (il numero grande): i punti movimento (PM) dell'auto, meno l'eventuale penalità per usura."],
		["col"],
		["t", "[b]Velocità box[/b] (il numero piccolo): i PM per uscire dai box o rientrare in pista. Si usa sempre con movimento solitario, senza penalità e senza prendere usura."],
		["t", "[b]Icona del movimento[/b]: Solitario, In fila (GP) / In scia (TA), Inseguimento o Di testa."],
		["t", "[b]Istruzioni[/b] del capo meccanico (GP) o dello spotter (TA): effetti speciali che hanno la precedenza sulle regole."],
		["t", "[b]Barra squadre[/b] (solo Thunder Alley): i colori in basso, per la griglia e per gli spareggi."],
		["t", "In questa app [b]le carte sono i comandi[/b]: tocchi la carta, tocchi l'auto, e sulla pista compaiono i numeri delle caselle dove l'auto può arrivare. Passando sopra un numero vedi l'anteprima di tutte le auto che si muovono."],
	]})
	P.append({"cap": "Movimento", "t": "Le basi del movimento", "b": [
		["t", "L'auto attiva riceve tanti PM quanta è la velocità della carta (meno la penalità di usura) e [b]deve spenderli tutti[/b]. Si muove in avanti o di lato, mai in diagonale (salvo carte speciali), mai all'indietro, e non può entrare due volte nella stessa casella nella stessa attivazione."],
		["h", "Costi in Grand Prix"],
		["t", "Avanzare costa sempre [b]1 PM[/b], anche se la casella davanti è occupata: l'auto davanti viene spinta. Spostarsi di lato in una casella libera costa 1 PM; spostarsi di lato in una casella occupata costa [b]2 PM[/b] e fa prendere un segnalino [b]Rischio[/b] all'auto giocatore."],
		["schema", "costi"],
		["col"],
		["h", "Costi in Thunder Alley"],
		["t", "Entrare in una casella libera, avanti o di lato, costa 1 PM. Spostare di lato un'auto costa 2 PM (niente segnalini Rischio). [b]Spingere in avanti[/b] un'auto con movimento Solitario o Di testa costa [b]3 PM[/b]; con In scia e Inseguimento le auto davanti si agganciano e si spingono senza costi in più."],
		["h", "Aggancio"],
		["t", "Le auto nella stessa corsia, muso contro coda, possono essere [b]agganciate[/b]: quando l'auto attiva agganciata si muove, si muovono anche le altre. Spende i PM solo l'auto attiva. Le auto agganciate non scelgono mai nulla: decide tutto il giocatore attivo."],
	]})
	P.append({"cap": "Tipi di movimento", "t": "Solitario, In fila, Inseguimento, Di testa", "b": [
		["h", "Solitario"],
		["schema", "solo"],
		["t", "Si muove solo l'auto attiva. Può spingere le auto davanti (aggancio condizionato) e smettere di spingerle quando vuole, cambiando corsia. Le auto dietro non si muovono mai."],
		["h", "In fila (GP) / In scia (TA)"],
		["schema", "fila"],
		["t", "Il movimento più comune. Quando l'auto avanza si aggancia alle auto subito dietro e subito davanti: tutta la fila si muove insieme, e chi si trova sulla strada entra nella fila. Prima di avanzare può spostarsi di lato quanto vuole; una volta agganciata non può più cambiare corsia."],
		["col"],
		["h", "Inseguimento"],
		["schema", "insegui"],
		["t", "Come In fila, ma le auto dietro non vengono mai trascinate: l'auto attiva spinge soltanto quelle davanti. Una volta agganciata non cambia più corsia."],
		["h", "Di testa"],
		["schema", "testa"],
		["t", "L'auto attiva tira dietro di sé le auto che erano in fila dietro di lei all'inizio: ognuna occupa la casella appena lasciata da quella davanti. Può spostarsi di lato quando vuole e la fila la segue. Non aggancia mai auto nuove; se dietro non c'è nessuno, è come Solitario."],
	]})
	P.append({"cap": "Spostamenti", "t": "Spostamenti laterali e curve", "b": [
		["h", "Spostamento laterale (2 PM)"],
		["schema", "laterale"],
		["t", "L'auto attiva entra di lato in una casella occupata: l'auto che c'era viene spinta di una corsia nella stessa direzione, e se lì c'è un'altra auto anche quella viene spinta, a catena. Si può fare più volte nella stessa attivazione."],
		["t", "[b]Grand Prix[/b]: se l'auto spinta è già contro il muro o contro la corsia box, viene spinta [b]avanti[/b] di una casella. Ogni spostamento laterale dà un segnalino Rischio all'auto giocatore attiva (non uscendo dai box)."],
		["t", "[b]Thunder Alley[/b]: se l'auto spinta è già contro il muro o la banchina, viene spinta [b]indietro[/b] di una casella, insieme a tutte le auto dietro di lei."],
		["col"],
		["h", "Fila e curve"],
		["t", "Quando una fila agganciata entra in curva o ne esce e c'è una scelta di corsia, decide il giocatore attivo, e tutta la fila deve prendere la stessa corsia. Se una carta impone una corsia (Linea interna, Linea esterna), vale per tutta la fila."],
		["h", "Uscita dai box"],
		["t", "Un'auto ai box rientra nel suo turno successivo usando la velocità box della carta, con movimento Solitario, senza penalità e senza prendere usura. La prima mossa deve essere laterale verso la pista, anche se serve spostare un'auto (2 PM, senza Rischio)."],
		["t", "Nell'app, toccando un numero sulla pista vedi in giallo l'arrivo dell'auto attiva e in bianco le auto spinte o trascinate."],
	]})
	P.append({"cap": "Carte speciali", "t": "Le istruzioni speciali", "b": [
		["t", "[b]Fionda, Sfida, A tavoletta[/b]: una volta per attivazione l'auto può avanzare in diagonale in una casella vuota. Con Fionda e A tavoletta (Di testa) la fila dietro fa lo stesso movimento."],
		["t", "[b]Prudenza, Inseguire la gara, Ritmo veloce, In scia[/b]: l'auto attiva non può fare spostamenti laterali."],
		["t", "[b]Aria pulita[/b]: dopo il movimento, se l'auto è sola nel suo settore e non è in testa, può saltare in avanti fino al settore subito dietro la prima auto che trova, senza entrare nel suo settore."],
		["t", "[b]Sovrasterzo / Sottosterzo[/b]: finito il movimento l'auto deve spostarsi di una corsia verso l'interno (sovrasterzo) o verso l'esterno (sottosterzo), se la casella è libera. Non costa PM."],
		["col"],
		["t", "[b]Staccata al limite[/b]: spesi tutti i PM, l'auto può scambiarsi di posto con l'auto subito davanti."],
		["t", "[b]Sorpasso, Nel gruppo[/b]: l'auto può scambiarsi di posto con l'auto subito davanti al costo di 1 PM, anche più volte."],
		["t", "[b]Zig-zag, Sportellate[/b]: ogni spostamento laterale è gratuito, anche spostando un'altra auto (in Grand Prix si prende comunque il segnalino Rischio)."],
		["t", "[b]Gioco di squadra[/b] (TA): dopo il movimento, una seconda auto della tua squadra avanza di 3 caselle in scia, qualunque sia la sua usura."],
		["t", "[b]Linea interna / Linea esterna[/b] (TA): l'auto si sposta solo verso l'interno (o l'esterno) o dritto; in curva prende la corsia più interna (o esterna)."],
		["t", "Nella zona di sicurezza i sorpassi (Sorpasso, Staccata al limite, Nel gruppo) non sono permessi."],
	]})
	P.append({"cap": "Usura GP", "t": "Usura, Rischio e gomme (Grand Prix)", "b": [
		["segn", "GP", [["tire_wear_1", "Gomme 1"], ["suspension_wear_1", "Sosp. 1"], ["brake_wear_5", "Freni 5"], ["wing_wear_5", "Alettone 5"], ["transmission_wear_10", "Cambio 10"], ["engine_wear_10", "Motore 10"], ["catastrophic_wear", "Carrozzeria"], ["close_call", "Rischio"]]],
		["t", "Le auto giocatore prendono segnalini [b]Usura[/b] dalle carte Corsa (dopo il movimento) e dagli eventi (subito). Il numero è il tempo ai box per toglierlo: Gomme e Sospensioni 1 casella, Freni e Alettone 5, Cambio e Motore 10. La Carrozzeria (rossa) non si toglie mai."],
		["h", "Penalità di velocità"],
		["t", "Con 3 segnalini Usura l'auto attiva perde 3 PM, con 4 ne perde 4, con 5 ne perde 5. Con 6 o più, la prossima volta che viene attivata è eliminata. I segnalini Rischio non contano. La velocità non scende mai sotto zero e l'usura della carta si prende lo stesso."],
		["col"],
		["h", "Segnalini Rischio"],
		["t", "Si prendono spostando di lato altre auto e con alcune carte. Non rallentano, ma molti eventi colpiscono l'auto con più Rischio; quando succede, l'auto li perde tutti."],
		["h", "Le gomme"],
		["segn", "GP", [["tire_soft", "Morbide"], ["tire_hard", "Dure"], ["tire_wet", "Bagnato"]]],
		["t", "[b]Morbide[/b]: una volta per giro, dopo il movimento, l'auto può muovere ancora con la velocità box della carta in movimento Solitario, prendendo un segnalino Gomme. [b]Dure[/b]: nessun bonus. [b]Bagnato[/b]: obbligatorie con la pioggia; non si montano con l'asciutto."],
		["t", "[b]Cambio obbligatorio[/b]: ogni auto deve cambiare tipo di gomme almeno una volta in gara, altrimenti all'arrivo è squalificata. Passare al bagnato vale solo se piove. Se piove per tutta la gara non c'è obbligo."],
	]})
	P.append({"cap": "Usura TA", "t": "Usura temporanea e permanente (Thunder Alley)", "b": [
		["h", "Temporanea (si toglie ai box)"],
		["segn", "TA", [["temporary_tires", "Gomme"], ["temporary_suspension", "Sospensioni blu"], ["temporary_body", "Carrozzeria grigia"], ["temporary_fuel", "Carburante"]]],
		["h", "Permanente (resta fino alla fine)"],
		["segn", "TA", [["permanent_suspension", "Sospensioni gialle"], ["permanent_transmission", "Cambio"], ["permanent_serious_body", "Carrozzeria rossa"], ["permanent_engine", "Motore"]]],
		["col"],
		["t", "Le auto prendono usura dalle carte Corsa (dopo il movimento) e dagli eventi (subito). In Thunder Alley [b]anche tutte le auto dei giocatori[/b] prendono usura: non ci sono NPC."],
		["t", "[b]Penalità[/b]: come in Grand Prix, con 3 segnalini (temporanei e permanenti insieme) l'auto perde 3 PM, con 4 ne perde 4, con 5 ne perde 5; con 6 viene eliminata quando la si attiva."],
		["t", "Non ci sono segnalini Rischio né gomme da scegliere: il pericolo arriva dalle carte Evento che colpiscono l'auto con più segnalini di un certo tipo."],
		["segn", "TA", [["turn_leader", "Leader del turno"], ["most_laps_led_1_point", "Più giri in testa"]]],
	]})
	P.append({"cap": "Eventi", "t": "Carte Evento e bandiere", "b": [
		["carte", "GP", "eventi", [17, 9]],
		["t", "A fine turno si gira una carta Evento e la si risolve. Se nessuna auto ha i requisiti, non succede nulla (in Grand Prix gli NPC vanno comunque ai box). Se più auto di giocatori diversi sono alla pari, decide il sorteggio della squadra (GP) o la Barra squadre (TA). L'icona in alto a sinistra dice quali segnalini contano."],
		["col"],
		["t", "[b]Verde[/b]: nessuna conseguenza, si continua."],
		["t", "[b]Gialla[/b], [b]gialla e rossa[/b] (GP): si crea una [b]zona di sicurezza[/b] di 11 settori centrata sull'auto colpita. In Thunder Alley la gialla fa ripartire il gruppo."],
		["t", "[b]Doppia gialla[/b] (GP): ripartenza lanciata. [b]Rossa[/b]: ripartenza da fermi; in Grand Prix tutte le auto tolgono l'usura riparabile. In Thunder Alley la rossa è la pioggia: alla seconda volta (dopo almeno un giro) la gara finisce."],
		["t", "[b]Nera[/b]: l'auto colpita si ritira. [b]Nera con disco arancio[/b]: l'auto deve fermarsi ai box e spendere il doppio del tempo per togliere tutta l'usura."],
		["h", "Zona di sicurezza"],
		["t", "Nei settori della zona si corre in una sola corsia, quella interna: appena creata, le auto scendono all'interno spingendo avanti chi è già lì. Chi entra nella zona scende subito all'interno senza costi. Niente sorpassi. La zona sparisce alla fine del turno successivo."],
	]})
	P.append({"cap": "Box GP", "t": "Soste ai box in Grand Prix", "b": [
		["t", "Dopo l'evento, a partire dal primo giocatore, ognuno decide quali sue auto fermare. L'auto scende nella corsia box del suo settore, toglie i segnalini che vuole e arretra nella corsia box della somma dei loro tempi (Gomme 1, Sospensioni 1, Freni 5, Alettone 5, Cambio 10, Motore 10)."],
		["t", "[b]Cambio gomme[/b]: costa 2 caselle, ma è gratis se si spendono già 2 o più caselle per togliere usura. Non si possono montare gomme da bagnato con l'asciutto né morbide/dure col bagnato."],
		["t", "I segnalini Rischio non si tolgono ai box."],
		["col"],
		["h", "NPC ai box"],
		["t", "In basso su ogni carta Evento c'è un numero: tutti gli NPC in pista il cui numero finisce con quella cifra vanno ai box e arretrano di 5 caselle. «TUTTE» manda ai box tutti gli NPC, «NESSUNA» nessuno."],
		["h", "Uscita"],
		["t", "Con bandiera verde, al turno successivo l'auto ai box rientra quando viene attivata, con la velocità box della carta (vedi Spostamenti)."],
		["t", "Con doppia gialla o rossa le auto che si fermano non arretrano: ripartono in fondo al gruppo, nell'ordine in cui erano nella corsia box."],
	]})
	P.append({"cap": "Box TA", "t": "Soste ai box in Thunder Alley", "b": [
		["t", "Chi si ferma ai box toglie [b]tutti[/b] i segnalini temporanei: Gomme, Sospensioni blu, Carrozzeria grigia, Carburante. I permanenti restano."],
		["h", "Con bandiera verde"],
		["t", "L'auto scende nella banchina del suo settore e arretra di 5 caselle. Al turno successivo rientra con la velocità box della carta, in movimento Solitario."],
		["col"],
		["h", "Con bandiera gialla"],
		["t", "Il gruppo viene ricompattato per la ripartenza; le auto che si fermano non perdono caselle ma ripartono in fondo al gruppo, nell'ordine in cui erano sulla banchina."],
		["h", "Gomma esplosa"],
		["t", "L'auto colpita dall'evento «Gomma esplosa» deve fermarsi e arretrare di 10 caselle."],
	]})
	P.append({"cap": "Ripartenze", "t": "Ripartenze dopo le bandiere", "b": [
		["t", "[b]1.[/b] Il leader si mette nella corsia di ripartenza interna del settore in cui si trova."],
		["t", "[b]2.[/b] Le altre auto si mettono in ordine di gara, due per settore: la seconda accanto al leader all'esterno, la terza dietro al leader e così via. Le auto doppiate vanno in fondo, nel loro ordine. Nei tratti a una corsia le auto si mettono in fila."],
		["t", "[b]3.[/b] Nessuna auto è più doppiata."],
		["t", "[b]4.[/b] Si fanno le soste ai box; le auto che non si sono fermate avanzano a riempire i posti liberi."],
		["t", "[b]5.[/b] Le auto ferme ai box ripartono in fondo al gruppo, nell'ordine della corsia box."],
		["col"],
		["t", "In Grand Prix con la [b]doppia gialla[/b] e in Thunder Alley con la [b]gialla[/b] si fa la ripartenza lanciata; in Grand Prix con la [b]rossa[/b] si fa la stessa cosa e in più tutte le auto tolgono l'usura riparabile (non la Carrozzeria rossa)."],
		["t", "In Grand Prix le auto coinvolte nell'incidente che ha causato la ripartenza vanno in fondo al gruppo."],
		["t", "[b]Ultimo giro[/b]: se il leader ha superato la linea verde (8 caselle dal traguardo in GP), l'evento si risolve ma la ripartenza non si fa: si continua in verde. In Thunder Alley, se il leader è a 7 caselle o meno dal traguardo all'ultimo giro, il gruppo si schiera dietro la linea verde."],
	]})
	P.append({"cap": "Arrivo e punti", "t": "Fine della gara e punteggio", "b": [
		["t", "Vince la gara la prima auto che taglia il traguardo dopo aver completato tutti i giri. La gara finisce alla fine di quella fase delle azioni: non si pesca l'evento. Le auto che tagliano il traguardo prendono le posizioni in ordine di arrivo; le altre la prendono secondo l'ordine di gara."],
		["h", "Grand Prix"],
		["segn", "GP", [["1st_place_25", "1° 25"], ["2nd_place_18", "2° 18"], ["3rd_place_15", "3° 15"], ["4th_place_12", "4° 12"], ["5th_place_10", "5° 10"]]],
		["t", "Ai primi dieci: 25, 18, 15, 12, 10, 8, 6, 4, 2, 1 punti. Gli NPC possono prendere le posizioni ma i punti non vanno a nessuno. Le auto che non hanno fatto il cambio gomme obbligatorio sono squalificate. In caso di parità vince chi ha l'auto meglio piazzata."],
		["col"],
		["h", "Thunder Alley"],
		["segn", "TA", [["1st_place_46_points", "1° 46"], ["2nd_place_42_points", "2° 42"], ["3rd_place_41_points", "3° 41"]]],
		["t", "Ogni posizione vale punti: 46 al primo, 42 al secondo, 41 al terzo e poi uno in meno per ogni posizione. Ogni auto con almeno un segnalino Leader del turno prende 1 punto bonus; l'auto con più segnalini Leader del turno prende un altro punto (più giri in testa)."],
		["t", "Vince il giocatore con più punti sommando tutte le sue auto."],
	]})
	P.append({"cap": "Carte GP (1)", "t": "Le carte Corsa di Grand Prix", "b": [["catalogo", "GP", "corsa", 0, 10]]})
	P.append({"cap": "Carte GP (2)", "t": "Le carte Corsa di Grand Prix", "b": [["catalogo", "GP", "corsa", 10, 20]]})
	P.append({"cap": "Eventi GP (1)", "t": "Le carte Evento di Grand Prix", "b": [["catalogo", "GP", "eventi", 0, 12]]})
	P.append({"cap": "Eventi GP (2)", "t": "Le carte Evento di Grand Prix", "b": [["catalogo", "GP", "eventi", 12, 24]]})
	P.append({"cap": "Carte TA (1)", "t": "Le carte Corsa di Thunder Alley", "b": [["catalogo", "TA", "corsa", 0, 11]]})
	P.append({"cap": "Carte TA (2)", "t": "Le carte Corsa di Thunder Alley", "b": [["catalogo", "TA", "corsa", 11, 22]]})
	P.append({"cap": "Eventi TA", "t": "Le carte Evento di Thunder Alley", "b": [["catalogo", "TA", "eventi", 0, 19]]})
	P.append({"cap": "L'app", "t": "Come si gioca con l'app", "b": [
		["h", "Pista"],
		["t", "Trascina con un dito (o con il mouse) per spostare la pista. Pizzica con due dita o usa la rotellina per ingrandire. Ruota con due dita, che la pista segue nel loro verso; col mouse ruota tenendo premuto il tasto destro. «Centra» rimette tutta la pista nello schermo."],
		["h", "Mossa"],
		["t", "Tocca una carta e un'auto evidenziata in giallo (in qualsiasi ordine). Compaiono dei numeri: sono le caselle d'arrivo possibili. Passando su un numero vedi l'anteprima; toccandolo lo scegli, poi «Conferma». Se ci sono più modi per arrivare nella stessa casella, «Variante» li fa vedere tutti."],
		["h", "TV e telefoni"],
		["t", "Scegli «TV e telefoni»: la TV mostra un QR code; ogni giocatore lo inquadra col telefono, che diventa la sua mano di carte. La pista resta sulla TV. Gli ospiti con il gioco completo entrano con il codice di 4 lettere."],
		["col"],
		["h", "IA"],
		["t", "Ogni posto può essere guidato dalla IA (Facile, Media, Forte), anche tutti: la gara si guarda da sola. La IA valuta le mosse con i punti che porterebbero all'arrivo, l'usura e i Rischio, usa gli NPC per le carte con usura, va ai box quando l'usura rallenta e pensa al cambio gomme."],
		["h", "Fine gara"],
		["t", "A fine gara puoi rivedere tutta la gara di seguito e scaricare il LOG delle decisioni, utile per allenare la IA."],
		["h", "Differenze dal gioco da tavolo"],
		["t", "Le decisioni delle auto non attive sono automatiche come da regole. Nelle ripartenze le auto si schierano nelle due corsie più interne. Dell'espansione delle piste di Thunder Alley ci sono Fraley & Sons e gli ovali di Snug Harbor e Wellington; mancano Renay Heckman, i percorsi stradali di Snug Harbor e Wellington e la Crew Chief."],
	]})
	_pagine = P
	return P

# ---------------------------------------------------------------- disegno
static func disegna(p: Control, dim: Vector2, pag: int, vai: Callable, chiudi: Callable) -> void:
	var P := pagine()
	var iw := 260.0
	# indice
	UI.metti(p, UI.titolo("Regolamento", 34), Rect2(16, 10, iw, 46))
	var ih := minf(34.0, (dim.y - 140) / P.size())
	for i in P.size():
		var b := UI.bottone2(P[i]["cap"], func(): vai.call(i), iw - 16, int(ih * .52), i == pag)
		b.custom_minimum_size.y = ih - 4
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UI.metti(p, b, Rect2(12, 62 + i * ih, iw - 16, ih - 4))
	var x0 := iw + 20
	var w := dim.x - x0 - 20
	var pg: Dictionary = P[pag]
	UI.metti(p, UI.fascia(pg["t"].to_upper(), 30), Rect2(x0, 12, minf(w, 900), 48))
	var nr := UI.testo("%d / %d" % [pag + 1, P.size()], 22, UI.GRIGIO)
	UI.metti(p, nr, Rect2(dim.x - 120, 14, 100, 40))
	var area := Rect2(x0, 72, w, dim.y - 72 - 84)
	var blocchi: Array = pg["b"]
	if blocchi.size() == 1 and blocchi[0][0] == "catalogo":
		_catalogo(p, area, blocchi[0])
	else:
		var cols := [[], []]
		var c := 0
		for b in blocchi:
			if b[0] == "col":
				c = 1
				continue
			cols[c].append(b)
		var cw := (w - 30) / 2
		for k in 2:
			_colonna(p, Rect2(x0 + k * (cw + 30), area.position.y, cw, area.size.y), cols[k])
	var by := dim.y - 74
	var b1 := UI.bottone2("Precedente", func(): vai.call(pag - 1), 220, 24)
	b1.disabled = pag <= 0
	UI.metti(p, b1, Rect2(x0, by, 220, 58))
	var b2 := UI.bottone("Successiva", func(): vai.call(pag + 1), 220, 24)
	b2.disabled = pag >= P.size() - 1
	UI.metti(p, b2, Rect2(x0 + 236, by, 220, 58))
	UI.metti(p, UI.bottone2("Chiudi", chiudi, 200, 24), Rect2(dim.x - 220, by, 200, 58))

static func _altezza(b: Array, w: float, px: int) -> float:
	match b[0]:
		"h":
			return px * 1.7
		"t":
			UI.prepara()
			var t: String = b[1].replace("[b]", "").replace("[/b]", "")
			return UI.f_testo.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w * 0.93, px).y * 1.04 + px * 0.7
		"img":
			return float(b[2]) * px / 24.0 + 10
		"carte":
			return 300.0 * px / 24.0 + 10
		"segn":
			return 92.0 * px / 24.0
		"schema":
			return 150.0 * px / 24.0 + 8
	return 0.0

static func _colonna(p: Control, r: Rect2, blocchi: Array) -> void:
	var px := 28
	while px > 13:
		var tot := 0.0
		for b in blocchi:
			tot += _altezza(b, r.size.x, px)
		if tot <= r.size.y:
			break
		px -= 1
	var y := r.position.y
	for b in blocchi:
		var h := _altezza(b, r.size.x, px)
		match b[0]:
			"h":
				UI.metti(p, UI.testo(b[1].to_upper(), int(px * 1.15), UI.GIALLO, UI.f_forte), Rect2(r.position.x, y, r.size.x, h))
			"t":
				UI.metti(p, UI.ricco(b[1], r.size.x, px), Rect2(r.position.x, y, r.size.x, h))
			"img":
				UI.metti(p, UI.quadro(UI.tex(b[1]), Vector2(r.size.x, h - 10)), Rect2(r.position.x, y, r.size.x, h - 10))
			"carte":
				var ids: Array = b[3]
				var ch := h - 10
				var cw := ch * 450.0 / 630.0
				for i in ids.size():
					var t := UI.carta_tex(b[1], b[2], int(ids[i]))
					UI.metti(p, UI.quadro(t, Vector2(cw, ch)), Rect2(r.position.x + i * (cw + 14), y, cw, ch))
			"segn":
				var L: Array = b[2]
				var d := minf(64.0 * px / 24.0, r.size.x / L.size() - 8)
				for i in L.size():
					var cx := r.position.x + i * (r.size.x / L.size())
					var ww := r.size.x / L.size()
					UI.metti(p, UI.quadro(UI.segnalino(b[1], L[i][0]), Vector2(d, d)), Rect2(cx + (ww - d) / 2, y, d, d))
					var l := UI.testo(L[i][1], UI.px_per(L[i][1], UI.f_medio, int(px * .8), ww - 4), UI.BIANCO)
					l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					UI.metti(p, l, Rect2(cx, y + d + 2, ww, px))
			"schema":
				var s := Schema.new()
				s.tipo = b[1]
				UI.metti(p, s, Rect2(r.position.x, y, r.size.x, h - 8))
		y += h

## carte in griglia con nome, quantità e testo
static func _catalogo(p: Control, r: Rect2, b: Array) -> void:
	var gioco: String = b[1]
	var tipo: String = b[2]
	var tutte: Array = Dati.carte[("gp_" if gioco == "GP" else "ta_") + tipo]
	var per := {}
	var ordine := []
	for c in tutte:
		var n: String = c["nome"]
		if not per.has(n):
			per[n] = []
			ordine.append(n)
		per[n].append(c)
	var scelte: Array = ordine.slice(int(b[3]), int(b[4]))
	var n := scelte.size()
	var colonne := 6 if n > 10 else 5
	var righe := int(ceil(float(n) / colonne))
	var cellw := r.size.x / colonne
	var cellh := r.size.y / righe
	var ch := minf(cellh - 54, (cellw - 12) * 630.0 / 450.0)
	var cw := ch * 450.0 / 630.0
	for i in n:
		var c: Dictionary = per[scelte[i]][0]
		var x := r.position.x + (i % colonne) * cellw
		var y := r.position.y + (i / colonne) * cellh
		var t := UI.carta_tex(gioco, tipo, int(c["id"]))
		var q := TextureButton.new()
		q.texture_normal = t
		q.ignore_texture_size = true
		q.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		q.tooltip_text = str(c.get("testo", ""))
		q.focus_mode = Control.FOCUS_NONE
		q.pressed.connect(func(): _lente(p, t))
		UI.metti(p, q, Rect2(x + (cellw - cw) / 2, y, cw, ch))
		var nome := "%s  x%d" % [c["nome"], per[scelte[i]].size()]
		var l := UI.testo(nome, UI.px_per(nome, UI.f_forte, 20, cellw - 8), UI.BIANCO, UI.f_forte)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.metti(p, l, Rect2(x, y + ch + 2, cellw, 26))
		var sub := ""
		if tipo == "corsa":
			sub = "%s, velocità %d / box %d" % [Dati.MOVIMENTO.get(c.get("mov", "solo"), ""), int(c.get("vel", 0)), int(c.get("box", 0))]
		else:
			var bx := int(c.get("box", -9))
			sub = ("Box NPC: " + ("tutte" if bx == -1 else ("nessuna" if bx == -2 else str(bx)))) if gioco == "GP" else "Bandiera " + str(c.get("bandiera", ""))
		var s := UI.testo(sub, UI.px_per(sub, UI.f_testo, 16, cellw - 8), UI.GRIGIO, UI.f_testo)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.metti(p, s, Rect2(x, y + ch + 26, cellw, 22))

## carta ingrandita: si chiude toccando
static func _lente(p: Control, t: Texture2D) -> void:
	var v := ColorRect.new()
	v.color = Color(0, 0, 0, .88)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	UI.metti(p, v, Rect2(Vector2.ZERO, p.size))
	var h := p.size.y * .92
	var w := h * 450.0 / 630.0
	UI.metti(v, UI.quadro(t, Vector2(w, h)), Rect2((p.size.x - w) / 2, (p.size.y - h) / 2, w, h))
	v.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.pressed:
			v.queue_free())

## schemi disegnati: tre corsie, auto come rettangoli, frecce
class Schema extends Control:
	var tipo := ""
	func _draw() -> void:
		var W := size.x
		var H := size.y
		# due righe: prima e dopo
		var meta := W / 2 - 10
		_corsie(Rect2(0, 0, meta, H))
		_corsie(Rect2(meta + 20, 0, meta, H))
		draw_string(UI.f_forte, Vector2(4, 16), "PRIMA", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.GRIGIO)
		draw_string(UI.f_forte, Vector2(meta + 24, 16), "DOPO", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.GRIGIO)
		var prima := []
		var dopo := []
		# auto: [corsia, colonna, colore]  A = attiva (gialla), F = trascinata (blu), S = spinta (rossa), N = ferma (grigia)
		match tipo:
			"costi":
				prima = [[1, 1, "A"], [1, 2, "N"], [0, 3, "N"]]
				dopo = [[0, 2, "A"], [1, 4, "S"], [0, 3, "N"]]
			"solo":
				prima = [[1, 0, "N"], [1, 1, "A"], [1, 3, "N"]]
				dopo = [[1, 0, "N"], [1, 4, "A"], [1, 5, "S"]]
			"fila":
				prima = [[1, 0, "F"], [1, 1, "A"], [1, 3, "N"]]
				dopo = [[1, 3, "F"], [1, 4, "A"], [1, 5, "S"]]
			"insegui":
				prima = [[1, 0, "N"], [1, 1, "A"], [1, 3, "N"]]
				dopo = [[1, 0, "N"], [1, 4, "A"], [1, 5, "S"]]
			"testa":
				prima = [[1, 0, "F"], [1, 1, "A"], [0, 2, "N"]]
				dopo = [[2, 2, "F"], [2, 3, "A"], [0, 2, "N"]]
			"laterale":
				prima = [[1, 2, "A"], [2, 2, "N"]]
				dopo = [[2, 2, "A"], [2, 3, "S"]]
		var pa := Rect2(0, 0, meta, H)
		var pd := Rect2(meta + 20, 0, meta, H)
		for a in prima:
			_auto(pa, a)
		for a in dopo:
			_auto(pd, a)
	func _corsie(r: Rect2) -> void:
		var top := 24.0
		var ch := (r.size.y - top - 4) / 3
		var cw := r.size.x / 6
		draw_rect(Rect2(r.position.x, top, r.size.x, ch * 3), Color(0.18, 0.18, 0.2))
		for l in 3:
			for c in 6:
				draw_rect(Rect2(r.position.x + c * cw + 1, top + l * ch + 1, cw - 2, ch - 2), Color(0.32, 0.32, 0.35), false, 1.0)
	func _auto(r: Rect2, a: Array) -> void:
		var top := 24.0
		var ch := (r.size.y - top - 4) / 3
		var cw := r.size.x / 6
		var col: Color = {"A": UI.GIALLO, "F": Color(0.3, 0.55, 1.0), "S": UI.ROSSO, "N": Color(0.7, 0.7, 0.72)}[a[2]]
		var x: float = r.position.x + a[1] * cw + cw * 0.12
		var y: float = top + (2 - a[0]) * ch + ch * 0.2
		draw_rect(Rect2(x, y, cw * 0.76, ch * 0.6), col)
		draw_rect(Rect2(x + cw * 0.56, y + ch * 0.1, cw * 0.14, ch * 0.4), Color(0, 0, 0, 0.5))
