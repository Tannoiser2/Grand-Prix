class_name IA
extends RefCounted
## Il pilota artificiale: risponde a qualsiasi richiesta del motore per un posto.
## Valuta le posizioni con i punti che porterebbero all'arrivo (ordine di gara), l'usura e i segnalini Rischio.
## Strategie ricavate dal regolamento e dai consigli dei giocatori esperti:
## - le carte con usura conviene giocarle sugli NPC (non prendono usura);
## - muovere un'auto in fila o in scia trascina le auto vicine: meglio se trascina le proprie e lascia indietro le altrui;
## - cambiare gomme quando si fa comunque una sosta lunga (è gratis), e prima dell'ultimo giro;
## - con 3 o più segnalini Usura l'auto rallenta: conviene fermarsi.

var m: Motore
var forza := 2

func _init(mot: Motore) -> void:
	m = mot

func rispondi(q: Dictionary) -> Dictionary:
	var g: int = q.get("g", 0)
	forza = int(m.st["giocatori"][g].get("forza", 2))
	match q["tipo"]:
		"azione":
			return scegli_azione(g)
		"gomme":
			return gomme(g)
		"morbide":
			return morbide(q)
		"squadra":
			return squadra(q)
		"box":
			return box(g)
		"scelta":
			return scelta(q)
		"scarto":
			return scarto(g)
	return {}

# ---------------------------------------------------------------- valutazione
func _punti_pos(pos: int, n: int) -> float:
	if m.st["gioco"] == "GP":
		return float(Dati.PUNTI_GP[pos - 1]) if pos <= 10 else 0.0
	return float(Dati.punti_ta(pos)) - 22.0

## valore di una disposizione (pos, giri delta) per il giocatore g
func valuta(g: int, pos: PackedInt32Array, dg: PackedInt32Array, extra_usura := {}, extra_cc := {}) -> float:
	var n := m.pista.n
	var lista := []
	for a in m.st["auto"]:
		if not m.in_gara(a) and a["stato"] != "arrivo":
			continue
		var c: int = pos[a["id"]] if pos[a["id"]] >= 0 else a["cella"]
		if c < 0:
			continue
		var p: float = float((int(a["giri"]) + dg[a["id"]]) * n + m.pista.s_of(c))
		if a["stato"] == "arrivo" or a["stato"] == "finita":
			p = 99999.0 - float(a["pos"])
		if m.pista.pit(c) or a["stato"] == "box":
			p -= 0.5
		p -= float(m.pista.l_of(c)) * 0.01
		lista.append([p, a["id"]])
	lista.sort_custom(func(x, y): return x[0] > y[0])
	var rank := {}
	for i in lista.size():
		rank[lista[i][1]] = i + 1
	var mio := 0.0
	var altri := 0.0
	var n_altri := 0
	var np: int = m.st["giocatori"].size()
	var conta := {}
	for a in m.st["auto"]:
		if a["tipo"] != "G" or not rank.has(a["id"]):
			continue
		var o: int = a["ctrl"]
		var v := _punti_pos(rank[a["id"]], lista.size())
		# avanzamento fine (rompe le parità)
		var c: int = pos[a["id"]] if pos[a["id"]] >= 0 else a["cella"]
		v += float((int(a["giri"]) + dg[a["id"]]) * n + m.pista.s_of(c)) * 0.35
		# usura e rischio
		var u: int = m.n_usure(a) + int(extra_usura.get(a["id"], 0))
		var cc: int = int(a["rischio"]) + int(extra_cc.get(a["id"], 0))
		v -= _costo_usura(u) + cc * (1.2 if forza >= 2 else 0.6)
		if forza >= 2:
			v -= _rischi_posizione(a, c, n, lista, rank)
		if o == g:
			mio += v
		else:
			altri += v
			conta[o] = true
	n_altri = max(1, conta.size())
	return mio - altri / float(n_altri) * (0.8 if forza >= 2 else 0.4)

## consigli dei giocatori esperti (ElusiveMeeple, InsideGMT): non restare isolati in fondo al gruppo,
## stare lontani dal muro esterno (eventi «Strisciata sul muro»), evitare due segnalini dello stesso tipo
## (gli eventi colpiscono chi ne ha di più), in Thunder Alley stare nel settore del leader dà il bonus di testa
func _rischi_posizione(a: Dictionary, c: int, n: int, lista: Array, rank: Dictionary) -> float:
	var r := 0.0
	if m.pista.pit(c):
		return 0.0
	var ta: bool = m.st["gioco"] == "TA"
	if ta and c == m.pista.esterna(m.pista.s_of(c)):
		r += 0.6
	for t in a["usura"]:
		if int(a["usura"][t]) >= 2:
			r += 0.8
	var pos: int = rank.get(a["id"], 0)
	if pos == lista.size():
		r += 1.5
	if ta and pos == 1:
		r -= 1.0
	return r

func _costo_usura(u: int) -> float:
	if u <= 0:
		return 0.0
	if u == 1:
		return 1.5
	if u == 2:
		return 4.0
	return 4.0 + (u - 2) * 7.0

func _valore_carta(cid: int) -> float:
	var c := m.carta_corsa(cid)
	var v := float(c.get("vel", 4))
	v -= c.get("usura", []).size() * 1.3
	if c.get("spec", "") in ["clean", "swap", "diag"]:
		v += 1.0
	return v

# ---------------------------------------------------------------- azione
func scegli_azione(g: int) -> Dictionary:
	prepara_azione(g)
	while not lavora(1000000):
		pass
	return risultato

# ricerca a pezzi: nel browser non si può bloccare lo schermo, quindi si lavora pochi millisecondi per fotogramma
var _coppie: Array = []
var _tutte: Array = []
var _base := 0.0
var _g := -1
var risultato := {}
var pronta := false

func prepara_azione(g: int) -> void:
	_g = g
	forza = int(m.st["giocatori"][g].get("forza", 2))
	risultato = {}
	pronta = false
	_tutte = []
	_coppie = []
	var az: Array = m.azioni(g)
	if az.is_empty():
		pronta = true
		return
	for x in az:
		if x["k"] == "elimina":
			risultato = x
			pronta = true
			return
	var gg: Dictionary = m.st["giocatori"][g]
	var uniche := {}
	for c in gg["mano"]:
		var nome: String = m.carta_corsa(c).get("nome", "")
		if not uniche.has(nome) or _valore_carta(c) < _valore_carta(uniche[nome]):
			uniche[nome] = c
	var mie := []
	var npc := []
	for a in m.attivabili(g):
		if m.auto(a)["tipo"] == "G":
			mie.append(a)
		else:
			npc.append(a)
	npc = _npc_utili(g, npc)
	for a in mie + npc:
		for c in uniche.values():
			_coppie.append([a, c])
	_base = valuta(g, _pos_attuali(), _zeri())
	if _coppie.is_empty():
		for x in az:
			if x["k"] == "passa":
				risultato = x
				pronta = true
				return
		risultato = az[0]
		pronta = true

## lavora al massimo ms millisecondi; true quando la scelta è pronta (in risultato)
func lavora(ms: int) -> bool:
	if pronta:
		return true
	var t0 := Time.get_ticks_msec()
	while _coppie.size() > 0:
		var p: Array = _coppie.pop_back()
		_valuta_coppia(_g, p[0], p[1])
		if Time.get_ticks_msec() - t0 >= ms:
			return false
	_tutte.sort_custom(func(x, y): return x[0] > y[0])
	if _tutte.is_empty():
		for x in m.azioni(_g):
			if x["k"] == "passa":
				risultato = x
		if risultato.is_empty():
			var az := m.azioni(_g)
			risultato = az[0] if az.size() > 0 else {}
	elif forza <= 1:
		var k := mini(_tutte.size(), 5)
		risultato = _tutte[m.rng.randi_range(0, k - 1)][1]
	else:
		risultato = _tutte[0][1]
	pronta = true
	return true

func _valuta_coppia(g: int, a: int, c: int) -> void:
	var au := m.auto(a)
	var nodi := 2500 if forza >= 3 else (1200 if forza == 2 else 500)
	var esiti := m.genera(a, c, "", nodi)
	var card := m.carta_corsa(c)
	var uscita: bool = au["stato"] != "pista"
	var extra_u := {}
	var extra_cc := {}
	if au["tipo"] == "G" and not uscita:
		var nu := 0
		var ncc := 0
		for u in card.get("usura", []):
			if u == "rischio":
				ncc += 1
			else:
				nu += 1
		extra_u[a] = nu
		extra_cc[a] = ncc
	var limite := 30 if forza >= 3 else (18 if forza == 2 else 8)
	for i in min(esiti.size(), limite):
		var e: Dictionary = esiti[i]
		var ecc := extra_cc.duplicate()
		if au["tipo"] == "G":
			ecc[a] = int(ecc.get(a, 0)) + int(e["cc"])
		var v := valuta(g, e["pos"], e["giri"], extra_u, ecc) - _base
		if au["tipo"] != "G":
			v -= _valore_carta(c) * 0.25
		else:
			v -= _valore_carta(c) * 0.05
		_tutte.append([v, {"k": "carta", "c": c, "a": a, "sig": e["sig"]}])

func _pos_attuali() -> PackedInt32Array:
	var p := PackedInt32Array()
	p.resize(m.st["auto"].size())
	for a in m.st["auto"]:
		p[a["id"]] = a["cella"]
	return p

func _zeri() -> PackedInt32Array:
	var p := PackedInt32Array()
	p.resize(m.st["auto"].size())
	return p

## NPC interessanti: vicini alle proprie auto o a quelle avversarie (al massimo 5)
func _npc_utili(g: int, npc: Array) -> Array:
	if npc.size() <= 4:
		return npc
	var n := m.pista.n
	var mie := []
	var altre := []
	for a in m.st["auto"]:
		if a["tipo"] == "G" and a["stato"] == "pista":
			if a["ctrl"] == g:
				mie.append(m.progresso(a["id"]))
			else:
				altre.append(m.progresso(a["id"]))
	var punt := []
	for id in npc:
		var p := m.progresso(id)
		var d := 999
		for q in mie + altre:
			d = min(d, abs(p - q))
		punt.append([d, id])
	punt.sort_custom(func(x, y): return x[0] < y[0])
	var out := []
	var quanti := 5 if forza >= 3 else (4 if forza == 2 else 2)
	for i in min(quanti, punt.size()):
		out.append(punt[i][1])
	return out

# ---------------------------------------------------------------- altre scelte
func gomme(g: int) -> Dictionary:
	var out := {}
	var k := 0
	for id in m.st["giocatori"][g]["auto"]:
		if m.st["meteo"] == "bagnato":
			out[str(id)] = "bagnato"
		else:
			out[str(id)] = "morbide" if k == 0 else "dure"
		k += 1
	return {"gomme": out}

func morbide(q: Dictionary) -> Dictionary:
	var a := m.auto(q["a"])
	var esiti := m.genera(q["a"], q["c"], "morbide")
	if esiti.is_empty():
		return {"usa": false}
	var g: int = q["g"]
	var base := valuta(g, _pos_attuali(), _zeri())
	var best := -1e9
	var bs := ""
	for e in esiti.slice(0, 30):
		var v := valuta(g, e["pos"], e["giri"], {q["a"]: 1})
		if v > best:
			best = v
			bs = e["sig"]
	var ultimo: bool = m.giro_attuale() >= int(m.st["giri"])
	if best - base > (0.5 if ultimo else 2.5):
		return {"usa": true, "sig": bs}
	return {"usa": false}

func squadra(q: Dictionary) -> Dictionary:
	var g: int = q["g"]
	var best := -1e9
	var res := {"b": -1}
	var base := valuta(g, _pos_attuali(), _zeri())
	for b in q["altre"]:
		var esiti := m.genera(b, -1, "squadra")
		for e in esiti.slice(0, 30):
			var v := valuta(g, e["pos"], e["giri"]) - base
			if v > best:
				best = v
				res = {"b": b, "sig": e["sig"]}
	return res

func box(g: int) -> Dictionary:
	var out := {}
	var ultimo: bool = m.giro_attuale() >= int(m.st["giri"])
	var leader := m.leader()
	var vicino_fine := false
	if leader >= 0:
		var la := m.auto(leader)
		vicino_fine = int(la["giri"]) >= int(m.st["giri"]) - 1 and m.pista.al_traguardo(la["cella"]) < m.pista.n / 3
	for id in m.st["giocatori"][g]["auto"]:
		var a := m.auto(id)
		if a["stato"] != "pista" or m.pista.pit(a["cella"]):
			continue
		var d := {"box": false, "togli": [], "gomme": ""}
		if m.st["gioco"] == "GP":
			var u := m.n_usure(a)
			var riparabili := []
			var durata := 0
			for t in a["usura"]:
				if Dati.DURATA_GP.get(t, 0) > 0:
					riparabili.append(t)
					durata += Dati.DURATA_GP[t] * int(a["usura"][t])
			var deve_cambiare: bool = not a["cambiate"] and not m.st["tutto_bagnato"]
			var nuova := "bagnato" if m.st["meteo"] == "bagnato" else ("morbide" if a["gomme"] != "morbide" else "dure")
			if m.st["meteo"] == "asciutto" and a["gomme"] == "bagnato":
				nuova = "morbide"
			var vuoi := false
			if u >= 3 and riparabili.size() > 0 and not vicino_fine:
				vuoi = true
			if deve_cambiare and (ultimo or int(a["giri"]) >= int(m.st["giri"]) - 1 or (durata >= 2 and u >= 2)):
				vuoi = true
			if a.get("box_forzato") != null:
				vuoi = true
			if m.st["meteo"] == "bagnato" and a["gomme"] != "bagnato" and not vicino_fine:
				vuoi = true
			if vuoi:
				d["box"] = true
				# togli le usure che rendono di più per caselle perse
				var tog := []
				for t in riparabili:
					if Dati.DURATA_GP[t] <= 5 or u >= 4:
						tog.append(t)
				d["togli"] = tog
				d["gomme"] = nuova if (deve_cambiare or nuova == "bagnato" or a["gomme"] == "bagnato" or durata >= 2) else ""
		else:
			var tmp := 0
			for t in Dati.TEMP_TA:
				tmp += int(a["usura"].get(t, 0))
			var rip: String = m.st.get("ripartenza", "")
			# box con 3 segnalini temporanei, o prima con la gialla (costa meno posizioni)
			if (tmp >= 3 or (tmp >= 1 and rip != "") or (tmp >= 2 and m.n_usure(a) >= 3)) and not vicino_fine:
				d["box"] = true
			if a.get("box_forzato") != null:
				d["box"] = true
		out[str(id)] = d
	return {"auto": out}

func scelta(q: Dictionary) -> Dictionary:
	match q.get("cosa", ""):
		"usura":
			var best := -1
			var bv := 999
			for id in q["opz"]:
				var a := m.auto(id)
				var v := m.n_usure(a) * 10 - m.progresso(id) / 4
				if v < bv:
					bv = v
					best = id
			return {"a": best}
		"togli":
			var best := -1
			var bv := -1
			for id in q["opz"]:
				var v := m.n_usure(m.auto(id))
				if v > bv:
					bv = v
					best = id
			return {"a": best}
		"meteo":
			var a := m.auto(q["a"])
			if not a["cambiate"] or m.st["meteo"] == "bagnato":
				return {"v": "box"}
			return {"v": "penalita"}
	return {}

func scarto(g: int) -> Dictionary:
	var mano: Array = m.st["giocatori"][g]["mano"]
	var via := []
	if forza <= 1:
		return {"carte": []}
	for c in mano:
		var card := m.carta_corsa(c)
		if int(card.get("vel", 4)) <= 4 and card.get("spec", "") in ["nolat", ""] and mano.size() - via.size() > 2:
			via.append(c)
	return {"carte": via}
