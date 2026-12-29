class_name Pista
extends RefCounted
## Una pista: caselle, settori, collegamenti in avanti, all'indietro e laterali.
## Le caselle vengono dall'analisi dell'immagine originale (tools/piste).

var id := ""
var nome := ""
var luogo := ""
var gioco := "GP"          # gioco per cui è nata la pista
var giri := 3
var griglia := [2, 1]      # corsia dei posti dispari e pari della griglia
var w := 3000
var h := 2000
var img := ""
var caselle: Array = []    # {s, l, pit, x, y, poly, av, ang}
var settori: Array = []    # per settore: id delle caselle dall'interno all'esterno
var n := 0                 # numero di settori
var indietro: Array = []   # per casella: caselle da cui si arriva
var box_av: PackedInt32Array   # corsia box: casella box successiva (-1 se nessuna)
var box_ind: PackedInt32Array  # corsia box: casella box precedente
var cella_lung := 60.0     # misure tipiche di una casella in pixel (lungo la corsa e di traverso)
var cella_larg := 40.0

static var cache := {}

static func carica(pid: String) -> Pista:
	if cache.has(pid):
		return cache[pid]
	var p := Pista.new()
	var f := FileAccess.open("res://assets/piste/%s.json" % pid, FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	p.id = pid
	p.nome = d.get("nome", pid)
	p.luogo = d.get("luogo", "")
	p.gioco = d.get("gioco", "GP")
	p.giri = int(d.get("giri", 3))
	p.griglia = d.get("griglia", [2, 1])
	p.w = int(d.get("w", 3000))
	p.h = int(d.get("h", 2000))
	p.img = d.get("img", "")
	p.caselle = d["caselle"]
	p.settori = []
	for row in d["settori"]:
		var r := []
		for c in row:
			r.append(int(c))
		p.settori.append(r)
	p.n = p.settori.size()
	for c in p.caselle:
		c["s"] = int(c["s"])
		c["l"] = int(c["l"])
		var av := []
		for b in c["av"]:
			av.append(int(b))
		c["av"] = av
	p.indietro = []
	p.indietro.resize(p.caselle.size())
	for i in p.caselle.size():
		p.indietro[i] = []
	for i in p.caselle.size():
		for b in p.caselle[i]["av"]:
			p.indietro[b].append(i)
	# corsia box: successiva e precedente
	p.box_av = PackedInt32Array()
	p.box_ind = PackedInt32Array()
	p.box_av.resize(p.caselle.size())
	p.box_ind.resize(p.caselle.size())
	p.box_av.fill(-1)
	p.box_ind.fill(-1)
	for i in p.caselle.size():
		if p.caselle[i]["pit"]:
			for b in p.caselle[i]["av"]:
				if p.caselle[b]["pit"]:
					p.box_av[i] = b
					p.box_ind[b] = i
	p._misura()
	cache[pid] = p
	return p

func _misura() -> void:
	var L := []
	var T := []
	for c in caselle:
		if c["pit"]:
			continue
		var a := deg_to_rad(float(c.get("ang", 0.0)))
		var d := Vector2(cos(a), sin(a))
		var nrm := Vector2(-d.y, d.x)
		var mn := Vector2(1e9, 1e9)
		var mx := Vector2(-1e9, -1e9)
		for q in c.get("poly", []):
			var v := Vector2(float(q[0]) * w, float(q[1]) * h)
			var u := Vector2(v.dot(d), v.dot(nrm))
			mn = Vector2(minf(mn.x, u.x), minf(mn.y, u.y))
			mx = Vector2(maxf(mx.x, u.x), maxf(mx.y, u.y))
		if mx.x > mn.x:
			L.append(mx.x - mn.x)
			T.append(mx.y - mn.y)
	if L.size() > 0:
		L.sort()
		T.sort()
		cella_lung = L[L.size() / 2]
		cella_larg = T[T.size() / 2]

func s_of(c: int) -> int:
	return caselle[c]["s"]

func l_of(c: int) -> int:
	return caselle[c]["l"]

func pit(c: int) -> bool:
	return c >= 0 and bool(caselle[c]["pit"])

func avanti(c: int) -> Array:
	return caselle[c]["av"]

## casella vicina di lato nello stesso settore (dir -1 = verso l'interno, +1 = verso l'esterno)
func laterale(c: int, dir: int) -> int:
	var row: Array = settori[caselle[c]["s"]]
	var i := row.find(c)
	var j := i + dir
	if j < 0 or j >= row.size():
		return -1
	return int(row[j])

func box_del_settore(s: int) -> int:
	var row: Array = settori[s]
	for c in row:
		if caselle[c]["pit"]:
			return int(c)
	return -1

## la casella box più vicina guardando all'indietro a partire dal settore s
func box_vicino(s: int) -> int:
	for k in n:
		var b := box_del_settore(posmod(s - k, n))
		if b >= 0:
			return b
	return -1

func corsie_pista(s: int) -> Array:
	var out := []
	for c in settori[s]:
		if not caselle[c]["pit"]:
			out.append(int(c))
	return out

## casella della corsia l (o la più vicina) in un settore, escluse le caselle box
func cella(s: int, l: int) -> int:
	var best := -1
	var bd := 99
	for c in corsie_pista(posmod(s, n)):
		var d: int = abs(int(caselle[c]["l"]) - l)
		if d < bd:
			bd = d
			best = c
	return best

func esterna(s: int) -> int:
	var cs := corsie_pista(s)
	return cs[cs.size() - 1] if cs.size() > 0 else -1

func interna(s: int) -> int:
	var cs := corsie_pista(s)
	return cs[0] if cs.size() > 0 else -1

## posizione sulla griglia di partenza (k da 1): settori prima del traguardo
func griglia_cella(k: int) -> int:
	var s := n - 1 - int((k - 1) / 2)
	var l: int = int(griglia[(k - 1) % 2])
	return cella(s, l)

func pos(c: int) -> Vector2:
	return Vector2(float(caselle[c]["x"]) * w, float(caselle[c]["y"]) * h)

func ang(c: int) -> float:
	return deg_to_rad(float(caselle[c].get("ang", 0.0)))

## quante caselle (settori) mancano al traguardo
func al_traguardo(c: int) -> int:
	return n - caselle[c]["s"]
