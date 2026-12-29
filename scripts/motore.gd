class_name Motore
extends RefCounted
## Le regole di Grand Prix e di Thunder Alley (GMT Games, Jeff e Carla Horger).
## Tutto lo stato della partita sta nel dizionario `st`, che si salva e si manda in rete così com'è.
## Il motore non chiede mai niente direttamente: quando serve una scelta mette una richiesta in st.richiesta
## e aspetta rispondi(). Le richieste le soddisfano l'interfaccia (umano), l'IA o i telefoni.

signal cambiato
signal evento_ui(e: Dictionary)

var st: Dictionary = {}
var pista: Pista
var rng := RandomNumberGenerator.new()

const MAXNODI := 22000

# ---------------------------------------------------------------- preparazione
## cfg: {gioco, pista, giri, posti:[{nome, tipo, forza, squadra}], seme, meteo, opz:{}}
func nuova(cfg: Dictionary) -> void:
	Dati.carica()
	var gioco: String = cfg.get("gioco", "GP")
	pista = Pista.carica(cfg["pista"])
	rng.seed = int(cfg.get("seme", Time.get_ticks_usec()))
	st = {
		"v": 1, "gioco": gioco, "pista": cfg["pista"], "giri": int(cfg.get("giri", Dati.giri_per(cfg["pista"], gioco))),
		"turno": 0, "fase": "preparazione", "giocatori": [], "auto": [], "mazzo": [], "scarti": [],
		"ev_mazzo": [], "ev_scarti": [], "meteo": cfg.get("meteo", "asciutto"), "meteo_iniziale": cfg.get("meteo", "asciutto"),
		"primo": 0, "di_turno": 0, "zona": null, "pos_su": 1, "pos_giu": 0, "finita": false, "gara_conclusa": false,
		"log": [], "richiesta": null, "coda": [], "ultimo_evento": null, "pioggia": 0, "box_ord": 0,
		"ultima_mossa": null, "opz": cfg.get("opz", {}), "seme": rng.seed, "storia": [], "segmento": 0,
		"tutto_bagnato": cfg.get("meteo", "asciutto") == "bagnato", "pit_num": -9,
	}
	var posti: Array = []
	for p in cfg["posti"]:
		if p.get("tipo", "nessuno") != "nessuno":
			posti.append(p)
	var np := posti.size()
	for i in np:
		var p: Dictionary = posti[i]
		st["giocatori"].append({"nome": p.get("nome", "Giocatore %d" % (i + 1)), "tipo": p.get("tipo", "ia"),
			"forza": int(p.get("forza", 2)), "squadra": int(p.get("squadra", i)), "mano": [], "auto": [], "icona": "",
			"punti": 0, "id": p.get("id", "")})
	if gioco == "GP":
		_prepara_gp(np)
	else:
		_prepara_ta(np)
	# mazzi
	var cc: Array = Dati.carte["gp_corsa" if gioco == "GP" else "ta_corsa"]
	for c in cc:
		st["mazzo"].append(int(c["id"]))
	var ee: Array = Dati.carte["gp_eventi" if gioco == "GP" else "ta_eventi"]
	for e in ee:
		st["ev_mazzo"].append(int(e["id"]))
	_mescola(st["mazzo"])
	_mescola(st["ev_mazzo"])
	_griglia()
	st["primo"] = _proprietario(_ordine()[0]) if _proprietario(_ordine()[0]) >= 0 else 0
	if st["primo"] < 0:
		st["primo"] = 0
	_log("Gara a %s, %d giri. %s." % [pista.nome, st["giri"], "Pista asciutta" if st["meteo"] == "asciutto" else "Pista bagnata"])
	if gioco == "GP":
		st["fase"] = "gomme"
		st["coda"] = []
		for i in np:
			st["coda"].append({"tipo": "gomme", "g": i})
		_prossima()
	else:
		_inizia_turno()

func _nuova_auto(num: String, sq: int, tipo: String, icona := "") -> int:
	var id: int = st["auto"].size()
	st["auto"].append({"id": id, "num": num, "sq": sq, "tipo": tipo, "icona": icona, "cella": -1, "giri": -1,
		"att": false, "usura": {}, "rischio": 0, "gomme": "dure", "gomme_prima": "", "cambiate": false, "morbide_usate": false,
		"stato": "pista", "pos": 0, "dopp": false, "testa": 0, "box_ord": 0, "box_forzato": null, "testacoda": false,
		"ctrl": -1, "squalif": false, "uscita_ext": false})
	return id

func _prepara_gp(np: int) -> void:
	var tab: Array = Dati.TABELLA_GP.get(np, [0, 0, 3])
	var nsq: int = tab[0]
	var usate := {}
	for i in np:
		var g: Dictionary = st["giocatori"][i]
		var sq: Dictionary = Dati.SQUADRE_GP[g["squadra"] % Dati.SQUADRE_GP.size()]
		for num in sq["auto"]:
			var id := _nuova_auto(num, i, "G")
			st["auto"][id]["ctrl"] = i
			g["auto"].append(id)
		g["mano_max"] = tab[2]
		if nsq > 0:
			var ic: String = Dati.ICONE_ORDINE[i]
			g["icona"] = ic
			usate[ic] = true
			for k in nsq:
				var nid := _nuova_auto(Dati.NPC_GP[ic][k], -1, "NS", ic)
				st["auto"][nid]["ctrl"] = i
	# NPC neutrali: quelli rimasti, fino a 22 auto
	var resto: Array = []
	for ic in ["nessuno", "triangolo", "quadrato", "cerchio", "rombo", "stella"]:
		if usate.has(ic):
			continue
		for num in Dati.NPC_GP[ic]:
			resto.append([num, ic])
	var serve: int = 22 - st["auto"].size()
	for k in min(serve, resto.size()):
		_nuova_auto(resto[k][0], -1, "NN", resto[k][1])

func _prepara_ta(np: int) -> void:
	var quante: int = Dati.AUTO_TA.get(np, 3)
	if st["opz"].has("auto_ta"):
		quante = int(st["opz"]["auto_ta"])
	for i in np:
		var g: Dictionary = st["giocatori"][i]
		var sq: Dictionary = Dati.SQUADRE_TA[g["squadra"] % Dati.SQUADRE_TA.size()]
		for k in quante:
			var id := _nuova_auto(sq["auto"][k], i, "G")
			st["auto"][id]["ctrl"] = i
			g["auto"].append(id)
		g["mano_max"] = quante + 1

func _griglia() -> void:
	var ordine: Array = []
	var giocatori: Array = st["giocatori"]
	if st["gioco"] == "GP":
		# un'auto per squadra estratta a sorte, poi le seconde in ordine inverso dal posto 12, poi gli NPC
		var prime: Array = []
		for g in giocatori:
			prime.append(g["auto"][0])
		_mescola(prime)
		var posti := {}
		for k in prime.size():
			posti[k + 1] = prime[k]
		for k in prime.size():
			var a: int = prime[k]
			var sec: int = giocatori[st["auto"][a]["sq"]]["auto"][1]
			posti[12 - k] = sec
		var npc: Array = []
		for a in st["auto"]:
			if a["tipo"] != "G":
				npc.append(a["id"])
		_mescola(npc)
		if st["opz"].get("griglia_casuale", false):
			var tutte: Array = []
			for a in st["auto"]:
				tutte.append(a["id"])
			_mescola(tutte)
			posti = {}
			for k in tutte.size():
				posti[k + 1] = tutte[k]
			npc = []
		var k := 1
		for a in npc:
			while posti.has(k):
				k += 1
			posti[k] = a
		var maxk := 0
		for kk in posti:
			maxk = max(maxk, kk)
		for kk in range(1, maxk + 1):
			if posti.has(kk):
				ordine.append(posti[kk])
	else:
		# Thunder Alley: barra squadre della prima carta, avanti e indietro (a serpentina)
		var c: Dictionary = Dati.carta("TA", "corsa", int(st["mazzo"][0]))
		var barra: Array = c.get("barra", [])
		var sqs: Array = []
		for t in barra:
			for i in giocatori.size():
				if Dati.SQUADRE_TA[giocatori[i]["squadra"]]["id"] == t:
					sqs.append(i)
		var giro := 0
		var restanti := {}
		for i in giocatori.size():
			restanti[i] = giocatori[i]["auto"].duplicate()
		while true:
			var any := false
			var seq: Array = sqs if giro % 2 == 0 else sqs.duplicate()
			if giro % 2 == 1:
				seq.reverse()
			for i in seq:
				if restanti[i].size() > 0:
					ordine.append(restanti[i].pop_front())
					any = true
			giro += 1
			if not any:
				break
	for k in ordine.size():
		var a: Dictionary = st["auto"][ordine[k]]
		a["cella"] = pista.griglia_cella(k + 1)
		a["giri"] = -1
	# controllo: nessuna casella doppia
	var viste := {}
	for a in st["auto"]:
		if viste.has(a["cella"]):
			# trova una casella libera dietro
			var s: int = pista.s_of(a["cella"])
			for d in range(1, pista.n):
				var ok := false
				for c in pista.corsie_pista(posmod(s - d, pista.n)):
					if not viste.has(c):
						a["cella"] = c
						ok = true
						break
				if ok:
					break
		viste[a["cella"]] = true

func _mescola(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t

func _log(t: String) -> void:
	st["log"].append(t)
	if st["log"].size() > 400:
		st["log"].pop_front()

# ---------------------------------------------------------------- aiuti
func auto(id: int) -> Dictionary:
	return st["auto"][id]

func in_gara(a: Dictionary) -> bool:
	return a["stato"] in ["pista", "box", "fuori_pista"]

func sulla_pista(a: Dictionary) -> bool:
	return a["stato"] == "pista"

func _proprietario(id: int) -> int:
	if id < 0:
		return -1
	return int(st["auto"][id]["ctrl"])

func nome_auto(id: int) -> String:
	return "#" + str(st["auto"][id]["num"])

func occupazione() -> PackedInt32Array:
	var occ := PackedInt32Array()
	occ.resize(pista.caselle.size())
	occ.fill(-1)
	for a in st["auto"]:
		if a["stato"] == "pista" and a["cella"] >= 0 and not pista.pit(a["cella"]):
			occ[a["cella"]] = a["id"]
	return occ

## ordine di gara: più giri, più vicino al traguardo, dall'interno all'esterno; i box dietro
func _ordine() -> Array:
	var lista: Array = []
	for a in st["auto"]:
		if in_gara(a):
			lista.append(a)
	var n := pista.n
	lista.sort_custom(func(x, y):
		var px: int = int(x["giri"]) * n + pista.s_of(x["cella"])
		var py: int = int(y["giri"]) * n + pista.s_of(y["cella"])
		if px != py:
			return px > py
		var bx := 1 if (x["stato"] != "pista" or pista.pit(x["cella"])) else 0
		var by := 1 if (y["stato"] != "pista" or pista.pit(y["cella"])) else 0
		if bx != by:
			return bx < by
		if bx == 1:
			return int(x["box_ord"]) < int(y["box_ord"])
		return pista.l_of(x["cella"]) < pista.l_of(y["cella"]))
	var ids: Array = []
	for a in lista:
		ids.append(a["id"])
	return ids

func ordine() -> Array:
	return _ordine()

func leader() -> int:
	var o := _ordine()
	return o[0] if o.size() > 0 else -1

func progresso(id: int) -> int:
	var a := auto(id)
	return int(a["giri"]) * pista.n + pista.s_of(a["cella"])

func giro_attuale() -> int:
	var l := leader()
	if l < 0:
		return st["giri"]
	return clampi(int(auto(l)["giri"]) + 1, 1, st["giri"])

func n_usure(a: Dictionary) -> int:
	var t := 0
	for k in a["usura"]:
		if k != "rischio":
			t += int(a["usura"][k])
	return t

func penalita(a: Dictionary) -> int:
	var u := n_usure(a)
	return u if u >= 3 else 0

func aggiungi_usura(id: int, tipo: String, q := 1) -> void:
	var a := auto(id)
	if tipo == "rischio":
		if st["gioco"] == "GP" and a["tipo"] != "G":
			return
		a["rischio"] = int(a["rischio"]) + q
		return
	if st["gioco"] == "GP" and a["tipo"] != "G":
		return
	a["usura"][tipo] = int(a["usura"].get(tipo, 0)) + q
	if int(a["usura"][tipo]) <= 0:
		a["usura"].erase(tipo)


func carta_corsa(cid: int) -> Dictionary:
	return Dati.carta(st["gioco"], "corsa", cid)

func carta_evento(eid: int) -> Dictionary:
	return Dati.carta(st["gioco"], "eventi", eid)

func adiacenti(id: int) -> Array:
	var a := auto(id)
	var occ := occupazione()
	var out := []
	var c: int = a["cella"]
	if c < 0 or a["stato"] != "pista":
		return out
	var cand := []
	for d in [-1, 1]:
		var t := pista.laterale(c, d)
		if t >= 0 and not pista.pit(t):
			cand.append(t)
	for t in pista.avanti(c):
		cand.append(t)
	for t in pista.indietro[c]:
		cand.append(t)
	for t in cand:
		if occ[t] >= 0 and occ[t] != id and not out.has(occ[t]):
			out.append(occ[t])
	return out

# ---------------------------------------------------------------- turno
func _inizia_turno() -> void:
	st["turno"] = int(st["turno"]) + 1
	for a in st["auto"]:
		a["att"] = false
	# riempire le mani, a partire dal primo giocatore
	var np: int = st["giocatori"].size()
	for k in np:
		var i: int = (int(st["primo"]) + k) % np
		var g: Dictionary = st["giocatori"][i]
		while g["mano"].size() < int(g["mano_max"]):
			var c := _pesca()
			if c < 0:
				break
			g["mano"].append(c)
	st["fase"] = "azioni"
	st["di_turno"] = st["primo"]
	_log("— Turno %d — giro %d di %d" % [st["turno"], giro_attuale(), st["giri"]])
	evento_ui.emit({"t": "turno", "n": st["turno"]})
	_prossimo_segmento(true)

func _pesca() -> int:
	if st["mazzo"].is_empty():
		if st["scarti"].is_empty():
			return -1
		st["mazzo"] = st["scarti"]
		st["scarti"] = []
		_mescola(st["mazzo"])
		_log("Il mazzo Corsa è finito: si rimescolano gli scarti.")
	return int(st["mazzo"].pop_back())

## auto che un giocatore può attivare in questo momento
func attivabili(g: int) -> Array:
	var out := []
	for a in st["auto"]:
		if a["att"]:
			continue
		if not in_gara(a):
			continue
		if a["tipo"] == "G" and a["ctrl"] == g:
			out.append(a["id"])
		elif st["gioco"] == "GP" and a["tipo"] == "NS" and a["ctrl"] == g:
			out.append(a["id"])
		elif st["gioco"] == "GP" and a["tipo"] == "NN":
			out.append(a["id"])
	return out

## le azioni possibili per un giocatore: [{k:"carta", c, a}, {k:"passa", a}, {k:"elimina", a}, {k:"ritira", a}]
func azioni(g: int) -> Array:
	var out := []
	var gg: Dictionary = st["giocatori"][g]
	var att := attivabili(g)
	for a in att:
		var au := auto(a)
		if au["tipo"] == "G" and n_usure(au) >= 6:
			out.append({"k": "elimina", "a": a})
			continue
		for c in gg["mano"]:
			out.append({"k": "carta", "c": c, "a": a})
		if au["tipo"] == "G":
			out.append({"k": "ritira", "a": a})
	# passare: attivare un'auto della propria squadra già fuori gara
	for a in gg["auto"]:
		var au := auto(a)
		if not au["att"] and not in_gara(au):
			out.append({"k": "passa", "a": a})
			break
	return out

## un giocatore deve agire se ha almeno un'azione (ritirarsi non conta come obbligo se ha carte)
func puo_agire(g: int) -> bool:
	for x in azioni(g):
		if x["k"] != "ritira":
			return true
	return false

func _prossimo_segmento(primo_giro := false) -> void:
	if st["fase"] != "azioni":
		return
	var np: int = st["giocatori"].size()
	var start: int = st["di_turno"] if primo_giro else (int(st["di_turno"]) + 1) % np
	for k in np:
		var i: int = (start + k) % np
		if puo_agire(i):
			st["di_turno"] = i
			st["richiesta"] = {"tipo": "azione", "g": i}
			cambiato.emit()
			return
	_fine_fase_azioni()

## risposta a una richiesta
func rispondi(r: Dictionary) -> void:
	var q = st["richiesta"]
	if q == null:
		return
	st["richiesta"] = null
	match q["tipo"]:
		"azione":
			_esegui_azione(q["g"], r)
		"gomme":
			_esegui_gomme(q["g"], r)
		"morbide":
			_esegui_morbide(q, r)
		"squadra":
			_esegui_teamwork(q, r)
		"box":
			_esegui_box(q["g"], r)
		"scelta":
			_esegui_scelta(q, r)
		"scarto":
			_esegui_scarto(q["g"], r)
	_prossima()

func _prossima() -> void:
	# prima le richieste in coda, poi il flusso del turno
	if st["richiesta"] != null:
		cambiato.emit()
		return
	if st["coda"].size() > 0:
		var q: Dictionary = st["coda"].pop_front()
		if q.get("tipo", "") == "_continua":
			call(q["f"])
			return
		st["richiesta"] = q
		cambiato.emit()
		return
	match st["fase"]:
		"gomme":
			st["fase"] = "x"
			_log("Gomme scelte: si parte!")
			_inizia_turno()
		"azioni":
			_prossimo_segmento()
		_:
			cambiato.emit()

# ---------------------------------------------------------------- azioni
func _esegui_azione(g: int, r: Dictionary) -> void:
	st["segmento"] = int(st["segmento"]) + 1
	var k: String = r.get("k", "")
	var aid: int = int(r.get("a", -1))
	var au := auto(aid) if aid >= 0 else {}
	match k:
		"passa":
			au["att"] = true
			_log("%s passa." % st["giocatori"][g]["nome"])
		"elimina":
			au["att"] = true
			_togli_auto(aid, "ritirata")
			_log("%s ha troppa usura: si ritira." % nome_auto(aid))
		"ritira":
			au["att"] = true
			_togli_auto(aid, "ritirata")
			_log("%s ritira %s." % [st["giocatori"][g]["nome"], nome_auto(aid)])
		"carta":
			var cid: int = int(r["c"])
			var gg: Dictionary = st["giocatori"][g]
			gg["mano"].erase(cid)
			st["scarti"].append(cid)
			var esiti: Array = genera(aid, cid)
			var e: Dictionary
			var idx: int = int(r.get("e", 0))
			if esiti.is_empty():
				e = {}
			else:
				e = esiti[clampi(idx, 0, esiti.size() - 1)]
				if r.has("sig"):
					for x in esiti:
						if x["sig"] == r["sig"]:
							e = x
							break
			var card := carta_corsa(cid)
			var uscita: bool = au["stato"] != "pista"
			_applica(aid, card, e, uscita)
			# dopo la mossa: gomme morbide (GP) e gioco di squadra (TA)
			if st["gioco"] == "GP" and au["tipo"] == "G" and au["gomme"] == "morbide" and not au["morbide_usate"] and not uscita and au["stato"] == "pista":
				st["coda"].push_front({"tipo": "morbide", "g": g, "a": aid, "c": cid})
			if st["gioco"] == "TA" and card.get("spec", "") == "team" and not uscita:
				var altre := []
				for b in st["giocatori"][g]["auto"]:
					if b != aid and auto(b)["stato"] == "pista":
						altre.append(b)
				if altre.size() > 0:
					st["coda"].push_front({"tipo": "squadra", "g": g, "a": aid, "altre": altre})
	_dopo_segmento()

func _dopo_segmento() -> void:
	# le auto arrivate escono dalla pista alla fine del segmento
	for a in st["auto"]:
		if a["stato"] == "arrivo":
			a["stato"] = "finita"
	cambiato.emit()

func _esegui_morbide(q: Dictionary, r: Dictionary) -> void:
	if not r.get("usa", false):
		return
	var aid: int = q["a"]
	var a := auto(aid)
	a["morbide_usate"] = true
	var card := carta_corsa(q["c"])
	var esiti := genera(aid, q["c"], "morbide")
	if esiti.is_empty():
		return
	var e: Dictionary = esiti[clampi(int(r.get("e", 0)), 0, esiti.size() - 1)]
	if r.has("sig"):
		for x in esiti:
			if x["sig"] == r["sig"]:
				e = x
	_sposta_esito(e)
	aggiungi_usura(aid, "gomme")
	_log("%s sfrutta le gomme morbide: +%d e un segnalino Gomme." % [nome_auto(aid), int(card["box"])])
	_controlla_doppiati()
	evento_ui.emit({"t": "mossa", "e": e, "a": aid})
	_dopo_segmento()

func _esegui_teamwork(q: Dictionary, r: Dictionary) -> void:
	var b: int = int(r.get("b", -1))
	if b < 0:
		return
	var esiti := genera(b, -1, "squadra")
	if esiti.is_empty():
		return
	var e: Dictionary = esiti[clampi(int(r.get("e", 0)), 0, esiti.size() - 1)]
	if r.has("sig"):
		for x in esiti:
			if x["sig"] == r["sig"]:
				e = x
	_sposta_esito(e)
	_log("Gioco di squadra: anche %s avanza di 3." % nome_auto(b))
	_controlla_doppiati()
	evento_ui.emit({"t": "mossa", "e": e, "a": b})
	_dopo_segmento()

func _applica(aid: int, card: Dictionary, e: Dictionary, uscita: bool) -> void:
	var a := auto(aid)
	a["att"] = true
	var prima: int = a["cella"]
	if not e.is_empty():
		_sposta_esito(e)
	if uscita:
		a["stato"] = "pista"
		a["testacoda"] = false
		a["uscita_ext"] = false
		_log("%s esce dai box con %s (%d)." % [nome_auto(aid), card.get("nome", ""), int(card.get("box", 0))])
	else:
		var cc: int = int(e.get("cc", 0))
		if cc > 0:
			aggiungi_usura(aid, "rischio", cc)
		for u in card.get("usura", []):
			aggiungi_usura(aid, u, 1)
		_log("%s gioca %s su %s%s." % [st["giocatori"][a["ctrl"]]["nome"] if a["ctrl"] >= 0 else "", card.get("nome", ""), nome_auto(aid),
			("" if e.get("spinte", 0) == 0 else " e muove con sé %d auto" % int(e["spinte"]))])
	st["ultima_mossa"] = {"a": aid, "da": prima, "a_cella": a["cella"]}
	_controlla_doppiati()
	evento_ui.emit({"t": "mossa", "e": e, "a": aid, "carta": card.get("id", -1)})

func _sposta_esito(e: Dictionary) -> void:
	var pos: PackedInt32Array = e["pos"]
	var dg: PackedInt32Array = e["giri"]
	for i in pos.size():
		var a: Dictionary = st["auto"][i]
		if pos[i] < 0:
			continue
		if a["cella"] != pos[i]:
			a["cella"] = pos[i]
		if dg[i] != 0:
			a["giri"] = int(a["giri"]) + dg[i]
			if dg[i] > 0:
				_passa_traguardo(i)

func _passa_traguardo(id: int) -> void:
	var a := auto(id)
	if not in_gara(a):
		return
	if int(a["giri"]) >= int(st["giri"]) or st["gara_conclusa"]:
		if not st["gara_conclusa"]:
			st["gara_conclusa"] = true
			_log("Bandiera a scacchi! %s vince la gara." % nome_auto(id))
		a["stato"] = "arrivo"
		a["pos"] = st["pos_su"]
		st["pos_su"] = int(st["pos_su"]) + 1
		if int(a["pos"]) > 1:
			_log("%s taglia il traguardo: %d°." % [nome_auto(id), a["pos"]])
		evento_ui.emit({"t": "arrivo", "a": id, "pos": a["pos"]})

## un'auto lascia la gara (ritirata, doppiata, squalificata): prende la posizione più bassa rimasta
func _togli_auto(id: int, motivo: String) -> void:
	var a := auto(id)
	if not in_gara(a):
		return
	var rimaste := 0
	for b in st["auto"]:
		if in_gara(b):
			rimaste += 1
	a["stato"] = motivo
	a["pos"] = int(st["pos_su"]) + rimaste - 1
	evento_ui.emit({"t": "fuori", "a": id, "motivo": motivo})

func _controlla_doppiati() -> void:
	var l := leader()
	if l < 0:
		return
	var la := auto(l)
	var pl := progresso(l)
	for a in st["auto"]:
		if a["id"] == l or a["stato"] != "pista":
			continue
		if int(la["giri"]) > int(a["giri"]) and pista.s_of(la["cella"]) == pista.s_of(a["cella"]):
			if not a["dopp"]:
				a["dopp"] = true
				_log("%s è doppiata da %s." % [nome_auto(a["id"]), nome_auto(l)])
		elif a["dopp"] and progresso(a["id"]) > pl - pista.n:
			a["dopp"] = false

# ---------------------------------------------------------------- generatore delle mosse
## Tutte le posizioni finali possibili giocando la carta cid sull'auto aid.
## modo: "" normale, "morbide" (seconda mossa solitaria con la velocità box), "squadra" (3 PM in scia)
func genera(aid: int, cid: int, modo := "", maxnodi := MAXNODI) -> Array:
	var a := auto(aid)
	var card: Dictionary = carta_corsa(cid) if cid >= 0 else {}
	var mov: String = card.get("mov", "solo")
	var spec: String = card.get("spec", "")
	var mp: int = 0
	var uscita := 0
	if modo == "morbide":
		mp = int(card.get("box", 0))
		mov = "solo"
		spec = ""
	elif modo == "squadra":
		mp = 3
		mov = "scia"
		spec = ""
	elif a["stato"] == "box" or (a["stato"] == "pista" and pista.pit(a["cella"])):
		mp = int(card.get("box", 0))
		mov = "solo"
		spec = ""
		uscita = 1
	elif a["stato"] == "fuori_pista":
		mp = int(card.get("box", 0))
		mov = "solo"
		spec = ""
		uscita = 2
	else:
		mp = max(0, int(card.get("vel", 0)) - penalita(a))
	var n_auto: int = st["auto"].size()
	var pos := PackedInt32Array()
	pos.resize(n_auto)
	for b in st["auto"]:
		pos[b["id"]] = b["cella"] if (b["stato"] == "pista" or b["id"] == aid) else -1
	var occ := occupazione()
	if uscita > 0:
		occ[a["cella"]] = -1 if occ[a["cella"]] == aid else occ[a["cella"]]
	var s := {"pos": pos, "occ": occ, "giri": PackedInt32Array(), "m": mp, "treno": [], "legato": false,
		"seg": [], "diag": false, "vis": PackedByteArray(), "cc": 0, "passi": [], "uscita": uscita, "spinte": {}}
	s["giri"].resize(n_auto)
	s["vis"].resize(pista.caselle.size())
	if uscita == 0:
		s["vis"][a["cella"]] = 1
	# Movimento di testa: le auto in fila dietro all'inizio
	if mov == "testa" and uscita == 0:
		s["seg"] = _fila_dietro(s, aid)
	var ctx := {"aid": aid, "mov": mov, "spec": spec, "gp": st["gioco"] == "GP", "giocatore": a["tipo"] == "G" and uscita == 0 and modo == "",
		"out": {}, "nodi": 0, "memo": {}, "modo": modo, "vel": mp, "max": maxnodi}
	if mp <= 0:
		_registra(ctx, s)
	else:
		_cerca(ctx, s)
	var esiti: Array = ctx["out"].values()
	# effetti dopo il movimento
	var finali: Array = []
	for e in esiti:
		finali.append_array(_dopo_movimento(ctx, e))
	# niente doppioni
	var visti := {}
	var unici: Array = []
	for e in finali:
		if not visti.has(e["sig"]):
			visti[e["sig"]] = true
			unici.append(e)
	# ordina: prima chi arriva più avanti
	unici.sort_custom(func(x, y): return int(x["avanzo"]) > int(y["avanzo"]))
	return unici

func _fila_dietro(s: Dictionary, aid: int) -> Array:
	var out := []
	var c: int = s["pos"][aid]
	var occ: PackedInt32Array = s["occ"]
	while true:
		var dietro := -1
		for b in pista.indietro[c]:
			if not pista.pit(b) and occ[b] >= 0 and not out.has(occ[b]) and occ[b] != aid:
				dietro = occ[b]
				break
		if dietro < 0:
			break
		out.append(dietro)
		c = s["pos"][dietro]
	return out

func _copia(s: Dictionary) -> Dictionary:
	return {"pos": s["pos"].duplicate(), "occ": s["occ"].duplicate(), "giri": s["giri"].duplicate(), "m": s["m"],
		"treno": s["treno"].duplicate(), "legato": s["legato"], "seg": s["seg"].duplicate(), "diag": s["diag"],
		"vis": s["vis"].duplicate(), "cc": s["cc"], "passi": s["passi"].duplicate(), "uscita": s["uscita"], "spinte": s["spinte"].duplicate()}

func _metti(s: Dictionary, id: int, cella: int) -> void:
	var pos: PackedInt32Array = s["pos"]
	var occ: PackedInt32Array = s["occ"]
	var old: int = pos[id]
	if old >= 0 and occ[old] == id:
		occ[old] = -1
	pos[id] = cella
	if cella >= 0 and not pista.pit(cella):
		occ[cella] = id
	if old >= 0 and cella >= 0:
		var so := pista.s_of(old)
		var sn := pista.s_of(cella)
		var n := pista.n
		if so == n - 1 and sn == 0:
			s["giri"][id] += 1
		elif so == 0 and sn == n - 1:
			s["giri"][id] -= 1

## sposta un gruppo di auto insieme (prima libera tutte le caselle, poi le occupa)
func _metti_gruppo(s: Dictionary, ids: Array, celle: Array) -> void:
	var pos: PackedInt32Array = s["pos"]
	var occ: PackedInt32Array = s["occ"]
	var vecchie := []
	for id in ids:
		vecchie.append(pos[id])
		if pos[id] >= 0 and occ[pos[id]] == id:
			occ[pos[id]] = -1
	for k in ids.size():
		var id: int = ids[k]
		pos[id] = -1
	for k in ids.size():
		var id: int = ids[k]
		var old: int = vecchie[k]
		var c: int = celle[k]
		pos[id] = c
		if c >= 0 and not pista.pit(c):
			occ[c] = id
		if old >= 0 and c >= 0:
			var so := pista.s_of(old)
			var sn := pista.s_of(c)
			if so == pista.n - 1 and sn == 0:
				s["giri"][id] += 1
			elif so == 0 and sn == pista.n - 1:
				s["giri"][id] -= 1
		if id != -99:
			s["spinte"][id] = true

func _in_zona(sett: int) -> bool:
	var z = st["zona"]
	if z == null:
		return false
	var a: int = z["a"]
	var b: int = z["b"]
	var n := pista.n
	return posmod(sett - a, n) <= posmod(b - a, n)

## caselle davanti a una casella, tenendo conto della zona di sicurezza e dei vincoli della carta
func _davanti(ctx: Dictionary, c: int, attiva := true) -> Array:
	var av: Array = pista.avanti(c)
	var out: Array = []
	for t in av:
		if pista.pit(t) != pista.pit(c):
			continue
		var sn := pista.s_of(t)
		if _in_zona(sn) and not pista.pit(t):
			var t1 := pista.interna(sn)
			if not out.has(t1):
				out.append(t1)
		elif not out.has(t):
			out.append(t)
	if out.size() > 1 and attiva:
		var sp: String = ctx.get("spec", "")
		if sp == "inside":
			out.sort_custom(func(x, y): return pista.l_of(x) < pista.l_of(y))
			out = [out[0]]
		elif sp == "outside":
			out.sort_custom(func(x, y): return pista.l_of(x) > pista.l_of(y))
			out = [out[0]]
	return out

## per un'auto spinta (non attiva): la casella davanti nella stessa corsia o la più vicina
func _davanti_spinta(c: int) -> int:
	var opz := _davanti({}, c, false)
	if opz.is_empty():
		return -1
	var l := pista.l_of(c)
	var best: int = opz[0]
	for t in opz:
		if abs(pista.l_of(t) - l) < abs(pista.l_of(best) - l):
			best = t
	return best

func _dietro_spinta(c: int) -> int:
	var opz: Array = pista.indietro[c]
	var best := -1
	for t in opz:
		if pista.pit(t):
			continue
		if best < 0 or abs(pista.l_of(t) - pista.l_of(c)) < abs(pista.l_of(best) - pista.l_of(c)):
			best = t
	return best

## fa avanzare un "treno" di auto (davanti -> dietro) con la testa che va in `scelta`.
## Le auto che si trovano davanti si aggiungono al treno. Ritorna il nuovo treno o [] se impossibile.
func _treno_avanti(s: Dictionary, treno: Array, scelta: int) -> Array:
	var t := treno.duplicate()
	var occ: PackedInt32Array = s["occ"]
	var nxt := scelta
	var guard := 0
	while occ[nxt] >= 0 and not t.has(occ[nxt]):
		var g: int = occ[nxt]
		t.push_front(g)
		nxt = _davanti_spinta(s["pos"][g])
		guard += 1
		if nxt < 0 or guard > 60:
			return []
	if t.has(occ[nxt]) and occ[nxt] >= 0:
		return []
	var celle := []
	for k in t.size():
		if k == 0:
			celle.append(nxt)
		else:
			celle.append(s["pos"][t[k - 1]])
	_metti_gruppo(s, t, celle)
	return t

## spinge lateralmente l'auto o nella direzione dir; ritorna false se impossibile
func _spingi_lato(ctx: Dictionary, s: Dictionary, o: int, dir: int, prof := 0) -> bool:
	if prof > 12:
		return false
	var c: int = s["pos"][o]
	var t := pista.laterale(c, dir)
	var occ: PackedInt32Array = s["occ"]
	if t >= 0 and not pista.pit(t) and not _in_zona(pista.s_of(t)):
		if occ[t] >= 0:
			if not _spingi_lato(ctx, s, occ[t], dir, prof + 1):
				return false
		_metti(s, o, t)
		s["spinte"][o] = true
		return true
	# contro il muro o la corsia box
	if ctx["gp"]:
		var f := _davanti_spinta(c)
		if f < 0:
			return false
		var tr := _treno_avanti(s, [o], f)
		return tr.size() > 0
	else:
		return _spingi_indietro(s, o, prof)

func _spingi_indietro(s: Dictionary, o: int, prof := 0) -> bool:
	if prof > 30:
		return false
	var c: int = s["pos"][o]
	var t := _dietro_spinta(c)
	if t < 0:
		return false
	var occ: PackedInt32Array = s["occ"]
	if occ[t] >= 0:
		if not _spingi_indietro(s, occ[t], prof + 1):
			return false
	_metti(s, o, t)
	s["spinte"][o] = true
	return true

func _segui(s: Dictionary, vecchia: int) -> void:
	# le auto agganciate dietro (movimento di testa) occupano la casella lasciata da chi le precede
	var seg: Array = s["seg"]
	var libera := vecchia
	for f in seg:
		var c: int = s["pos"][f]
		if c < 0:
			continue
		if s["occ"][libera] >= 0 and s["occ"][libera] != f:
			break
		_metti(s, f, libera)
		libera = c

func _passo(s: Dictionary) -> void:
	s["passi"].append(s["pos"].duplicate())

func _chiave(s: Dictionary) -> String:
	return "%s|%d|%d|%d|%d|%d" % [s["pos"].hex_encode() if false else str(s["pos"]), s["m"], int(s["legato"]), int(s["diag"]), s["treno"].size(), s["uscita"]]

func _registra(ctx: Dictionary, s: Dictionary) -> void:
	var aid: int = ctx["aid"]
	var pos: PackedInt32Array = s["pos"]
	var sig := str(pos) + "/" + str(s["cc"]) + "/" + str(s["giri"])
	if ctx["out"].has(sig):
		return
	var spinte := 0
	for k in s["spinte"]:
		if k != aid:
			spinte += 1
	ctx["out"][sig] = {"pos": pos.duplicate(), "giri": s["giri"].duplicate(), "cc": s["cc"], "passi": s["passi"].duplicate(),
		"dest": pos[aid], "spinte": spinte, "sig": sig, "aid": aid}

func _cerca(ctx: Dictionary, s: Dictionary) -> void:
	if s["m"] <= 0:
		_registra(ctx, s)
		return
	var k := _chiave(s)
	if ctx["memo"].has(k):
		return
	ctx["memo"][k] = true
	ctx["nodi"] += 1
	if ctx["nodi"] > int(ctx["max"]):
		# troppe strade: da qui si va solo avanti, senza più cercare varianti
		_registra(ctx, _dritto(ctx, s))
		return
	var aid: int = ctx["aid"]
	var mov: String = ctx["mov"]
	var spec: String = ctx["spec"]
	var gp: bool = ctx["gp"]
	var c: int = s["pos"][aid]
	var occ: PackedInt32Array = s["occ"]
	var mosse := 0
	# uscita dai box o rientro da fuori pista: la prima mossa è laterale
	if s["uscita"] > 0:
		var t := -1
		var dir := 1
		if s["uscita"] == 1:
			t = pista.laterale(c, 1)
			if t < 0 or pista.pit(t):
				t = pista.interna(pista.s_of(c))
			dir = 1
		else:
			t = pista.esterna(pista.s_of(c))
			dir = -1
		if t < 0:
			_registra(ctx, s)
			return
		var s2 := _copia(s)
		var costo := 1
		if occ[t] >= 0:
			costo = 2
			if not _spingi_lato(ctx, s2, occ[t], dir):
				_registra(ctx, s)
				return
		if s2["m"] < costo:
			# non basta: entra comunque se è il primo passo (spende tutto)
			pass
		_metti(s2, aid, t)
		s2["m"] -= costo
		s2["uscita"] = 0
		s2["vis"][t] = 1
		_passo(s2)
		_cerca(ctx, s2)
		return
	var linea: bool = mov in ["linea", "scia", "insegui"]
	var lat_ok: bool = spec != "nolat" and not (linea and s["legato"]) and not _in_zona(pista.s_of(c))
	# 1) avanti
	for nx in _davanti(ctx, c):
		if s["vis"][nx]:
			continue
		if linea:
			if not s["legato"]:
				# alla prima mossa in avanti si agganciano le auto dietro (in fila / in scia)
				var dietro_opz: Array = [[]]
				if mov != "insegui":
					dietro_opz = _catene_dietro(s, aid)
				for dietro in dietro_opz:
					var s2 := _copia(s)
					var tr := _treno_avanti(s2, [aid] + dietro, nx)
					if tr.is_empty():
						continue
					s2["treno"] = tr
					s2["legato"] = tr.size() > 1
					s2["m"] -= 1
					s2["vis"][s2["pos"][aid]] = 1
					_passo(s2)
					_cerca(ctx, s2)
					mosse += 1
			else:
				var s2 := _copia(s)
				var testa: int = s2["treno"][0]
				# la scelta della corsia la fa sempre il giocatore attivo per tutto il treno
				var opz := _davanti(ctx, s2["pos"][testa]) if testa != aid else [nx]
				for nx2 in opz:
					var s3 := _copia(s2)
					var tr := _treno_avanti(s3, s3["treno"], nx2)
					if tr.is_empty():
						continue
					s3["treno"] = tr
					s3["m"] -= 1
					s3["vis"][s3["pos"][aid]] = 1
					_passo(s3)
					_cerca(ctx, s3)
					mosse += 1
				if testa != aid:
					break
		else:
			# solitario o di testa
			if occ[nx] < 0:
				var s2 := _copia(s)
				_metti(s2, aid, nx)
				_segui(s2, c)
				s2["m"] -= 1
				s2["vis"][nx] = 1
				_passo(s2)
				_cerca(ctx, s2)
				mosse += 1
			else:
				var costo := 1 if gp else 3
				if s["m"] >= costo:
					var s2 := _copia(s)
					var tr := _treno_avanti(s2, [aid], nx)
					if not tr.is_empty():
						_segui(s2, c)
						s2["m"] -= costo
						s2["vis"][s2["pos"][aid]] = 1
						_passo(s2)
						_cerca(ctx, s2)
						mosse += 1
				elif not gp:
					# Thunder Alley: con 1-2 PM contro un'auto si può fermare la mossa (urto a vuoto)
					var s2 := _copia(s)
					s2["m"] = 0
					_registra(ctx, s2)
					mosse += 1
				# scambio di posto (Sorpasso, Nel gruppo)
		if spec == "swap" and occ[nx] >= 0 and not _in_zona(pista.s_of(c)):
			var x: int = occ[nx]
			var s2 := _copia(s)
			_metti_gruppo(s2, [aid, x], [nx, c])
			s2["m"] -= 1
			s2["vis"][nx] = 1
			_passo(s2)
			_cerca(ctx, s2)
			mosse += 1
	# 2) di lato
	if lat_ok:
		for dir in [-1, 1]:
			if spec == "inside" and dir == 1:
				continue
			if spec == "outside" and dir == -1:
				continue
			var t := pista.laterale(c, dir)
			if t < 0 or pista.pit(t) or s["vis"][t]:
				continue
			var gratis: bool = spec == "weave"
			var s2 := _copia(s)
			var costo := 0 if gratis else 1
			if occ[t] >= 0:
				costo = 0 if gratis else 2
				if s2["m"] < max(costo, 1) and not gratis:
					continue
				if not _spingi_lato(ctx, s2, occ[t], dir):
					continue
				if ctx["giocatore"] and gp:
					s2["cc"] += 1
			elif s2["m"] < costo:
				continue
			_metti(s2, aid, t)
			_segui(s2, c)
			s2["m"] -= costo
			if gratis:
				s2["m"] -= 0
			s2["vis"][t] = 1
			_passo(s2)
			if gratis and costo == 0:
				# spostamenti gratuiti: limitati dal divieto di ripassare sulla stessa casella
				pass
			_cerca(ctx, s2)
			mosse += 1
	# 3) in diagonale (una volta)
	if spec == "diag" and not s["diag"] and not (linea and s["legato"]):
		for nx in _davanti(ctx, c):
			for dir in [-1, 1]:
				var d := pista.laterale(nx, dir)
				if d < 0 or pista.pit(d) or occ[d] >= 0 or s["vis"][d]:
					continue
				var s2 := _copia(s)
				_metti(s2, aid, d)
				_segui(s2, c)
				s2["m"] -= 1
				s2["diag"] = true
				s2["vis"][d] = 1
				_passo(s2)
				_cerca(ctx, s2)
				mosse += 1
	if mosse == 0:
		_registra(ctx, s)

## completa il movimento andando dritto (spingendo) fin dove si può
func _dritto(ctx: Dictionary, s: Dictionary) -> Dictionary:
	var s2 := _copia(s)
	var aid: int = ctx["aid"]
	var guard := 0
	while s2["m"] > 0 and guard < 40:
		guard += 1
		var c: int = s2["pos"][aid]
		var av := _davanti(ctx, c)
		if av.is_empty():
			break
		var nx: int = av[0]
		var costo := 1
		if s2["occ"][nx] >= 0 and not ctx["gp"] and not s2["treno"].has(s2["occ"][nx]):
			costo = 3
			if s2["m"] < 3:
				break
		var tr := _treno_avanti(s2, s2["treno"] if s2["treno"].size() > 0 else [aid], nx)
		if tr.is_empty():
			break
		s2["treno"] = tr
		s2["m"] -= costo
		_passo(s2)
	s2["m"] = 0
	return s2

## catene di auto in fila dietro all'auto attiva (se due corsie convergono si sceglie)
func _catene_dietro(s: Dictionary, aid: int) -> Array:
	var occ: PackedInt32Array = s["occ"]
	var res: Array = []
	var start: int = s["pos"][aid]
	var opz := []
	for b in pista.indietro[start]:
		if not pista.pit(b) and occ[b] >= 0:
			opz.append(occ[b])
	if opz.is_empty():
		return [[]]
	for o in opz:
		var catena := [o]
		var c: int = s["pos"][o]
		while true:
			var nxt := -1
			for b in pista.indietro[c]:
				if not pista.pit(b) and occ[b] >= 0 and not catena.has(occ[b]) and occ[b] != aid:
					nxt = occ[b]
					break
			if nxt < 0:
				break
			catena.append(nxt)
			c = s["pos"][nxt]
		res.append(catena)
	return res

## effetti del testo della carta dopo il movimento: sovra/sottosterzo, staccata, aria pulita
func _dopo_movimento(ctx: Dictionary, e: Dictionary) -> Array:
	var aid: int = ctx["aid"]
	var spec: String = ctx["spec"]
	var out: Array = []
	var base := e
	var pos: PackedInt32Array = e["pos"]
	if spec in ["over", "under"]:
		var s := _stato_da_esito(e)
		var c: int = s["pos"][aid]
		var t := pista.laterale(c, -1 if spec == "over" else 1)
		if t >= 0 and not pista.pit(t) and s["occ"][t] < 0:
			_metti(s, aid, t)
			_passo(s)
		base = _esito_da_stato(s, e)
	out.append(base)
	if spec == "late":
		var s := _stato_da_esito(base)
		var c: int = s["pos"][aid]
		for nx in _davanti({}, c, false):
			var x: int = s["occ"][nx]
			if x >= 0 and not _in_zona(pista.s_of(c)):
				var s2 := _copia(s)
				_metti_gruppo(s2, [aid, x], [nx, c])
				_passo(s2)
				out.append(_esito_da_stato(s2, base, " con staccata"))
	if spec == "clean":
		out.append_array(_aria_pulita(base))
	var res: Array = []
	for x in out:
		x["avanzo"] = _avanzo(x, aid)
		x["sig"] = str(x["pos"]) + "/" + str(x["cc"]) + "/" + str(x["giri"])
		res.append(x)
	return res

func _avanzo(e: Dictionary, aid: int) -> int:
	var a := auto(aid)
	var c: int = e["pos"][aid]
	if c < 0:
		return -999
	return (int(a["giri"]) + int(e["giri"][aid])) * pista.n + pista.s_of(c)

func _stato_da_esito(e: Dictionary) -> Dictionary:
	var pos: PackedInt32Array = e["pos"].duplicate()
	var occ := PackedInt32Array()
	occ.resize(pista.caselle.size())
	occ.fill(-1)
	for i in pos.size():
		if pos[i] >= 0 and not pista.pit(pos[i]) and (st["auto"][i]["stato"] == "pista" or i == e["aid"]):
			occ[pos[i]] = i
	return {"pos": pos, "occ": occ, "giri": e["giri"].duplicate(), "m": 0, "treno": [], "legato": false, "seg": [], "diag": false,
		"vis": PackedByteArray(), "cc": e["cc"], "passi": e["passi"].duplicate(), "uscita": 0, "spinte": {}}

func _esito_da_stato(s: Dictionary, base: Dictionary, nota := "") -> Dictionary:
	var aid: int = base["aid"]
	return {"pos": s["pos"].duplicate(), "giri": s["giri"].duplicate(), "cc": s["cc"], "passi": s["passi"].duplicate(),
		"dest": s["pos"][aid], "spinte": base.get("spinte", 0), "aid": aid, "nota": nota}

## Aria pulita: se l'auto è sola nel settore e non è in testa, può saltare in scia all'auto davanti
func _aria_pulita(e: Dictionary) -> Array:
	var aid: int = e["aid"]
	var s := _stato_da_esito(e)
	var c: int = s["pos"][aid]
	var sett := pista.s_of(c)
	var occ: PackedInt32Array = s["occ"]
	for x in pista.settori[sett]:
		if x != c and not pista.pit(x) and occ[x] >= 0:
			return []
	# è in testa? (fra le auto in pista, box esclusi)
	var mio: int = (int(auto(aid)["giri"]) + int(s["giri"][aid])) * pista.n + sett
	var davanti_qualcuno := false
	for b in st["auto"]:
		if b["id"] == aid or b["stato"] != "pista" or pista.pit(b["cella"]):
			continue
		var pb: int = (int(b["giri"]) + int(s["giri"][b["id"]])) * pista.n + pista.s_of(s["pos"][b["id"]])
		if pb > mio:
			davanti_qualcuno = true
			break
	if not davanti_qualcuno:
		return []
	# primo settore occupato davanti
	var out: Array = []
	for d in range(1, pista.n):
		var ss := posmod(sett + d, pista.n)
		var occupate := []
		for x in pista.settori[ss]:
			if not pista.pit(x) and occ[x] >= 0:
				occupate.append(x)
		if occupate.is_empty():
			continue
		if d == 1:
			return []
		var prev := posmod(ss - 1, pista.n)
		for x in pista.settori[prev]:
			if pista.pit(x) or occ[x] >= 0:
				continue
			var dietro_auto := false
			for t in pista.avanti(x):
				if occupate.has(t):
					dietro_auto = true
			if dietro_auto or st["gioco"] == "TA":
				var s2 := _copia(s)
				_metti(s2, aid, x)
				# i giri: se si salta il traguardo
				s2["giri"][aid] = int(s["giri"][aid]) + (1 if prev < sett else 0)
				_passo(s2)
				out.append(_esito_da_stato(s2, e, " con aria pulita"))
		break
	return out

# ---------------------------------------------------------------- fine della fase delle azioni
func _fine_fase_azioni() -> void:
	st["richiesta"] = null
	if st["gara_conclusa"]:
		_fine_gara()
		return
	if st["gioco"] == "TA":
		_segna_testa()
	st["fase"] = "evento"
	# la zona di sicurezza dura un turno
	if st["zona"] != null:
		st["zona"] = null
	_pesca_evento()

func _segna_testa() -> void:
	var l := leader()
	if l < 0:
		return
	var la := auto(l)
	for a in st["auto"]:
		if a["stato"] == "pista" and int(a["giri"]) == int(la["giri"]) and pista.s_of(a["cella"]) == pista.s_of(la["cella"]):
			a["testa"] = int(a["testa"]) + 1

func _pesca_evento() -> void:
	if st["ev_mazzo"].is_empty():
		st["ev_mazzo"] = st["ev_scarti"]
		st["ev_scarti"] = []
		_mescola(st["ev_mazzo"])
	var eid: int = int(st["ev_mazzo"].pop_back())
	st["ev_scarti"].append(eid)
	var ev := carta_evento(eid)
	st["ultimo_evento"] = eid
	_log("Evento: %s." % ev.get("nome", ""))
	evento_ui.emit({"t": "evento", "id": eid})
	st["box_npc"] = int(ev.get("box", -9)) if st["gioco"] == "GP" else -9
	st["ripartenza"] = ""
	st["coinvolte"] = []
	_risolvi_evento(ev)
	st["coda"].append({"tipo": "_continua", "f": "_dopo_evento"})
	_prossima()

func _dopo_evento() -> void:
	if st["finita"]:
		return
	if st["gara_conclusa"]:
		_fine_gara()
		return
	# ripartenza?
	var rip: String = st.get("ripartenza", "")
	if rip != "" and _ripartenza_annullata():
		_log("Ultimo giro e il leader è vicino al traguardo: niente ripartenza, si continua in verde.")
		rip = ""
	st["ripartenza"] = rip
	if rip == "":
		# soste ai box con bandiera verde
		_npc_ai_box()
		st["fase"] = "box"
		for k in st["giocatori"].size():
			var i: int = (int(st["primo"]) + k) % st["giocatori"].size()
			if _auto_per_box(i).size() > 0:
				st["coda"].append({"tipo": "box", "g": i, "rip": ""})
		st["coda"].append({"tipo": "_continua", "f": "_dopo_box"})
	else:
		_schiera_ripartenza()
		st["fase"] = "box"
		for k in st["giocatori"].size():
			var i: int = (int(st["primo"]) + k) % st["giocatori"].size()
			if _auto_per_box(i).size() > 0:
				st["coda"].append({"tipo": "box", "g": i, "rip": rip})
		st["coda"].append({"tipo": "_continua", "f": "_dopo_box_ripartenza"})
	_prossima()

func _ripartenza_annullata() -> bool:
	var l := leader()
	if l < 0:
		return false
	var a := auto(l)
	if int(a["giri"]) < int(st["giri"]) - 1:
		return false
	if st["gioco"] == "GP":
		return pista.al_traguardo(a["cella"]) <= 8
	return false

func _auto_per_box(g: int) -> Array:
	var out := []
	for id in st["giocatori"][g]["auto"]:
		var a := auto(id)
		if a["stato"] == "pista" and not pista.pit(a["cella"]):
			out.append(id)
	return out

# ---------------------------------------------------------------- box
## r: {auto:{id:{box:bool, togli:[tipi], gomme:"dure"/"morbide"/"bagnato"/""}}}
func _esegui_box(g: int, r: Dictionary) -> void:
	var q_rip: String = st.get("ripartenza", "")
	var dec: Dictionary = r.get("auto", {})
	for k in dec:
		var id := int(k)
		var d: Dictionary = dec[k]
		var a := auto(id)
		if a["ctrl"] != g or a["stato"] != "pista":
			continue
		var forz = a.get("box_forzato")
		if not d.get("box", false) and forz == null:
			continue
		_fai_box(id, d, q_rip)
	# soste obbligatorie non scelte
	for id in st["giocatori"][g]["auto"]:
		var a := auto(id)
		if a.get("box_forzato") != null and a["stato"] == "pista" and not pista.pit(a["cella"]):
			_fai_box(id, {"box": true, "togli": [], "gomme": ""}, q_rip)

func _fai_box(id: int, d: Dictionary, rip: String) -> void:
	var a := auto(id)
	var forz = a.get("box_forzato")
	var togli: Array = d.get("togli", [])
	var gomme: String = d.get("gomme", "")
	var dietro := 0
	var testo := ""
	if st["gioco"] == "GP":
		var durata := 0
		var doppio := false
		var no_lavori := false
		if forz != null:
			match forz["t"]:
				"guasto":
					togli = []
					for t in a["usura"]:
						if Dati.DURATA_GP.get(t, 0) > 0:
							togli.append(t)
					doppio = true
				"drive":
					togli = []
					no_lavori = true
				"stopgo":
					togli = []
					no_lavori = true
					dietro += 4
				"meteo":
					if gomme == "":
						gomme = "bagnato" if st["meteo"] == "bagnato" else "dure"
		if no_lavori:
			gomme = ""
		for t in togli:
			var dd: int = Dati.DURATA_GP.get(t, 0)
			if dd <= 0:
				continue
			durata += dd * int(a["usura"].get(t, 0))
			a["usura"].erase(t)
		if gomme != "" and gomme != a["gomme"]:
			if durata < 2:
				durata = 2
			# il cambio gomme vale per l'obbligo se non è un passaggio al bagnato con pista asciutta
			if not (gomme == "bagnato" and st["meteo"] == "asciutto"):
				if a["gomme_prima"] == "":
					a["gomme_prima"] = a["gomme"]
				a["cambiate"] = true
			a["gomme"] = gomme
			a["morbide_usate"] = false
		if doppio:
			durata *= 2
		dietro += durata
		testo = "toglie usura per %d caselle" % dietro if dietro > 0 else "senza lavori"
	else:
		for t in Dati.TEMP_TA:
			a["usura"].erase(t)
		if rip == "" and forz == null:
			dietro = 5
		elif forz != null and forz["t"] == "gomma":
			dietro = 10
		testo = "toglie l'usura temporanea"
	a["box_forzato"] = null
	if rip != "":
		# box con bandiera gialla / rossa: si riparte in fondo
		a["box_rip"] = true
		_log("%s va ai box (%s) e ripartirà in fondo." % [nome_auto(id), testo])
		return
	if a.get("testacoda", false):
		dietro = 0
	var c: int = a["cella"]
	var b := pista.box_vicino(pista.s_of(c))
	if b < 0:
		return
	st["box_ord"] = int(st["box_ord"]) + 1
	a["box_ord"] = st["box_ord"]
	var giri_d := 0
	if pista.s_of(b) > pista.s_of(c):
		giri_d -= 1
	var cur := b
	for k in dietro:
		var p := pista.box_ind[cur]
		if p < 0:
			p = pista.box_vicino(posmod(pista.s_of(cur) - 1, pista.n))
		if pista.s_of(cur) == 0 and pista.s_of(p) == pista.n - 1:
			giri_d -= 1
		cur = p
	a["cella"] = cur
	a["giri"] = int(a["giri"]) + giri_d
	a["stato"] = "box"
	a["dopp"] = false
	_log("%s si ferma ai box: %s." % [nome_auto(id), testo])

func _npc_ai_box() -> void:
	if st["gioco"] != "GP":
		return
	var num: int = int(st.get("box_npc", -9))
	if num == -9 or num == -2:
		return
	for a in st["auto"]:
		if a["tipo"] == "G" or a["stato"] != "pista" or pista.pit(a["cella"]):
			continue
		var cifra := int(str(a["num"]).right(1))
		if num == -1 or cifra == num:
			_box_npc(a["id"], 5)

func _box_npc(id: int, dietro: int) -> void:
	var a := auto(id)
	var c: int = a["cella"]
	var b := pista.box_vicino(pista.s_of(c))
	if b < 0:
		return
	st["box_ord"] = int(st["box_ord"]) + 1
	a["box_ord"] = st["box_ord"]
	var giri_d := 0
	if pista.s_of(b) > pista.s_of(c):
		giri_d -= 1
	var cur := b
	for k in dietro:
		var p := pista.box_ind[cur]
		if p < 0:
			p = pista.box_vicino(posmod(pista.s_of(cur) - 1, pista.n))
		if pista.s_of(cur) == 0 and pista.s_of(p) == pista.n - 1:
			giri_d -= 1
		cur = p
	a["cella"] = cur
	a["giri"] = int(a["giri"]) + giri_d
	a["stato"] = "box"
	a["dopp"] = false
	_log("L'NPC %s va ai box (%d caselle)." % [nome_auto(id), dietro])

func _dopo_box() -> void:
	_fine_turno_resto()

func _fine_turno_resto() -> void:
	# primo giocatore: chi ha l'auto in testa (o la più avanzata)
	for id in _ordine():
		var o := _proprietario(id)
		if o >= 0:
			st["primo"] = o
			break
	# via le auto doppiate
	var dopp := []
	for id in _ordine():
		if auto(id)["dopp"] and auto(id)["stato"] == "pista":
			dopp.append(id)
	dopp.reverse()
	for id in dopp:
		_togli_auto(id, "doppiata")
		_log("%s, doppiata, esce dalla gara." % nome_auto(id))
	# fine gara per pioggia o per mancanza di auto
	var restano := 0
	for a in st["auto"]:
		if in_gara(a):
			restano += 1
	if restano == 0 or st["finita"]:
		_fine_gara()
		return
	st["fase"] = "scarto"
	for k in st["giocatori"].size():
		var i: int = (int(st["primo"]) + k) % st["giocatori"].size()
		if st["giocatori"][i]["mano"].size() > 0:
			st["coda"].append({"tipo": "scarto", "g": i})
	st["coda"].append({"tipo": "_continua", "f": "_nuovo_turno"})
	_prossima()

func _nuovo_turno() -> void:
	_inizia_turno()

func _esegui_scarto(g: int, r: Dictionary) -> void:
	var mano: Array = st["giocatori"][g]["mano"]
	for c in r.get("carte", []):
		if mano.has(int(c)):
			mano.erase(int(c))
			st["scarti"].append(int(c))

func _esegui_gomme(g: int, r: Dictionary) -> void:
	var sc: Dictionary = r.get("gomme", {})
	for id in st["giocatori"][g]["auto"]:
		var t: String = sc.get(str(id), "dure")
		if st["meteo"] == "asciutto" and t == "bagnato":
			t = "dure"
		if st["meteo"] == "bagnato":
			t = "bagnato"
		auto(id)["gomme"] = t

# ---------------------------------------------------------------- ripartenze
func _schiera_ripartenza() -> void:
	var rip: String = st["ripartenza"]
	var ord := _ordine()
	var normali := []
	var doppiate := []
	var coinvolte: Array = st.get("coinvolte", [])
	var fondo := []
	for id in ord:
		var a := auto(id)
		if coinvolte.has(id):
			fondo.append(id)
		elif a["dopp"]:
			doppiate.append(id)
		else:
			normali.append(id)
	st["fila"] = normali + fondo + doppiate
	st["fila_dopp"] = doppiate.duplicate()
	for id in st["fila"]:
		auto(id)["dopp"] = false
		auto(id)["box_rip"] = false
	if rip == "rossa":
		for a in st["auto"]:
			if in_gara(a):
				for t in a["usura"].keys():
					if st["gioco"] == "GP":
						if t != "carrozzeria":
							a["usura"].erase(t)
		_log("Bandiera rossa: le auto tolgono tutta l'usura riparabile.")
	_log("Bandiera %s: le auto si rischierano per la ripartenza." % ("rossa" if rip == "rossa" else "gialla"))

func _dopo_box_ripartenza() -> void:
	var fila: Array = st.get("fila", [])
	var in_pista := []
	var dai_box := []
	for id in fila:
		var a := auto(id)
		if not in_gara(a):
			continue
		if a.get("box_rip", false):
			dai_box.append(id)
		else:
			in_pista.append(id)
	var tutte: Array = in_pista + dai_box
	if tutte.is_empty():
		_fine_turno_resto()
		return
	var l := auto(tutte[0])
	var s0: int = pista.s_of(l["cella"]) if not pista.pit(l["cella"]) else pista.s_of(l["cella"])
	var giri_l: int = int(l["giri"])
	if st["gioco"] == "TA" and giri_l >= int(st["giri"]) - 1 and s0 > pista.n - 8:
		s0 = pista.n - 8
	# due a due nelle corsie di ripartenza (le due più interne)
	var k := 0
	var sett := s0
	var giri_cur := giri_l
	var usate := {}
	var idx := 0
	while idx < tutte.size():
		var cs := pista.corsie_pista(posmod(sett, pista.n))
		var posti := cs.slice(0, 2)
		for c in posti:
			if idx >= tutte.size():
				break
			var id: int = tutte[idx]
			var a := auto(id)
			var era_doppiata: bool = st.get("fila_dopp", []).has(id)
			a["cella"] = c
			a["stato"] = "pista"
			a["giri"] = giri_cur if not era_doppiata else giri_cur - 1
			idx += 1
		sett -= 1
		if sett < 0:
			sett += pista.n
			giri_cur -= 1
		k += 1
		if k > pista.n * 2:
			break
	_controlla_doppiati()
	for a in st["auto"]:
		a["dopp"] = false
	st["fila"] = []
	_fine_turno_resto()

# ---------------------------------------------------------------- fine gara
func _fine_gara() -> void:
	st["richiesta"] = null
	st["coda"] = []
	# chi non ha tagliato il traguardo prende la posizione dall'ordine di gara
	for id in _ordine():
		var a := auto(id)
		a["pos"] = st["pos_su"]
		st["pos_su"] = int(st["pos_su"]) + 1
		a["stato"] = "finita"
	for a in st["auto"]:
		if a["stato"] == "arrivo":
			a["stato"] = "finita"
	# Grand Prix: chi non ha cambiato gomme è squalificato
	if st["gioco"] == "GP" and not st["tutto_bagnato"]:
		for a in st["auto"]:
			if a["tipo"] == "G" and a["stato"] == "finita" and not a["cambiate"]:
				a["squalif"] = true
				_log("%s non ha mai cambiato gomme: squalificata." % nome_auto(a["id"]))
		# ricompatta le posizioni
		var lista := []
		for a in st["auto"]:
			if not a["squalif"]:
				lista.append(a)
		lista.sort_custom(func(x, y): return int(x["pos"]) < int(y["pos"]))
		for i in lista.size():
			lista[i]["pos"] = i + 1
		for a in st["auto"]:
			if a["squalif"]:
				a["pos"] = 99
	# punti
	for g in st["giocatori"]:
		g["punti"] = 0
		g["migliore"] = 99
	var piu_testa := -1
	if st["gioco"] == "TA":
		var best := 0
		for a in st["auto"]:
			var t := int(a["testa"])
			if t <= 0:
				continue
			if t > best or (t == best and int(a["pos"]) < int(auto(piu_testa)["pos"])):
				best = t
				piu_testa = a["id"]
	for a in st["auto"]:
		if a["tipo"] != "G" or a["sq"] < 0:
			continue
		var g: Dictionary = st["giocatori"][a["sq"]]
		var p := 0
		if st["gioco"] == "GP":
			if int(a["pos"]) >= 1 and int(a["pos"]) <= 10:
				p = Dati.PUNTI_GP[int(a["pos"]) - 1]
		else:
			p = Dati.punti_ta(int(a["pos"]))
			if int(a["testa"]) > 0:
				p += 1
			if a["id"] == piu_testa:
				p += 1
		a["punti"] = p
		g["punti"] = int(g["punti"]) + p
		g["migliore"] = min(int(g["migliore"]), int(a["pos"]))
	st["finita"] = true
	st["fase"] = "fine"
	var cl := classifica()
	_log("Fine della gara. Vince %s con %d punti." % [st["giocatori"][cl[0]]["nome"], st["giocatori"][cl[0]]["punti"]])
	evento_ui.emit({"t": "fine"})
	cambiato.emit()

func classifica() -> Array:
	var idx := []
	for i in st["giocatori"].size():
		idx.append(i)
	idx.sort_custom(func(x, y):
		var gx: Dictionary = st["giocatori"][x]
		var gy: Dictionary = st["giocatori"][y]
		if int(gx["punti"]) != int(gy["punti"]):
			return int(gx["punti"]) > int(gy["punti"])
		return int(gx.get("migliore", 99)) < int(gy.get("migliore", 99)))
	return idx

# ---------------------------------------------------------------- eventi
func _sorteggio(squadre: Array) -> int:
	# Grand Prix: estrazione dal sacchetto; Thunder Alley: barra squadre della prossima carta Corsa
	if squadre.size() == 1:
		return squadre[0]
	if st["gioco"] == "GP":
		return squadre[rng.randi_range(0, squadre.size() - 1)]
	var c := _pesca()
	if c >= 0:
		st["scarti"].append(c)
		var barra: Array = carta_corsa(c).get("barra", [])
		for t in barra:
			for g in squadre:
				if Dati.SQUADRE_TA[st["giocatori"][g]["squadra"]]["id"] == t:
					_log("Barra squadre (%s): tocca a %s." % [carta_corsa(c).get("nome", ""), st["giocatori"][g]["nome"]])
					return g
	return squadre[0]

## l'auto con più segnalini di un tipo (fra le Auto Giocatore in pista); -1 se nessuna
func _piu(f: Callable, filtro := Callable()) -> int:
	var best := 0
	var cand := []
	for a in st["auto"]:
		if a["stato"] != "pista" or (st["gioco"] == "GP" and a["tipo"] != "G"):
			continue
		if filtro.is_valid() and not filtro.call(a):
			continue
		var v: int = f.call(a)
		if v <= 0:
			continue
		if v > best:
			best = v
			cand = [a["id"]]
		elif v == best:
			cand.append(a["id"])
	if cand.is_empty():
		return -1
	if cand.size() == 1:
		return cand[0]
	var sq := []
	for id in cand:
		var o := _proprietario(id)
		if not sq.has(o):
			sq.append(o)
	var g := _sorteggio(sq)
	# il proprietario sceglie: l'auto più indietro
	var mie := []
	for id in cand:
		if _proprietario(id) == g:
			mie.append(id)
	var ord := _ordine()
	mie.sort_custom(func(x, y): return ord.find(x) > ord.find(y))
	return mie[0]

func _tutti_piu(f: Callable) -> Array:
	var best := 0
	var cand := []
	for a in st["auto"]:
		if a["stato"] != "pista" or (st["gioco"] == "GP" and a["tipo"] != "G"):
			continue
		var v: int = f.call(a)
		if v <= 0:
			continue
		if v > best:
			best = v
			cand = [a["id"]]
		elif v == best:
			cand.append(a["id"])
	return cand

func _npc_in_testa(adiacente := false) -> int:
	for id in _ordine():
		var a := auto(id)
		if a["tipo"] != "G" and a["stato"] == "pista" and not pista.pit(a["cella"]):
			if adiacente and adiacenti(id).is_empty():
				continue
			return id
	return -1

func _u(t: String) -> Callable:
	return func(a): return int(a["usura"].get(t, 0))

func _crea_zona(id: int) -> void:
	var c: int = auto(id)["cella"]
	var s := pista.s_of(c)
	st["zona"] = {"a": posmod(s - 5, pista.n), "b": posmod(s + 5, pista.n), "c": s}
	_log("Zona di sicurezza centrata sul settore di %s: si corre in fila indiana." % nome_auto(id))
	# porta le auto della zona nella corsia interna, dalla fine della zona all'inizio
	var occ := occupazione()
	for d in range(5, -6, -1):
		var sett := posmod(s + d, pista.n)
		for x in pista.settori[sett]:
			if pista.pit(x):
				continue
			var o: int = occ[x]
			if o < 0:
				continue
			var t := pista.interna(sett)
			if t == x:
				continue
			_spingi_zona(occ, t, sett)
			occ[x] = -1
			occ[t] = o
			auto(o)["cella"] = t
	evento_ui.emit({"t": "zona"})

func _spingi_zona(occ: PackedInt32Array, t: int, sett: int) -> void:
	var o: int = occ[t]
	if o < 0:
		return
	var nsett := posmod(sett + 1, pista.n)
	var t2 := pista.interna(nsett)
	if t2 < 0:
		return
	_spingi_zona(occ, t2, nsett)
	occ[t] = -1
	occ[t2] = o
	if nsett == 0:
		auto(o)["giri"] = int(auto(o)["giri"]) + 1
	auto(o)["cella"] = t2

func _risolvi_evento(ev: Dictionary) -> void:
	if st["gioco"] == "GP":
		_evento_gp(ev)
	else:
		_evento_ta(ev)

func _evento_gp(ev: Dictionary) -> void:
	var eff: String = ev.get("eff", "")
	match eff:
		"aderenza":
			var l := leader()
			if l >= 0:
				_crea_zona(l)
		"uscita", "testacoda":
			var id := _piu(func(a): return int(a["rischio"]) + int(a["usura"].get("gomme", 0)))
			if id < 0:
				id = _npc_in_testa()
			if id < 0:
				return
			var a := auto(id)
			a["rischio"] = 0
			if eff == "uscita":
				_crea_zona(id)
				a["stato"] = "fuori_pista"
				a["uscita_ext"] = true
				_log("%s esce di pista: rientrerà dal muro esterno." % nome_auto(id))
			else:
				_crea_zona(id)
				var b := pista.box_vicino(pista.s_of(a["cella"]))
				if b >= 0:
					a["cella"] = b
				a["stato"] = "box"
				a["testacoda"] = true
				st["box_ord"] = int(st["box_ord"]) + 1
				a["box_ord"] = st["box_ord"]
				_log("%s fa un testacoda e finisce nella corsia box." % nome_auto(id))
		"rottura_freni", "rottura_cambio", "rottura_motore":
			var t: String = {"rottura_freni": "freni", "rottura_cambio": "cambio", "rottura_motore": "motore"}[eff]
			var id := _piu(_u(t))
			if id < 0:
				id = _npc_in_testa()
			if id >= 0:
				_log("%s: si ritira." % nome_auto(id))
				_togli_auto(id, "ritirata")
		"barriera":
			var id := _piu(func(a): return int(a["rischio"]))
			if id < 0:
				id = _npc_in_testa()
			if id < 0:
				return
			_crea_zona(id)
			if auto(id)["tipo"] != "G":
				_togli_auto(id, "ritirata")
				_log("L'NPC %s urta le barriere e si ritira." % nome_auto(id))
			else:
				auto(id)["rischio"] = 0
				aggiungi_usura(id, "carrozzeria")
				_log("%s urta le barriere: un segnalino Carrozzeria." % nome_auto(id))
		"urto":
			var id := _piu(func(a): return int(a["rischio"]))
			if id < 0:
				id = _npc_in_testa()
			if id < 0:
				return
			var coinvolte := [id] + adiacenti(id)
			_crea_zona(id)
			for x in coinvolte:
				if auto(x)["tipo"] != "G":
					_togli_auto(x, "ritirata")
				else:
					auto(x)["rischio"] = 0
					aggiungi_usura(x, "carrozzeria")
			_log("Urto violento: coinvolte %s." % _elenco(coinvolte))
		"ruote":
			var id := _piu(func(a): return int(a["rischio"]))
			if id < 0:
				id = _npc_in_testa(true)
			if id < 0:
				return
			var coinvolte := [id] + adiacenti(id)
			for x in coinvolte:
				if auto(x)["tipo"] != "G":
					_box_npc(x, 4)
				else:
					auto(x)["rischio"] = 0
					aggiungi_usura(x, "gomme")
			_log("Ruote a contatto: %s." % _elenco(coinvolte))
		"collisione", "incidente":
			var id := _piu(func(a): return int(a["rischio"]), func(a): return not adiacenti(a["id"]).is_empty())
			if id < 0:
				id = _npc_in_testa(true)
			if id < 0:
				_log("Nessuna auto può essere coinvolta: si continua in verde.")
				return
			var coinvolte := [id]
			var sq_usate := {}
			if auto(id)["tipo"] == "G":
				sq_usate[auto(id)["sq"]] = true
			for x in adiacenti(id):
				var ax := auto(x)
				if ax["tipo"] == "G":
					if sq_usate.has(ax["sq"]):
						continue
					sq_usate[ax["sq"]] = true
				coinvolte.append(x)
			var q := 1 if eff == "collisione" else 3
			for x in coinvolte:
				if auto(x)["tipo"] != "G":
					_togli_auto(x, "ritirata")
				else:
					auto(x)["rischio"] = 0
					aggiungi_usura(x, "carrozzeria", q)
			st["coinvolte"] = coinvolte
			st["ripartenza"] = "gialla" if eff == "collisione" else "rossa"
			_log("%s: coinvolte %s." % ["Collisione" if eff == "collisione" else "Incidente grave", _elenco(coinvolte)])
		"alettone":
			var id := _piu(func(a): return int(a["rischio"]))
			if id < 0:
				id = _npc_in_testa()
				if id >= 0:
					_box_npc(id, 10)
				return
			auto(id)["rischio"] = 0
			aggiungi_usura(id, "alettone")
			_log("%s rompe l'alettone." % nome_auto(id))
		"prob_cambio", "prob_motore":
			var t: String = "cambio" if eff == "prob_cambio" else "motore"
			var ids := _tutti_piu(_u(t))
			if ids.is_empty():
				var n := _npc_in_testa()
				if n >= 0:
					_box_npc(n, 15)
				return
			for x in ids:
				aggiungi_usura(x, t)
			_log("Problemi al %s per %s." % [t, _elenco(ids)])
		"guasto":
			var id := _piu(func(a): return n_usure(a))
			if id < 0:
				var n := _npc_in_testa()
				if n >= 0:
					_box_npc(n, 20)
				return
			auto(id)["box_forzato"] = {"t": "guasto"}
			_log("%s deve fermarsi ai box e spendere il doppio del tempo." % nome_auto(id))
		"drive", "stopgo":
			var id := _piu(func(a): return int(a["rischio"]))
			if id < 0:
				var n := _npc_in_testa()
				if n >= 0 and eff == "stopgo":
					_box_npc(n, 4)
				elif n >= 0:
					_box_npc(n, 0)
				return
			auto(id)["rischio"] = 0
			auto(id)["box_forzato"] = {"t": eff}
			_log("%s: %s." % [nome_auto(id), "drive-through" if eff == "drive" else "stop & go (4 caselle)"])
		"sosp_diff", "usura_gomme":
			var t: String = "sosp" if eff == "sosp_diff" else "gomme"
			for g in st["giocatori"].size():
				var mie := []
				for id in st["giocatori"][g]["auto"]:
					if auto(id)["stato"] == "pista":
						mie.append(id)
				if mie.size() == 1:
					aggiungi_usura(mie[0], t)
				elif mie.size() > 1:
					st["coda"].append({"tipo": "scelta", "g": g, "cosa": "usura", "usura": t, "opz": mie,
						"testo": "Scegli l'auto che riceve un segnalino %s" % Dati.NOME_USURA[t]})
		"meteo":
			st["meteo"] = "bagnato" if st["meteo"] == "asciutto" else "asciutto"
			st["tutto_bagnato"] = false
			_log("Cambio meteo: ora la pista è %s." % ("bagnata" if st["meteo"] == "bagnato" else "asciutta"))
			evento_ui.emit({"t": "meteo"})
			for a in st["auto"]:
				if a["tipo"] != "G" or a["stato"] != "pista":
					continue
				var colpita: bool = (st["meteo"] == "bagnato" and a["gomme"] != "bagnato") or (st["meteo"] == "asciutto" and a["gomme"] == "bagnato")
				if colpita:
					st["coda"].append({"tipo": "scelta", "g": a["ctrl"], "cosa": "meteo", "a": a["id"], "opz": ["box", "penalita"],
						"testo": "%s: fermarsi ai box a cambiare gomme o prendere la penalità?" % nome_auto(a["id"])})
		"limiti":
			for a in st["auto"]:
				if a["tipo"] != "G" or a["stato"] != "pista":
					continue
				if a["gomme"] == "morbide" or (a["gomme"] == "bagnato" and st["meteo"] == "asciutto"):
					aggiungi_usura(a["id"], "gomme")
		"prova":
			for a in st["auto"]:
				if a["tipo"] != "G" or a["stato"] != "pista":
					continue
				if st["meteo"] == "bagnato" and a["gomme"] == "morbide":
					aggiungi_usura(a["id"], "rischio", 2)
					aggiungi_usura(a["id"], "gomme")
				elif st["meteo"] == "bagnato" and a["gomme"] == "dure":
					aggiungi_usura(a["id"], "rischio", 1)
					aggiungi_usura(a["id"], "gomme")
				elif st["meteo"] == "asciutto" and a["gomme"] == "bagnato":
					aggiungi_usura(a["id"], "gomme", 2)
		"sosp_stress":
			for a in st["auto"]:
				if a["stato"] == "pista" and int(a["usura"].get("sosp", 0)) > 0:
					aggiungi_usura(a["id"], "sosp")
		"ritiro_npc":
			for k in 40:
				if st["ev_mazzo"].is_empty():
					st["ev_mazzo"] = st["ev_scarti"].duplicate()
					st["ev_scarti"] = []
					_mescola(st["ev_mazzo"])
				var e2: int = int(st["ev_mazzo"].pop_back())
				st["ev_scarti"].append(e2)
				var num: int = int(carta_evento(e2).get("box", -9))
				if num < 0:
					continue
				var trovata := -1
				for id in _ordine():
					var a := auto(id)
					if a["tipo"] != "G" and int(str(a["num"]).right(1)) == num:
						trovata = id
						break
				if trovata >= 0:
					_togli_auto(trovata, "ritirata")
					_log("Si ritira l'NPC %s (cifra %d)." % [nome_auto(trovata), num])
					break
	var fl: String = ev.get("bandiera", "verde")
	if fl == "doppia gialla" and st["ripartenza"] == "":
		st["ripartenza"] = "gialla"
	elif fl == "rossa" and st["ripartenza"] == "":
		st["ripartenza"] = "rossa"

func _evento_ta(ev: Dictionary) -> void:
	var eff: String = ev.get("eff", "")
	var fl: String = ev.get("bandiera", "verde")
	match eff:
		"gomma_esplosa":
			var id := _piu(_u("gomme"))
			if id >= 0:
				auto(id)["box_forzato"] = {"t": "gomma"}
				_log("%s fora una gomma: sosta ai box di 10 caselle." % nome_auto(id))
		"cambio_rotto", "motore_rotto":
			var t: String = "cambio" if eff == "cambio_rotto" else "motore"
			var id := _piu(_u(t))
			if id >= 0:
				_togli_auto(id, "ritirata")
				_log("%s rompe il %s e si ritira." % [nome_auto(id), t])
			else:
				fl = "verde"
		"muro":
			var cand := []
			for a in st["auto"]:
				if a["stato"] == "pista" and not pista.pit(a["cella"]) and a["cella"] == pista.esterna(pista.s_of(a["cella"])):
					cand.append(a["id"])
			if cand.size() > 0:
				var sq := []
				for id in cand:
					if not sq.has(_proprietario(id)):
						sq.append(_proprietario(id))
				var g := _sorteggio(sq)
				for id in cand:
					if _proprietario(id) == g:
						aggiungi_usura(id, "carro_p")
						_log("%s struscia il muro: un segnalino Carrozzeria rosso." % nome_auto(id))
						break
		"collisione":
			var cand := []
			for a in st["auto"]:
				if a["stato"] == "pista" and not adiacenti(a["id"]).is_empty():
					cand.append(a["id"])
			if cand.is_empty():
				fl = "verde"
			else:
				var sq := []
				for id in cand:
					if not sq.has(_proprietario(id)):
						sq.append(_proprietario(id))
				var g := _sorteggio(sq)
				var mie := []
				for id in cand:
					if _proprietario(id) == g:
						mie.append(id)
				var orig: int = mie[mie.size() - 1]
				var coinvolte := [orig]
				var sq_usate := {g: true}
				for x in adiacenti(orig):
					var o := _proprietario(x)
					if sq_usate.has(o):
						continue
					sq_usate[o] = true
					coinvolte.append(x)
				for x in coinvolte:
					aggiungi_usura(x, "carro_p", 2)
				st["coinvolte"] = coinvolte
				_log("Collisione: %s." % _elenco(coinvolte))
		"detriti":
			pass
		"motore_danno", "cambio_danno", "benzina":
			var t: String = {"motore_danno": "motore", "cambio_danno": "cambio", "benzina": "benzina"}[eff]
			var id := _piu(_u(t))
			if id >= 0:
				aggiungi_usura(id, t)
				_log("%s riceve un altro segnalino %s." % [nome_auto(id), Dati.NOME_USURA[t]])
		"muso":
			var cand := []
			var occ := occupazione()
			for a in st["auto"]:
				if a["stato"] != "pista" or pista.pit(a["cella"]):
					continue
				for t in pista.avanti(a["cella"]):
					if occ[t] >= 0:
						cand.append(a["id"])
						break
			if cand.size() > 0:
				var sq := []
				for id in cand:
					if not sq.has(_proprietario(id)):
						sq.append(_proprietario(id))
				var g := _sorteggio(sq)
				for id in cand:
					if _proprietario(id) == g:
						aggiungi_usura(id, "carro_p")
						_log("%s danneggia il muso." % nome_auto(id))
						break
		"peggio":
			var id := _piu(func(a): return int(a["usura"].get("sosp_t", 0)) + int(a["usura"].get("sosp_p", 0)))
			if id >= 0:
				aggiungi_usura(id, "sosp_t")
		"sosp_perm":
			var id := _piu(_u("sosp_t"))
			if id >= 0:
				aggiungi_usura(id, "sosp_t", -1)
				aggiungi_usura(id, "sosp_p")
				_log("%s: una Sospensione blu diventa gialla (permanente)." % nome_auto(id))
		"marbles":
			for g in st["giocatori"].size():
				for id in _ordine():
					if _proprietario(id) == g and auto(id)["stato"] == "pista":
						aggiungi_usura(id, "gomme")
						break
		"coperto", "sole":
			for g in st["giocatori"].size():
				var mie := []
				for id in st["giocatori"][g]["auto"]:
					var a := auto(id)
					if a["stato"] == "pista" and (eff == "sole" or int(a["usura"].get("gomme", 0)) > 0):
						mie.append(id)
				if mie.size() > 0:
					st["coda"].append({"tipo": "scelta", "g": g, "cosa": "usura" if eff == "sole" else "togli", "usura": "gomme", "opz": mie,
						"testo": ("Scegli l'auto che riceve un segnalino Gomme" if eff == "sole" else "Scegli l'auto da cui togliere un segnalino Gomme")})
		"carambola":
			var c := _pesca()
			if c >= 0:
				st["scarti"].append(c)
				var barra: Array = carta_corsa(c).get("barra", [])
				var ord := _ordine()
				var limite := -1
				var n_colpo := 0
				for t in barra:
					var g := -1
					for i in st["giocatori"].size():
						if Dati.SQUADRE_TA[st["giocatori"][i]["squadra"]]["id"] == t:
							g = i
					if g < 0:
						continue
					for k in range(limite + 1, ord.size()):
						var id: int = ord[k]
						if _proprietario(id) == g and auto(id)["stato"] == "pista":
							if n_colpo == 0:
								aggiungi_usura(id, "carro_p", 2)
							elif n_colpo == 1:
								aggiungi_usura(id, "carro_p", 1)
							else:
								aggiungi_usura(id, "carro_t", 1)
							limite = k
							n_colpo += 1
							break
				_log("Carambola!")
		"pioggia":
			st["pioggia"] = int(st["pioggia"]) + 1
			if int(st["pioggia"]) >= 2 and giro_attuale() >= 2:
				_log("Piove: la gara finisce qui.")
				st["gara_conclusa"] = true
				fl = "verde"
			else:
				_log("La pioggia si avvicina...")
				fl = "verde"
		"spinout":
			var id := _piu(_u("gomme"))
			if id >= 0:
				var a := auto(id)
				var c: int = a["cella"]
				var occ := occupazione()
				occ[c] = -1
				for k in 10:
					var p := _dietro_spinta(c)
					if p < 0:
						break
					if pista.s_of(c) == 0 and pista.s_of(p) == pista.n - 1:
						a["giri"] = int(a["giri"]) - 1
					c = p
				# poi giù verso l'interno fino alla prima casella libera
				var t := pista.interna(pista.s_of(c))
				var cand := [t] + pista.corsie_pista(pista.s_of(c))
				for x in cand:
					if occ[x] < 0:
						c = x
						break
				a["cella"] = c
				aggiungi_usura(id, "gomme")
				_log("%s va in testacoda: indietro di 10 caselle." % nome_auto(id))
	if fl == "gialla" and st["ripartenza"] == "":
		st["ripartenza"] = "gialla"

func _elenco(ids: Array) -> String:
	var t := []
	for id in ids:
		t.append(nome_auto(id))
	return ", ".join(t)

func _esegui_scelta(q: Dictionary, r: Dictionary) -> void:
	match q.get("cosa", ""):
		"usura":
			var id: int = int(r.get("a", q["opz"][0]))
			aggiungi_usura(id, q["usura"])
			_log("%s riceve un segnalino %s." % [nome_auto(id), Dati.NOME_USURA[q["usura"]]])
		"togli":
			var id: int = int(r.get("a", -1))
			if id >= 0:
				aggiungi_usura(id, q["usura"], -1)
				_log("%s toglie un segnalino %s." % [nome_auto(id), Dati.NOME_USURA[q["usura"]]])
		"meteo":
			var id: int = q["a"]
			var a := auto(id)
			if r.get("v", "penalita") == "box":
				a["box_forzato"] = {"t": "meteo"}
				_log("%s andrà ai box a cambiare le gomme." % nome_auto(id))
			else:
				if st["meteo"] == "bagnato":
					aggiungi_usura(id, "rischio", 2 if a["gomme"] == "morbide" else 1)
				else:
					aggiungi_usura(id, "gomme")
				_log("%s resta in pista e prende la penalità." % nome_auto(id))

# ---------------------------------------------------------------- salvataggi
func esporta() -> String:
	return JSON.stringify(st)

func importa(testo: String) -> bool:
	var d = JSON.parse_string(testo)
	if not d is Dictionary:
		return false
	Dati.carica()
	st = d
	_normalizza(st)
	pista = Pista.carica(st["pista"])
	rng.seed = int(st.get("seme", 1)) + int(st.get("segmento", 0)) * 7919 + int(st.get("turno", 0))
	return true

## JSON trasforma gli interi in float: li rimetto a posto dove conta
func _normalizza(d: Dictionary) -> void:
	for k in ["turno", "primo", "di_turno", "giri", "pos_su", "pioggia", "box_ord", "segmento"]:
		if d.has(k):
			d[k] = int(d[k])
	for a in d["auto"]:
		for k in ["id", "sq", "cella", "giri", "pos", "testa", "box_ord", "ctrl", "rischio"]:
			if a.has(k):
				a[k] = int(a[k])
		var u := {}
		for t in a["usura"]:
			u[t] = int(a["usura"][t])
		a["usura"] = u
	for g in d["giocatori"]:
		var m := []
		for c in g["mano"]:
			m.append(int(c))
		g["mano"] = m
		var aa := []
		for c in g["auto"]:
			aa.append(int(c))
		g["auto"] = aa
		g["mano_max"] = int(g.get("mano_max", 3))
		g["forza"] = int(g.get("forza", 2))
		g["squadra"] = int(g.get("squadra", 0))
	for k in ["mazzo", "scarti", "ev_mazzo", "ev_scarti"]:
		var m := []
		for c in d[k]:
			m.append(int(c))
		d[k] = m
	if d.get("richiesta") is Dictionary and d["richiesta"].has("g"):
		d["richiesta"]["g"] = int(d["richiesta"]["g"])
	for q in d.get("coda", []):
		if q.has("g"):
			q["g"] = int(q["g"])
