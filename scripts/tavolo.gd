class_name Tavolo
extends Control
## La pista vista dall'alto, con le auto. Si sposta, si ingrandisce e si ruota col mouse e col tocco
## (un dito trascina, due dita pizzicano e ruotano seguendo il verso delle dita; staccando le dita la vista resta ferma).

signal auto_toccata(id: int)
signal marcatore_toccato(i: int)
signal sfondo_toccato

var m: Motore
var pista: Pista
var tex_pista: Texture2D
var gioco := "GP"

# vista: punto della pista al centro dello schermo, zoom e rotazione
var centro := Vector2(1500, 1000)
var zoom := 0.5
var rot := 0.0

# posizioni mostrate (animate) delle auto: id -> Vector2 (px pista) e angolo
var mostra_pos := {}
var mostra_ang := {}
var animazioni: Array = []   # coda di passi: [{pos: PackedInt32Array, t}]
var anim_t := 0.0
var anim_da := {}
var anim_a := {}
var anim_ang_da := {}
var anim_ang_a := {}
var velocita := 1.0

# sovrapposizioni
var evidenzia: Array = []      # auto attivabili
var scelta := -1               # auto scelta
var marcatori: Array = []      # [{cella, n, col}]
var marcatore_su := -1
var fantasma = null            # PackedInt32Array con le posizioni d'arrivo in anteprima
var fantasma_aid := -1
var proprietari := {}          # id auto -> indice giocatore (per i colori)
var nascoste := {}             # auto da non disegnare (box, ritirate)
var mostra_numeri := true
var guida_cella := -1          # casella consigliata dal tutorial
var area := Rect2()            # parte dello schermo non coperta dall'interfaccia

# tocco
var _dita := {}
var _trascina := false
var _premuto := Vector2.ZERO
var _mosso := false
var _rotazione_mouse := false

const TEMPO_PASSO := 0.11

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

func imposta(mot: Motore) -> void:
	m = mot
	pista = m.pista
	gioco = m.st["gioco"]
	tex_pista = load(pista.img)
	mostra_pos.clear()
	mostra_ang.clear()
	animazioni.clear()
	sincronizza()
	inquadra()

## posizioni mostrate = posizioni vere (senza animazione)
func sincronizza() -> void:
	nascoste.clear()
	for a in m.st["auto"]:
		var id: int = a["id"]
		proprietari[id] = int(a["ctrl"]) if a["tipo"] == "G" else -1
		if a["cella"] < 0 or a["stato"] in ["ritirata", "doppiata", "finita", "arrivo", "squalif"]:
			nascoste[id] = true
			continue
		mostra_pos[id] = _pos_auto(a)
		mostra_ang[id] = _ang_cella(a["cella"])
	queue_redraw()

func _pos_auto(a: Dictionary) -> Vector2:
	var p := pista.pos(a["cella"])
	if a["stato"] == "fuori_pista":
		# fuori pista: appena oltre il bordo esterno
		var e := pista.esterna(pista.s_of(a["cella"]))
		var v := pista.pos(e) - pista.pos(pista.interna(pista.s_of(a["cella"])))
		return pista.pos(e) + v.normalized() * _lato_cella() * 0.9
	return p

func _ang_cella(c: int) -> float:
	# le pedine originali hanno il muso a sinistra
	return pista.ang(c) + PI

func _lato_cella() -> float:
	return minf(pista.cella_lung, pista.cella_larg * 1.6)

## anima una mossa: passi = elenco di posizioni intermedie (una per movimento)
func anima(passi: Array) -> void:
	for p in passi:
		animazioni.append(p)

func in_movimento() -> bool:
	return animazioni.size() > 0 or anim_a.size() > 0

func finisci_animazioni() -> void:
	animazioni.clear()
	anim_a.clear()
	sincronizza()

func _process(dt: float) -> void:
	if anim_a.is_empty() and animazioni.size() > 0:
		var p: PackedInt32Array = animazioni.pop_front()
		anim_da = {}
		anim_a = {}
		anim_ang_da = {}
		anim_ang_a = {}
		for id in p.size():
			if p[id] < 0:
				continue
			var nuova := pista.pos(p[id])
			if not mostra_pos.has(id):
				mostra_pos[id] = nuova
				mostra_ang[id] = _ang_cella(p[id])
				nascoste.erase(id)
			if mostra_pos[id].distance_to(nuova) > 0.5:
				anim_da[id] = mostra_pos[id]
				anim_a[id] = nuova
				anim_ang_da[id] = mostra_ang[id]
				anim_ang_a[id] = _ang_cella(p[id])
		anim_t = 0.0
		if anim_a.is_empty():
			return
	if anim_a.size() > 0:
		anim_t += dt * velocita / TEMPO_PASSO
		var k := clampf(anim_t, 0, 1)
		var e := k * k * (3 - 2 * k)
		for id in anim_a:
			mostra_pos[id] = anim_da[id].lerp(anim_a[id], e)
			mostra_ang[id] = lerp_angle(anim_ang_da[id], anim_ang_a[id], e)
		if k >= 1:
			anim_a.clear()
			if animazioni.is_empty():
				sincronizza()
		queue_redraw()

# ---------------------------------------------------------------- vista
func _area() -> Rect2:
	var s := size if size.x > 10 else Vector2(1920, 1080)
	return area if area.size.x > 50 else Rect2(Vector2.ZERO, s)

func inquadra() -> void:
	if pista == null:
		return
	var r := _area()
	rot = 0.0
	zoom = minf(r.size.x / pista.w, r.size.y / pista.h) * 0.98
	_centra_in(Vector2(pista.w, pista.h) / 2, r)
	queue_redraw()

## mette il punto p della pista al centro dell'area utile
func _centra_in(p: Vector2, r: Rect2) -> void:
	var s := size if size.x > 10 else Vector2(1920, 1080)
	var off := r.get_center() - s / 2
	centro = p - (off.rotated(-rot)) / zoom

## se alcune caselle sono fuori dall'area utile, sposta (e se serve rimpicciolisce) la vista per mostrarle
func mostra_celle(celle: Array) -> void:
	if celle.is_empty() or pista == null:
		return
	var r := _area().grow(-30)
	var fuori := false
	for c in celle:
		if not r.has_point(a_schermo(pista.pos(c))):
			fuori = true
	if not fuori:
		return
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	for c in celle:
		var q := pista.pos(c).rotated(rot)
		mn = Vector2(minf(mn.x, q.x), minf(mn.y, q.y))
		mx = Vector2(maxf(mx.x, q.x), maxf(mx.y, q.y))
	var ext := (mx - mn) + Vector2(pista.cella_lung, pista.cella_lung) * 3
	var z := minf(r.size.x / ext.x, r.size.y / ext.y)
	if z < zoom:
		zoom = maxf(z, minf(size.x / pista.w, size.y / pista.h) * 0.5)
	_centra_in(((mn + mx) / 2).rotated(-rot), r)
	queue_redraw()

func inquadra_auto(id: int) -> void:
	if mostra_pos.has(id):
		centro = mostra_pos[id]
		zoom = maxf(zoom, minf(size.x / pista.w, size.y / pista.h) * 1.8)
		queue_redraw()

func a_schermo(p: Vector2) -> Vector2:
	return size / 2 + ((p - centro) * zoom).rotated(rot)

func a_pista(q: Vector2) -> Vector2:
	return centro + ((q - size / 2).rotated(-rot)) / zoom

func _zoom_a(q: Vector2, f: float) -> void:
	var prima := a_pista(q)
	var min_z := minf(size.x / pista.w, size.y / pista.h) * 0.5
	zoom = clampf(zoom * f, min_z, 3.0)
	var dopo := a_pista(q)
	centro += prima - dopo
	queue_redraw()

func _gui_input(ev: InputEvent) -> void:
	if pista == null:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_dita[ev.index] = ev.position
			if _dita.size() == 1:
				_premuto = ev.position
				_mosso = false
		else:
			var era_tocco := _dita.size() == 1 and not _mosso
			_dita.erase(ev.index)
			if era_tocco:
				_tocca(ev.position)
		accept_event()
		return
	if ev is InputEventScreenDrag:
		if not _dita.has(ev.index):
			_dita[ev.index] = ev.position
		if _dita.size() == 1:
			if ev.position.distance_to(_premuto) > 12:
				_mosso = true
			if _mosso:
				centro -= (ev.relative.rotated(-rot)) / zoom
				queue_redraw()
			_dita[ev.index] = ev.position
		elif _dita.size() >= 2:
			_mosso = true
			var k: Array = _dita.keys()
			var i0: int = k[0]
			var i1: int = k[1]
			var a0: Vector2 = _dita[i0]
			var a1: Vector2 = _dita[i1]
			var b0 := a0
			var b1 := a1
			if ev.index == i0:
				b0 = ev.position
			elif ev.index == i1:
				b1 = ev.position
			else:
				return
			# il punto della pista sotto il centro delle dita resta sotto le dita
			var mezzo_prima := (a0 + a1) / 2
			var mezzo_dopo := (b0 + b1) / 2
			var ancora := a_pista(mezzo_prima)
			var d0 := (a1 - a0)
			var d1 := (b1 - b0)
			if d0.length() > 10 and d1.length() > 10:
				var min_z := minf(size.x / pista.w, size.y / pista.h) * 0.5
				zoom = clampf(zoom * d1.length() / d0.length(), min_z, 3.0)
				rot += d0.angle_to(d1)
			centro = ancora - ((mezzo_dopo - size / 2).rotated(-rot)) / zoom
			_dita[ev.index] = ev.position
			queue_redraw()
		accept_event()
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			_zoom_a(ev.position, 1.12)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			_zoom_a(ev.position, 1 / 1.12)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_trascina = true
				_premuto = ev.position
				_mosso = false
			else:
				_trascina = false
				if not _mosso:
					_tocca(ev.position)
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			_rotazione_mouse = ev.pressed
		accept_event()
	elif ev is InputEventMagnifyGesture:
		_zoom_a(ev.position, ev.factor)
	elif ev is InputEventPanGesture:
		centro += (ev.delta.rotated(-rot)) * 12 / zoom
		queue_redraw()
	elif ev is InputEventMouseMotion:
		if _trascina:
			if ev.position.distance_to(_premuto) > 6:
				_mosso = true
			if _mosso:
				centro -= (ev.relative.rotated(-rot)) / zoom
				queue_redraw()
		elif _rotazione_mouse:
			var c := size / 2
			var a: float = (ev.position - ev.relative - c).angle_to(ev.position - c)
			rot += a
			queue_redraw()
		else:
			var su := _marcatore_a(ev.position)
			if su != marcatore_su:
				marcatore_su = su
				queue_redraw()

func _marcatore_a(q: Vector2) -> int:
	var r := maxf(22.0, _lato_cella() * zoom * 0.55)
	for i in marcatori.size():
		var p := a_schermo(pista.pos(marcatori[i]["cella"]))
		if p.distance_to(q) <= r:
			return i
	return -1

func _tocca(q: Vector2) -> void:
	var mk := _marcatore_a(q)
	if mk >= 0:
		marcatore_toccato.emit(mk)
		return
	# auto più vicina sotto il dito
	var best := -1
	var bd := maxf(26.0, _lato_cella() * zoom * 0.7)
	for id in mostra_pos:
		if nascoste.has(id):
			continue
		var d := a_schermo(mostra_pos[id]).distance_to(q)
		if d < bd:
			bd = d
			best = id
	if best >= 0:
		auto_toccata.emit(best)
	else:
		sfondo_toccato.emit()

# ---------------------------------------------------------------- disegno
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.09, 0.08))
	if pista == null or tex_pista == null:
		return
	draw_set_transform(size / 2 + (-centro * zoom).rotated(rot), rot, Vector2(zoom, zoom))
	draw_texture_rect(tex_pista, Rect2(0, 0, pista.w, pista.h), false)
	_disegna_zona()
	var L := _lato_cella()
	# casella consigliata
	if guida_cella >= 0:
		var p := pista.pos(guida_cella)
		var t := Time.get_ticks_msec() / 1000.0
		draw_circle(p, L * (0.75 + 0.1 * sin(t * 5)), Color(UI.GIALLO, 0.35))
		queue_redraw()
	# anelli delle auto attivabili
	var t := Time.get_ticks_msec() / 1000.0
	for id in evidenzia:
		if not mostra_pos.has(id) or nascoste.has(id) and m.auto(id)["stato"] != "box":
			continue
		var p: Vector2 = mostra_pos.get(id, Vector2.ZERO)
		var a := 0.55 + 0.35 * sin(t * 4)
		draw_arc(p, L * 0.78, 0, TAU, 40, Color(UI.GIALLO, a), L * 0.12, true)
	if evidenzia.size() > 0:
		queue_redraw()
	# auto
	var fantasma_set := {}
	if fantasma != null:
		var fp: PackedInt32Array = fantasma
		for id in fp.size():
			if fp[id] >= 0 and mostra_pos.has(id) and pista.pos(fp[id]).distance_to(mostra_pos[id]) > 1:
				fantasma_set[id] = fp[id]
	for id in mostra_pos:
		if nascoste.has(id):
			continue
		var al := 0.45 if fantasma_set.has(id) else 1.0
		_disegna_auto(id, mostra_pos[id], mostra_ang[id], al, id == scelta)
	# fantasmi: dove andranno le auto
	for id in fantasma_set:
		var c: int = fantasma_set[id]
		var da: Vector2 = mostra_pos[id]
		var a := pista.pos(c)
		draw_line(da, a, Color(UI.GIALLO, 0.85) if id == fantasma_aid else Color(1, 1, 1, 0.6), L * 0.08, true)
		_disegna_auto(id, a, _ang_cella(c), 0.9, id == fantasma_aid)
	# marcatori delle destinazioni
	for i in marcatori.size():
		var mk: Dictionary = marcatori[i]
		var p := pista.pos(mk["cella"])
		var su := i == marcatore_su
		var r := L * (0.62 if su else 0.5)
		draw_circle(p, r, Color(0, 0, 0, 0.7))
		draw_circle(p, r * 0.86, mk.get("col", UI.GIALLO) if not su else UI.BIANCO)
		var s := str(mk["n"])
		var px := int(r * 1.15)
		var w := UI.f_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		# il numero resta dritto rispetto allo schermo
		draw_set_transform(size / 2 + ((p - centro) * zoom).rotated(rot), 0, Vector2(zoom, zoom))
		draw_string(UI.f_forte, Vector2(-w / 2, px * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UI.NERO)
		draw_set_transform(size / 2 + (-centro * zoom).rotated(rot), rot, Vector2(zoom, zoom))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _disegna_zona() -> void:
	var z = m.st.get("zona")
	if z == null:
		return
	var a: int = z["a"]
	var b: int = z["b"]
	var n := pista.n
	for k in posmod(b - a, n) + 1:
		var s := posmod(a + k, n)
		for c in pista.settori[s]:
			if pista.pit(c):
				continue
			var poly := _poligono(c)
			if poly.size() >= 3:
				draw_colored_polygon(poly, Color(UI.GIALLO, 0.28))

func _poligono(c: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pista.caselle[c].get("poly", []):
		out.append(Vector2(float(q[0]) * pista.w, float(q[1]) * pista.h))
	return out

func _disegna_auto(id: int, p: Vector2, ang: float, alfa: float, scelto: bool) -> void:
	var a := m.auto(id)
	var L := _lato_cella()
	var t := UI.auto_tex(gioco, str(a["num"]))
	var lung := minf(pista.cella_lung * 0.9, pista.cella_larg * 0.86 * 2.25)
	var larg := lung / 2.25
	var o: int = proprietari.get(id, -1)
	draw_set_transform(size / 2 + ((p - centro) * zoom).rotated(rot), rot + ang, Vector2(zoom, zoom))
	# alone del colore del giocatore (auto giocatore) o del simbolo NPC
	if o >= 0:
		var col := UI.colore(o)
		draw_rect(Rect2(-lung * 0.56, -larg * 0.66, lung * 1.12, larg * 1.32), Color(col, 0.85 * alfa), true)
	elif a.get("icona", "") != "" and gioco == "GP" and a["tipo"] == "NS":
		var col := Color.html(Dati.ICONE_COL.get(a["icona"], "#ffffff"))
		draw_rect(Rect2(-lung * 0.54, -larg * 0.62, lung * 1.08, larg * 1.24), Color(col, 0.5 * alfa), false, L * 0.06)
	if scelto:
		draw_rect(Rect2(-lung * 0.62, -larg * 0.78, lung * 1.24, larg * 1.56), Color(UI.BIANCO, alfa), false, L * 0.08)
	if t != null:
		draw_texture_rect(t, Rect2(-lung / 2, -larg / 2, lung, larg), false, Color(1, 1, 1, alfa))
	else:
		draw_rect(Rect2(-lung / 2, -larg / 2, lung, larg), Color(0.8, 0.8, 0.8, alfa))
	# segnalino Rischio
	if int(a.get("rischio", 0)) > 0:
		var cc := UI.segnalino("GP", "close_call")
		var d := larg * 0.9
		draw_set_transform(size / 2 + ((p - centro) * zoom).rotated(rot), 0, Vector2(zoom, zoom))
		if cc:
			draw_texture_rect(cc, Rect2(lung * 0.25, -larg * 1.1, d, d), false, Color(1, 1, 1, alfa))
		if int(a["rischio"]) > 1:
			draw_string(UI.f_forte, Vector2(lung * 0.25 + d, -larg * 0.4), "x" + str(a["rischio"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(d * 0.8), UI.BIANCO)
	draw_set_transform(size / 2 + (-centro * zoom).rotated(rot), rot, Vector2(zoom, zoom))
