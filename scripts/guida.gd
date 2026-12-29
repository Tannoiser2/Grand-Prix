class_name Guida
extends RefCounted
## Tutorial a turni guidati: una gara breve di Grand Prix contro una IA facile.
## Le spiegazioni compaiono quando servono; nelle prime mosse il tutorial consiglia carta, auto e arrivo.

var visti := {}          # argomenti già spiegati
var attesa := false      # un messaggio aspetta "Avanti": intanto la gara si ferma
var messaggio := ""
var titolo := ""
var mosse_umane := 0
var consiglio := {}      # {c, a, sig, cella}
var _ia: IA

const INTRO := [
	["Benvenuto ai box!", "Questa è una gara breve di Grand Prix: un solo giro di Bucketeyo Park contro un pilota della IA. Ti spiego tutto mentre corri. Puoi spostare la pista trascinandola, ingrandirla con la rotellina o pizzicandola con due dita, e ruotarla con due dita (col mouse: tasto destro)."],
	["Le tue auto", "Le auto con l'alone rosso sono le tue due monoposto della scuderia. Quelle con il simbolo della stella sono i tuoi NPC di squadra: auto non giocanti che solo tu puoi attivare. Le altre sono NPC neutrali: le può attivare chiunque. A sinistra c'è l'ordine di gara, con l'usura di ogni auto."],
	["Come si vince", "Ogni turno tutte le auto vengono attivate una volta, giocando una carta Corsa. Vince chi porta le proprie auto più avanti all'arrivo: punti 25, 18, 15, 12, 10, 8, 6, 4, 2, 1 ai primi dieci. Gli NPC rubano posizioni ma non danno punti a nessuno."],
]

func inizia(mn) -> void:
	_ia = IA.new(mn.m)
	_mostra_intro(0, mn)

func _mostra_intro(i: int, mn) -> void:
	visti["intro%d" % i] = true
	titolo = INTRO[i][0]
	messaggio = INTRO[i][1]
	attesa = true
	mn._hud()

func blocca() -> bool:
	return attesa

func salta_eventi() -> bool:
	return false

func avanti(mn) -> void:
	attesa = false
	messaggio = ""
	for i in INTRO.size():
		if not visti.has("intro%d" % i):
			_mostra_intro(i, mn)
			return
	mn._hud()

func spiega(chiave: String, t: String, m: String, ferma := false) -> void:
	if visti.has(chiave):
		return
	visti[chiave] = true
	titolo = t
	messaggio = m
	attesa = ferma

## chiamata da main._hud quando decide l'umano
func mostra(mn) -> void:
	var q = mn.richiesta()
	if q != null and mn.chi_decide(int(q.get("g", 0))) == "io":
		match q["tipo"]:
			"gomme":
				spiega("gomme", "Le gomme", "Prima del via scegli le gomme di ogni auto. Le morbide, una volta per giro, ti fanno muovere ancora con la velocità box della carta (prendendo un segnalino Gomme). Le dure non danno bonus. Regola importante: durante la gara devi cambiare tipo di gomme almeno una volta ai box, altrimenti a fine gara l'auto è squalificata. Ti consiglio: morbide sulla prima auto, dure sulla seconda.")
			"azione":
				if mosse_umane == 0:
					spiega("carta", "La carta Corsa", "In basso ci sono le tue carte: sono i comandi. Il numero grande è la velocità in pista (caselle da percorrere), quello piccolo è la velocità per uscire dai box. L'icona dice il tipo di movimento: Solitario, In fila, Inseguimento o Di testa. Se il nome ha uno sfondo colorato, l'auto giocatore prende un segnalino Usura di quel tipo (gli NPC no!).")
				elif mosse_umane == 1:
					spiega("movimento", "Spingere e trascinare", "Avanzare costa sempre 1 casella anche se davanti c'è un'auto: la spingi avanti con te. Con il movimento In fila trascini anche le auto in coda dietro di te; con Di testa le tiri dietro; con Inseguimento spingi solo quelle davanti. Spostarsi di lato costa 1, spostare di lato un'altra auto costa 2 e dà un segnalino Rischio (in verde).")
				elif mosse_umane == 2:
					spiega("npc", "Usare gli NPC", "Non devi per forza muovere le tue auto: puoi giocare una carta su un NPC. È il trucco migliore per le carte che danno usura (gli NPC non la prendono) e per spingere avanti le tue auto o chiudere la strada agli avversari.")
				elif mosse_umane == 4:
					spiega("rischio", "Segnalini Rischio e usura", "I segnalini Rischio contano quando esce una carta Evento: l'auto che ne ha di più rischia l'incidente. Con 3 segnalini Usura l'auto perde 3 caselle di velocità, con 4 ne perde 4 e così via; con 6 è fuori gara. L'usura si toglie ai box.")
				_prepara_consiglio(mn, int(q["g"]))
			"box":
				spiega("box", "Soste ai box", "Dopo la carta Evento puoi fermare le tue auto ai box: ogni segnalino tolto fa arretrare l'auto nella corsia box (Gomme e Sospensioni 1 casella, Freni e Alettone 5, Cambio e Motore 10). Il cambio di gomme costa almeno 2 caselle. Ricorda il cambio obbligatorio prima del traguardo! Con le ripartenze (bandiera gialla o rossa) la sosta non costa caselle: si riparte in fondo al gruppo.")
			"scarto":
				spiega("scarto", "Fine del turno", "A fine turno puoi scartare le carte che non ti piacciono: poi peschi fino a riempire la mano. Tieni le carte veloci e quelle con effetti speciali (Aria pulita, Sorpasso, Staccata al limite).")
			"morbide":
				spiega("morbide", "Gomme morbide", "Hai le morbide: puoi muovere ancora l'auto con la velocità box della carta appena giocata. Conviene quando ti fa guadagnare posizioni; costa un segnalino Gomme.")
	elif mn.m.st.get("ultimo_evento") != null:
		spiega("evento", "Le carte Evento", "Finite le attivazioni si pesca una carta Evento: guasti, incidenti, cambi di meteo. Molti eventi colpiscono l'auto con più segnalini Rischio o con più usura di un tipo. Le bandiere gialle creano una zona di sicurezza (si corre in fila, niente sorpassi); doppia gialla e rossa fanno ripartire il gruppo compatto.")
	_disegna(mn)

func _prepara_consiglio(mn, g: int) -> void:
	consiglio = {}
	mn.tav.guida_cella = -1
	if mosse_umane >= 3:
		return
	var r := _ia.scegli_azione(g)
	if r.get("k", "") != "carta":
		return
	consiglio = r.duplicate()
	for e in mn.m.genera(int(r["a"]), int(r["c"])):
		if e["sig"] == r.get("sig", ""):
			consiglio["cella"] = e["dest"]
	mn.tav.guida_cella = int(consiglio.get("cella", -1))

func risposta(mn, q: Dictionary, r: Dictionary) -> void:
	if q["tipo"] == "azione":
		mosse_umane += 1
		consiglio = {}
		mn.tav.guida_cella = -1

func fine(mn) -> void:
	titolo = "Traguardo!"
	messaggio = "Hai finito il tutorial. Nel Regolamento illustrato trovi tutte le regole di Grand Prix e di Thunder Alley; dal menu puoi preparare una gara vera, con più giocatori, contro la IA o con la TV e i telefoni."
	attesa = false

func _disegna(mn) -> void:
	if messaggio == "" and consiglio.is_empty():
		return
	var W: float = mn._dim().x
	var w := minf(820.0, W - 760)
	var p := UI.pannello_ctrl(UI.VERDE)
	var testo := messaggio
	var tt := titolo
	if testo == "" and not consiglio.is_empty():
		var c: Dictionary = mn.m.carta_corsa(int(consiglio["c"]))
		tt = "Consiglio dei box"
		testo = "Prova a giocare «%s» su %s (movimento %s): la casella d'arrivo consigliata pulsa in giallo." % [c.get("nome", ""), mn.m.nome_auto(int(consiglio["a"])), Dati.MOVIMENTO.get(c.get("mov", "solo"), "")]
	var lab := UI.paragrafo(testo, w - 40, 22)
	var h := 70.0 + _alt(testo, w - 40, 22) + (66.0 if attesa else 16.0)
	UI.metti(mn.hud, p, Rect2((W - w) / 2 + 150, 128, w, h))
	UI.metti(p, UI.titolo(tt, 32, UI.BIANCO), Rect2(20, 8, w - 40, 44))
	UI.metti(p, lab, Rect2(20, 54, w - 40, h - 60))
	if attesa:
		UI.metti(p, UI.bottone("Avanti", func(): avanti(mn), 180, 24, UI.VERDE), Rect2(w - 200, h - 62, 180, 50))
	elif messaggio != "":
		UI.metti(p, UI.bottone2("Ho capito", func():
			messaggio = ""
			mn._hud(), 160, 20), Rect2(w - 176, 10, 160, 40))

func _alt(t: String, w: float, px: int) -> float:
	UI.prepara()
	var s := UI.f_testo.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, px)
	return s.y + 8
