extends Control
## Grand Prix & Thunder Alley: menu, preparazione della gara, partita sullo schermo, TV con i telefoni, ospiti online.

const NOMI_IA := ["Nina Lauda", "Ayrton Sventa", "Jackie Sterzo", "Gilles Volante", "Michela Schiuma", "Nelson Pista",
	"Clay Rega", "Juan Manuel Fanghi", "Kimi Calma", "Lella Lombarda", "Tazio Nuvoletta", "Alberto Ascarica"]
const FORZE := ["Facile", "Media", "Forte"]
const VELOCITA := [0.6, 1.0, 1.8, 3.5]
const NOMI_VEL := ["Lenta", "Normale", "Veloce", "Lampo"]

var rete: Rete
var tav: Tavolo
var sfondo: TextureRect
var hud: Control          # barra, ordine di gara, mano, pannelli
var fin: Control          # finestre sopra a tutto
var schermata := ""
var modo := "locale"      # locale, tv, ospite, tutorial

var cfg := {"gioco": "GP", "pista": "bucketeyo", "giri": 3, "meteo": "asciutto", "griglia_casuale": false, "vel": 1, "posti": []}
var m: Motore
var ia: IA
var guida: Guida
var registro: Array = []
var storia: Array = []
var errore := ""
var salvata := ""

# scelta della mossa (umano)
var sel_carta := -1
var sel_auto := -1
var esiti: Array = []
var gruppi: Array = []    # destinazioni: [{cella, idx:[indici in esiti]}]
var sel_gruppo := -1
var sel_var := 0
var scarto_sel: Array = []
var box_dec := {}
var squadra_b := -1

var _pausa := 0.0
var _salva := 0.0
var _pubblica := 0.0
var _ultima_rich := ""
var _num_rich := 0
var _coperta_per := -1    # giocatore umano per cui si sono mostrate le carte
var _evento_aperto := 0.0
var _replay := false
var _pag_regole := 0
var _pag_diario := 0
var _finale_visto := false
var _remoti := {}         # tv/ospite: uid -> posto
var _opz_tel := {}        # opzioni calcolate per i telefoni: uid -> {...}
var _stato_ospite := {}
var _ospite_ultima := -1
var mio_posto := -1       # ospite: il mio posto
var url_stanza := ""
var _bordo_info := ""

# ---------------------------------------------------------------- avvio
func _ready() -> void:
	randomize()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UI.tema()
	Dati.carica()
	sfondo = TextureRect.new()
	sfondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sfondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sfondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sfondo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(sfondo)
	tav = Tavolo.new()
	tav.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	tav.visible = false
	add_child(tav)
	tav.auto_toccata.connect(_auto_toccata)
	tav.marcatore_toccato.connect(_marcatore)
	tav.sfondo_toccato.connect(func(): pass)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hud)
	fin = Control.new()
	fin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fin.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fin)
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento_rete)
	var t := rete.carica("grandprix_scelte")
	var j = JSON.parse_string(t) if t != "" else null
	if j is Dictionary:
		for k in j:
			cfg[k] = j[k]
		cfg["vel"] = int(cfg.get("vel", 1))
		cfg["giri"] = int(cfg.get("giri", 3))
	if cfg["posti"].is_empty():
		cfg["posti"] = _posti_base()
	_sistema_posti()
	salvata = rete.carica("grandprix_partita")
	get_viewport().size_changed.connect(_ridisegna)
	var q := rete.parametri()
	if q.has("s"):
		_entra_ospite(str(q["s"]))
	else:
		_splash()

func _posti_base() -> Array:
	var p := [{"nome": "Pilota", "tipo": "umano", "forza": 2, "squadra": 0, "uid": ""}]
	for k in 3:
		p.append({"nome": NOMI_IA[k], "tipo": "ia", "forza": 2, "squadra": k + 1, "uid": ""})
	return p

func _sistema_posti() -> void:
	var maxp := _max_posti()
	var p: Array = cfg["posti"]
	while p.size() < maxp:
		p.append({"nome": NOMI_IA[p.size() % NOMI_IA.size()], "tipo": "nessuno", "forza": 2, "squadra": p.size(), "uid": ""})
	for x in p:
		x["forza"] = int(x.get("forza", 2))
		x["squadra"] = int(x.get("squadra", 0))

func _max_posti() -> int:
	return 11 if cfg["gioco"] == "GP" else 7

func _salva_scelte() -> void:
	rete.salva("grandprix_scelte", JSON.stringify(cfg))

func _dim() -> Vector2:
	return get_viewport_rect().size

func _ridisegna() -> void:
	match schermata:
		"splash":
			_splash()
		"menu":
			_menu()
		"prepara":
			_prepara()
		"stanza":
			_stanza()
		"gioco":
			_hud()

func _sfondo(n: String) -> void:
	sfondo.texture = UI.img(n)
	sfondo.visible = true
	tav.visible = false

# ---------------------------------------------------------------- splash
func _splash() -> void:
	schermata = "splash"
	UI.svuota(hud)
	UI.svuota(fin)
	_sfondo("splash.webp")
	var W := _dim().x
	var H := _dim().y
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	b.pressed.connect(_menu)
	UI.metti(hud, b, Rect2(0, 0, W, H))
	var s := UI.titolo("Due giochi, una pista: corse a ruote scoperte e stock car", 34, UI.BIANCO)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(hud, s, Rect2(0, H - 230, W, 50))
	var t := UI.titolo("TOCCA PER ENTRARE AI BOX", 44, UI.GIALLO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(hud, t, Rect2(0, H - 150, W, 60))
	var tw := t.create_tween().set_loops()
	tw.tween_property(t, "modulate:a", 0.35, 0.8)
	tw.tween_property(t, "modulate:a", 1.0, 0.8)
	var c := UI.testo("Grand Prix e Thunder Alley di Jeff e Carla Horger, GMT Games. Versione digitale in italiano per la ludoteca.", 20, Color(1, 1, 1, .7), UI.f_testo)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(hud, c, Rect2(0, H - 60, W, 30))

# ---------------------------------------------------------------- menu
func _menu() -> void:
	schermata = "menu"
	m = null
	UI.svuota(hud)
	UI.svuota(fin)
	_sfondo("sfondo.webp")
	var W := _dim().x
	var H := _dim().y
	var lg := UI.quadro(UI.img("logo_gp.webp"), Vector2(520, 110))
	UI.metti(hud, lg, Rect2(W * .06, H * .08, 520, 110))
	var lt := UI.quadro(UI.img("logo_ta.webp"), Vector2(560, 112))
	UI.metti(hud, lt, Rect2(W * .06 - 20, H * .08 + 130, 560, 112))
	UI.metti(hud, UI.scacchi(520, 16, 2), Rect2(W * .06, H * .08 + 262, 520, 32))
	var sub := UI.paragrafo("Le corse di GMT Games sullo stesso tavolo: monoposto in Grand Prix, stock car in Thunder Alley. Carte, segnalini e piste originali, tutto in italiano.", 520, 24, Color(1, 1, 1, .85))
	UI.metti(hud, sub, Rect2(W * .06, H * .08 + 310, 520, 120))
	var x := W * .56
	var bw := minf(620.0, W * .38)
	var y := H * .12
	var voci := [
		["Nuova gara", func(): modo = "locale"; _prepara(), UI.ROSSO],
		["TV e telefoni (QR code)", func(): modo = "tv"; _prepara(), UI.BLU],
		["Entra in una gara con il codice", _chiedi_codice, UI.BLU],
		["Tutorial guidato", _avvia_tutorial, UI.VERDE],
		["Regolamento illustrato", func(): _apri_regole(0), Color(.25, .25, .3)],
	]
	if salvata != "":
		voci.insert(0, ["Riprendi la gara", func(): _riprendi(salvata), UI.ARANCIO])
	var bh := minf(92.0, (H * .78) / voci.size() - 14)
	for v in voci:
		var b := UI.bottone(v[0], v[1], bw, int(bh * .42), v[2])
		UI.metti(hud, b, Rect2(x, y, bw, bh))
		y += bh + 14
	var sv := UI.testo("Velocità delle animazioni", 22, UI.GRIGIO)
	UI.metti(hud, sv, Rect2(x, H - 120, bw, 30))
	var seg := UI.segmenti(NOMI_VEL, int(cfg["vel"]), func(i):
		cfg["vel"] = i
		_salva_scelte()
		_menu(), (bw - 18) / 4, 22)
	UI.metti(hud, seg, Rect2(x, H - 86, bw, 44))
	if errore != "":
		var e := UI.testo(errore, 24, UI.GIALLO)
		UI.metti(hud, e, Rect2(W * .06, H - 80, W * .45, 40))
		errore = ""

# ---------------------------------------------------------------- preparazione
func _prepara() -> void:
	schermata = "prepara"
	UI.svuota(hud)
	UI.svuota(fin)
	_sfondo("sfondo.webp")
	_sistema_posti()
	var W := _dim().x
	var H := _dim().y
	var mx := 28.0
	var colw := minf(W * .42, 820.0)
	# scelta del gioco: due riquadri con l'arte originale
	var tit := UI.fascia("PREPARA LA GARA" if modo != "tv" else "GARA SULLA TV CON I TELEFONI", 34)
	UI.metti(hud, tit, Rect2(mx, 18, colw, 54))
	var gw := (colw - 16) / 2
	var gh := minf(gw * .5, H * .16)
	for i in 2:
		var g := "GP" if i == 0 else "TA"
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		var on: bool = cfg["gioco"] == g
		var sb := UI.riquadro(Color(0, 0, 0, .3), UI.GIALLO if on else Color(1, 1, 1, .2), 5 if on else 2, 8, 0)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.pressed.connect(func():
			if cfg["gioco"] != g:
				cfg["gioco"] = g
				var info := Dati.pista_info(cfg["pista"])
				cfg["giri"] = Dati.giri_per(cfg["pista"], g)
				_sistema_posti()
				_conta_posti()
				_salva_scelte()
			_prepara())
		UI.metti(hud, b, Rect2(mx + i * (gw + 16), 86, gw, gh))
		var a := UI.quadro(UI.img("arte_gp.webp" if i == 0 else "arte_ta.webp"), Vector2(gw - 10, gh - 10), true)
		a.modulate = Color(1, 1, 1) if on else Color(.55, .55, .55)
		UI.metti(b, a, Rect2(5, 5, gw - 10, gh - 10))
		var lo := UI.quadro(UI.img("logo_gp.webp" if i == 0 else "logo_ta.webp"), Vector2(gw * .8, gh * .3))
		UI.metti(b, lo, Rect2(gw * .1, gh * .62, gw * .8, gh * .3))
	var info_g := "Monoposto: 2 auto per giocatore, NPC, gomme e meteo." if cfg["gioco"] == "GP" else "Stock car: squadre da 3 a 6 auto, usura temporanea e permanente."
	UI.metti(hud, UI.testo(info_g, 22, Color(1, 1, 1, .8), UI.f_testo), Rect2(mx, 92 + gh, colw, 32))
	# piste
	var py := 132 + gh
	UI.metti(hud, UI.testo("PISTA", 26, UI.GIALLO, UI.f_forte), Rect2(mx, py, 200, 34))
	var ncol := 3 if Dati.piste.size() <= 9 else 4
	var nrig := int(ceil(float(Dati.piste.size()) / ncol))
	var tw := (colw - (ncol - 1) * 12) / ncol
	var th := minf(tw * .62, (H - py - 250) / nrig - 34)
	tw = minf(tw, th / .62)
	var k := 0
	for p in Dati.piste:
		var pid: String = p["id"]
		var cx := mx + (k % ncol) * (tw + 12)
		var cy := py + 40 + (k / ncol) * (th + 40)
		var on: bool = cfg["pista"] == pid
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		var sb := UI.riquadro(Color(.05, .05, .06, .85), UI.GIALLO if on else Color(1, 1, 1, .15), 4 if on else 1, 6, 0)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func():
			cfg["pista"] = pid
			cfg["giri"] = Dati.giri_per(pid, cfg["gioco"])
			_salva_scelte()
			_prepara())
		UI.metti(hud, b, Rect2(cx, cy, tw, th + 32))
		var q := UI.quadro(load("res://assets/piste/mini/%s.webp" % pid), Vector2(tw - 8, th - 6))
		UI.metti(b, q, Rect2(4, 4, tw - 8, th - 6))
		var nm := UI.testo(p["nome"], UI.px_per(p["nome"], UI.f_forte, 19, tw - 12), UI.BIANCO if on else Color(1, 1, 1, .75), UI.f_forte)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.metti(b, nm, Rect2(6, th, tw - 12, 30))
		k += 1
	# giri, meteo, griglia
	var oy := py + 40 + nrig * (th + 40) + 4
	UI.metti(hud, UI.testo("GIRI", 24, UI.GIALLO, UI.f_forte), Rect2(mx, oy, 70, 44))
	var meno := UI.bottone2("-", func():
		cfg["giri"] = max(1, int(cfg["giri"]) - 1)
		_salva_scelte()
		_prepara(), 54, 26)
	UI.metti(hud, meno, Rect2(mx + 70, oy, 54, 44))
	var ng := UI.titolo(str(cfg["giri"]), 34, UI.BIANCO)
	ng.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(hud, ng, Rect2(mx + 128, oy, 50, 44))
	var piu := UI.bottone2("+", func():
		cfg["giri"] = min(8, int(cfg["giri"]) + 1)
		_salva_scelte()
		_prepara(), 54, 26)
	UI.metti(hud, piu, Rect2(mx + 182, oy, 54, 44))
	if cfg["gioco"] == "GP":
		UI.metti(hud, UI.testo("METEO", 24, UI.GIALLO, UI.f_forte), Rect2(mx + 270, oy, 90, 44))
		var sm := UI.segmenti(["Asciutto", "Bagnato", "A caso"], ["asciutto", "bagnato", "caso"].find(cfg["meteo"]), func(i):
			cfg["meteo"] = ["asciutto", "bagnato", "caso"][i]
			_salva_scelte()
			_prepara(), 120, 20)
		UI.metti(hud, sm, Rect2(mx + 360, oy, 380, 44))
	var gy := oy + 56
	UI.metti(hud, UI.testo("GRIGLIA", 24, UI.GIALLO, UI.f_forte), Rect2(mx, gy, 110, 44))
	var sg := UI.segmenti(["Regolamento", "Tutta a sorte"], 1 if cfg.get("griglia_casuale", false) else 0, func(i):
		cfg["griglia_casuale"] = i == 1
		_salva_scelte()
		_prepara(), 170, 20)
	UI.metti(hud, sg, Rect2(mx + 110, gy, 360, 44))
	# posti a destra
	_posti_tabella(Rect2(mx + colw + 36, 18, W - colw - mx * 2 - 36, H - 130))
	var via := UI.bottone("AL VIA!" if modo != "tv" else "APRI LA STANZA", _parti, 380, 36, UI.ROSSO)
	var n_ok := _conta_posti()
	via.disabled = n_ok < 2
	UI.metti(hud, via, Rect2(W - mx - 380, H - 96, 380, 76))
	var ind := UI.bottone2("Indietro", _menu, 200, 26)
	UI.metti(hud, ind, Rect2(mx + colw + 36, H - 96, 200, 76))
	if n_ok < 2:
		UI.metti(hud, UI.testo("Servono almeno due posti in gara", 22, UI.GIALLO), Rect2(mx + colw + 260, H - 82, 400, 44))

func _conta_posti() -> int:
	var n := 0
	for i in cfg["posti"].size():
		if i >= _max_posti():
			break
		if cfg["posti"][i]["tipo"] != "nessuno":
			n += 1
	return n

func _posti_tabella(r: Rect2) -> void:
	var p := UI.pannello_ctrl(UI.ROSSO)
	UI.metti(hud, p, r)
	var gp: bool = cfg["gioco"] == "GP"
	UI.metti(p, UI.testo("PILOTI E SCUDERIE", 28, UI.BIANCO, UI.f_titolo), Rect2(18, 10, 400, 40))
	var nota := "Umano: gioca su questo schermo" if modo == "locale" else "Umano: entra con il telefono dal QR code"
	UI.metti(p, UI.testo(nota, 20, UI.GRIGIO, UI.f_testo), Rect2(r.size.x - 470, 12, 450, 36))
	var maxp := _max_posti()
	var rh := minf(78.0, (r.size.y - 70) / maxp)
	var squadre: Array = Dati.SQUADRE_GP if gp else Dati.SQUADRE_TA
	for i in maxp:
		var ps: Dictionary = cfg["posti"][i]
		var y := 58 + i * rh
		var on: bool = ps["tipo"] != "nessuno"
		var riga := Panel.new()
		riga.add_theme_stylebox_override("panel", UI.riquadro(Color(1, 1, 1, .06 if on else .02), Color(UI.colore(i), .9 if on else .25), 0, 6, 0))
		UI.metti(p, riga, Rect2(12, y, r.size.x - 24, rh - 6))
		var bar := ColorRect.new()
		bar.color = UI.colore(i) if on else Color(.3, .3, .3)
		UI.metti(riga, bar, Rect2(0, 0, 8, rh - 6))
		var e := LineEdit.new()
		e.text = ps["nome"]
		e.max_length = 18
		e.add_theme_font_size_override("font_size", int(rh * .34))
		e.add_theme_font_override("font", UI.f_forte)
		e.add_theme_stylebox_override("normal", UI.riquadro(Color(0, 0, 0, .35), Color(1, 1, 1, .15), 1, 4, 6))
		e.add_theme_stylebox_override("focus", UI.riquadro(Color(0, 0, 0, .5), UI.GIALLO, 2, 4, 6))
		e.text_changed.connect(func(t): ps["nome"] = t; _salva_scelte())
		e.editable = on
		var ww := r.size.x - 24
		UI.metti(riga, e, Rect2(16, 5, ww * .2, rh - 16))
		var tipi := ["Umano", "IA", "Nessuno"]
		var ti := ["umano", "ia", "nessuno"].find(ps["tipo"])
		var seg := UI.segmenti(tipi, ti, func(j):
			ps["tipo"] = ["umano", "ia", "nessuno"][j]
			_salva_scelte()
			_prepara(), ww * .085, int(rh * .25))
		UI.metti(riga, seg, Rect2(24 + ww * .2, 5, ww * .27, rh - 16))
		if ps["tipo"] == "ia":
			var sf := UI.segmenti(FORZE, int(ps["forza"]) - 1, func(j):
				ps["forza"] = j + 1
				_salva_scelte()
				_prepara(), ww * .066, int(rh * .23))
			UI.metti(riga, sf, Rect2(32 + ww * .47, 5, ww * .21, rh - 16))
		if on:
			# scuderia: si cambia toccando
			var sq: Dictionary = squadre[int(ps["squadra"]) % squadre.size()]
			var bs := Button.new()
			bs.focus_mode = Control.FOCUS_NONE
			var col := Color.html(sq["col"])
			bs.add_theme_stylebox_override("normal", UI.riquadro(col.darkened(.35), col, 2, 6, 4))
			bs.add_theme_stylebox_override("hover", UI.riquadro(col.darkened(.15), UI.BIANCO, 2, 6, 4))
			bs.add_theme_stylebox_override("pressed", UI.riquadro(col.darkened(.5), UI.BIANCO, 2, 6, 4))
			bs.pressed.connect(func():
				ps["squadra"] = _squadra_libera(i, int(ps["squadra"]))
				_salva_scelte()
				_prepara())
			var bx := 40 + ww * .68
			UI.metti(riga, bs, Rect2(bx, 5, ww - bx - 8, rh - 16))
			var num := str(sq["auto"][0]) + "-" + str(sq["auto"][1])
			var ic := UI.auto_tex(cfg["gioco"], str(sq["auto"][0]))
			UI.metti(bs, UI.quadro(ic, Vector2((rh - 20) * 2, rh - 24)), Rect2(4, 2, (rh - 20) * 2, rh - 24))
			var nm := UI.testo(sq["nome"], UI.px_per(sq["nome"], UI.f_forte, int(rh * .26), ww - bx - 24 - (rh - 20) * 2), UI.BIANCO, UI.f_forte)
			UI.metti(bs, nm, Rect2((rh - 20) * 2 + 8, 0, ww - bx - (rh - 20) * 2 - 16, rh - 18))

func _squadra_libera(i: int, da: int) -> int:
	var n := Dati.SQUADRE_GP.size() if cfg["gioco"] == "GP" else Dati.SQUADRE_TA.size()
	var usate := {}
	for j in cfg["posti"].size():
		if j != i and j < _max_posti() and cfg["posti"][j]["tipo"] != "nessuno":
			usate[int(cfg["posti"][j]["squadra"]) % n] = true
	for k in range(1, n + 1):
		var s := (da + k) % n
		if not usate.has(s):
			return s
	return da

func _posti_gara() -> Array:
	var out := []
	var n := Dati.SQUADRE_GP.size() if cfg["gioco"] == "GP" else Dati.SQUADRE_TA.size()
	var usate := {}
	for i in min(cfg["posti"].size(), _max_posti()):
		var p: Dictionary = cfg["posti"][i].duplicate()
		if p["tipo"] == "nessuno":
			continue
		var s := int(p["squadra"]) % n
		while usate.has(s):
			s = (s + 1) % n
		usate[s] = true
		p["squadra"] = s
		p["colore"] = i
		out.append(p)
	return out

func _parti() -> void:
	if modo == "tv":
		_apri_stanza()
		return
	_avvia_gara(_posti_gara())

func _avvia_gara(posti: Array, seme := -1) -> void:
	var met: String = cfg["meteo"]
	if met == "caso":
		met = "bagnato" if randf() < 0.3 else "asciutto"
	m = Motore.new()
	m.nuova({"gioco": cfg["gioco"], "pista": cfg["pista"], "giri": cfg["giri"], "posti": posti, "meteo": met,
		"seme": seme if seme >= 0 else randi(), "opz": {"griglia_casuale": cfg.get("griglia_casuale", false)}})
	_inizia_partita()

func _inizia_partita() -> void:
	ia = IA.new(m)
	m.evento_ui.connect(_evento_motore)
	registro = []
	storia = [_istantanea()]
	_finale_visto = false
	_replay = false
	_coperta_per = -1
	_entra_gioco()

func _istantanea() -> PackedInt32Array:
	var p := PackedInt32Array()
	p.resize(m.st["auto"].size())
	for a in m.st["auto"]:
		p[a["id"]] = a["cella"] if m.in_gara(a) else -2
	return p

func _entra_gioco() -> void:
	schermata = "gioco"
	UI.svuota(fin)
	sfondo.visible = false
	tav.visible = true
	tav.velocita = VELOCITA[int(cfg["vel"])]
	tav.area = Rect2(316, 70, _dim().x - 326, _dim().y - 80)
	tav.imposta(m)
	_azzera_scelta()
	_pausa = 1.0
	_hud()
	if guida != null:
		guida.inizia(self)

# ---------------------------------------------------------------- chi decide
func _posto_di(g: int) -> Dictionary:
	return m.st["giocatori"][g]

## "io": umano su questo schermo, "ia", "remoto" (telefono o ospite), "attesa" (ospite: decide un altro)
func chi_decide(g: int) -> String:
	var gg := _posto_di(g)
	if modo == "ospite":
		return "io" if g == mio_posto else "attesa"
	if gg["tipo"] == "ia":
		return "ia"
	if modo == "tv" or (modo == "locale" and str(gg.get("id", "")) != ""):
		return "remoto" if str(gg.get("id", "")) != "" else "ia"
	return "io"

func _umani_locali() -> int:
	var n := 0
	for g in m.st["giocatori"]:
		if g["tipo"] == "umano" and str(g.get("id", "")) == "":
			n += 1
	return n

func richiesta() -> Variant:
	if m == null:
		return null
	return m.st["richiesta"]

# ---------------------------------------------------------------- ciclo
func _process(dt: float) -> void:
	if schermata != "gioco" or m == null:
		return
	if _evento_aperto > 0:
		_evento_aperto -= dt * tav.velocita
		if _evento_aperto <= 0:
			_chiudi_evento()
		return
	if modo == "ospite":
		return
	if _salva > 0:
		_salva -= dt
		if _salva <= 0:
			_scrivi_salvataggio()
	if _pubblica > 0:
		_pubblica -= dt
		if _pubblica <= 0:
			_pubblica_stato()
	if m.st["finita"]:
		if not _finale_visto and not tav.in_movimento():
			_finale_visto = true
			_fine_gara()
		return
	if tav.in_movimento() or fin.get_child_count() > 0:
		return
	var q = m.st["richiesta"]
	if q == null:
		return
	_controlla_nuova_richiesta(q)
	if guida != null and guida.blocca():
		return
	var chi := chi_decide(int(q.get("g", 0)))
	if chi == "ia":
		_pausa -= dt * tav.velocita
		var r := {}
		if q["tipo"] == "azione":
			# la IA pensa a pezzi, qualche millisecondo per fotogramma
			if _ia_rich != _num_rich:
				_ia_rich = _num_rich
				ia.prepara_azione(int(q["g"]))
			if not ia.lavora(12):
				return
			if _pausa > 0:
				return
			r = ia.risultato
			_ia_rich = -1
		else:
			if _pausa > 0:
				return
			r = ia.rispondi(q)
		_registra(q, r, "ia")
		m.rispondi(r)
		_pausa = 0.55 if q["tipo"] == "azione" else 0.25
		_dopo_risposta()

func _controlla_nuova_richiesta(q: Dictionary) -> void:
	var k := JSON.stringify(q) + str(m.st["segmento"]) + str(m.st["turno"])
	if k == _ultima_rich:
		return
	_ultima_rich = k
	_num_rich += 1
	_azzera_scelta()
	_pubblica = 0.05
	_hud()

func _dopo_risposta() -> void:
	storia.append(_istantanea())
	_salva = 0.8
	_pubblica = 0.1
	_hud()

func _registra(q: Dictionary, r: Dictionary, chi: String) -> void:
	var g: int = int(q.get("g", -1))
	var e := {"turno": m.st["turno"], "giro": m.giro_attuale(), "g": g, "chi": chi, "tipo": q["tipo"], "r": r}
	if g >= 0:
		e["forza"] = int(_posto_di(g).get("forza", 0))
	if q["tipo"] == "azione":
		var ord := m.ordine()
		var snap := []
		for id in ord:
			var a := m.auto(id)
			snap.append([a["num"], a["ctrl"], m.pista.s_of(a["cella"]), m.pista.l_of(a["cella"]), int(a["giri"]), m.n_usure(a), int(a["rischio"])])
		e["ordine"] = snap
		e["mano"] = _posto_di(g)["mano"].duplicate()
	registro.append(e)

func _evento_motore(e: Dictionary) -> void:
	match e.get("t", ""):
		"mossa":
			var ev: Dictionary = e.get("e", {})
			if ev.has("passi"):
				tav.anima(ev["passi"])
			if modo in ["tv", "locale"]:
				_ultima_mossa = {"n": _num_rich, "passi": ev.get("passi", []).map(func(x): return Array(x))}
		"evento":
			if guida == null or not guida.salta_eventi():
				_mostra_evento(int(e["id"]))
		"fine":
			pass

var _ultima_mossa := {}
var _ia_rich := -1

func _azzera_scelta() -> void:
	sel_carta = -1
	sel_auto = -1
	esiti = []
	gruppi = []
	sel_gruppo = -1
	sel_var = 0
	scarto_sel = []
	box_dec = {}
	squadra_b = -1
	if tav:
		tav.marcatori = []
		tav.fantasma = null
		tav.scelta = -1
		tav.evidenzia = []
		tav.guida_cella = -1
		tav.queue_redraw()

# ---------------------------------------------------------------- HUD
func _hud() -> void:
	if schermata != "gioco" or m == null:
		return
	UI.svuota(hud)
	_hud_interno()
	if guida != null and not m.st["finita"]:
		guida.mostra(self)

func _hud_interno() -> void:
	var W := _dim().x
	var H := _dim().y
	tav.area = Rect2(316, 70, W - 326, H - 80)
	_barra(W)
	_ordine_gara(H)
	var q = m.st["richiesta"]
	tav.evidenzia = []
	if m.st["finita"]:
		return
	if q == null:
		return
	var g: int = int(q.get("g", 0))
	var chi := chi_decide(g)
	_stato_turno(q, chi, W)
	if chi != "io":
		return
	# più umani sullo stesso schermo: si copre la mano finché il giocatore giusto non tocca
	if modo != "ospite" and _umani_locali() > 1 and _coperta_per != g and q["tipo"] in ["azione", "scarto", "box", "gomme"]:
		_copertina(g)
		return
	match q["tipo"]:
		"azione":
			_ui_azione(g, W, H)
		"gomme":
			_ui_gomme(g, W, H)
		"box":
			_ui_box(g, W, H)
		"scelta":
			_ui_scelta(q, W, H)
		"morbide":
			_ui_morbide(q, W, H)
		"squadra":
			_ui_squadra(q, W, H)
		"scarto":
			_ui_scarto(g, W, H)

func _barra(W: float) -> void:
	var p := Panel.new()
	var sb := UI.riquadro(Color(.06, .06, .07, .94), Color(0, 0, 0, 0), 0, 0, 0)
	sb.border_width_bottom = 3
	sb.border_color = UI.ROSSO if m.st["gioco"] == "GP" else UI.BLU
	p.add_theme_stylebox_override("panel", sb)
	UI.metti(hud, p, Rect2(0, 0, W, 66))
	var lo := UI.quadro(UI.img("logo_gp.webp" if m.st["gioco"] == "GP" else "logo_ta.webp"), Vector2(200, 44))
	UI.metti(p, lo, Rect2(10, 11, 200, 44))
	var giro := "GIRO %d / %d" % [m.giro_attuale(), m.st["giri"]]
	UI.metti(p, UI.titolo(giro, 38, UI.BIANCO), Rect2(226, 6, 230, 54))
	UI.metti(p, UI.testo("Turno %d" % m.st["turno"], 22, UI.GRIGIO, UI.f_forte), Rect2(452, 8, 100, 24))
	UI.metti(p, UI.testo(m.pista.nome, UI.px_per(m.pista.nome, UI.f_forte, 20, 220), UI.GRIGIO, UI.f_forte), Rect2(452, 32, 230, 24))
	var x := 690.0
	if m.st["gioco"] == "GP":
		var bag: bool = m.st["meteo"] == "bagnato"
		var mt := UI.segnalino("GP", "weather_b" if bag else "weather")
		UI.metti(p, UI.quadro(mt, Vector2(50, 50)), Rect2(x, 8, 50, 50))
		UI.metti(p, UI.testo("Bagnato" if bag else "Asciutto", 24, UI.BIANCO, UI.f_forte), Rect2(x + 56, 10, 110, 46))
		x += 170
	if m.st["zona"] != null:
		UI.metti(p, UI.testo("ZONA DI SICUREZZA", 24, UI.GIALLO, UI.f_titolo), Rect2(x, 10, 220, 46))
		x += 230
	# ultima carta Evento
	var ue = m.st.get("ultimo_evento")
	var bw := 128.0
	var bx := W - 4 * (bw + 8) - 10
	if ue != null:
		var be := Button.new()
		be.focus_mode = Control.FOCUS_NONE
		be.flat = true
		be.tooltip_text = "Ultima carta Evento"
		be.pressed.connect(func(): _mostra_evento(int(ue), false))
		UI.metti(p, be, Rect2(bx - 160, 4, 150, 58))
		UI.metti(be, UI.quadro(UI.carta_tex(m.st["gioco"], "eventi", int(ue)), Vector2(42, 58)), Rect2(0, 0, 42, 58))
		var nm: String = m.carta_evento(int(ue)).get("nome", "")
		UI.metti(be, UI.testo(nm, UI.px_per(nm, UI.f_forte, 20, 104), UI.BIANCO, UI.f_forte), Rect2(46, 4, 104, 50))
	var voci := [["Centra", func(): tav.inquadra()], ["Diario", _apri_diario], ["Regole", func(): _apri_regole(_pag_regole)], ["Menu", _menu_partita]]
	for i in voci.size():
		UI.metti(p, UI.bottone_barra(voci[i][0], voci[i][1], bw), Rect2(bx + i * (bw + 8), 11, bw, 44))

func _ordine_gara(H: float) -> void:
	var ord := m.ordine()
	var tutte := ord.duplicate()
	# in fondo chi ha finito o è fuori, per posizione
	var fuori := []
	for a in m.st["auto"]:
		if not m.in_gara(a):
			fuori.append(a)
	fuori.sort_custom(func(x, y): return int(x["pos"]) < int(y["pos"]))
	var w := 300.0
	var top := 76.0
	var n := tutte.size() + fuori.size()
	var rh := clampf((H - top - 20) / maxf(n, 1), 22, 40)
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.riquadro(Color(.05, .05, .06, .82), Color(1, 1, 1, .08), 1, 8, 0))
	UI.metti(hud, p, Rect2(8, top, w, rh * n + 10))
	var att := []
	var q = m.st["richiesta"]
	if q != null and q["tipo"] == "azione" and chi_decide(int(q["g"])) == "io":
		att = m.attivabili(int(q["g"]))
	var k := 0
	for id in tutte:
		_riga_auto(p, id, k, rh, w, att.has(id), str(k + 1))
		k += 1
	for a in fuori:
		var et := "%d" % int(a["pos"]) if a["stato"] == "finita" or a["stato"] == "arrivo" else "-"
		_riga_auto(p, a["id"], k, rh, w, false, et)
		k += 1

func _riga_auto(p: Control, id: int, k: int, rh: float, w: float, attivabile: bool, pos: String) -> void:
	var a := m.auto(id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	var col := Color(1, 1, 1, .0)
	if id == sel_auto:
		col = Color(UI.GIALLO, .35)
	elif attivabile:
		col = Color(UI.GIALLO, .12)
	var sb := UI.riquadro(col, Color(0, 0, 0, 0), 0, 4, 0)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", UI.riquadro(Color(1, 1, 1, .12), Color(0, 0, 0, 0), 0, 4, 0))
	b.add_theme_stylebox_override("pressed", sb)
	b.pressed.connect(func(): _auto_toccata(id))
	UI.metti(p, b, Rect2(4, 5 + k * rh, w - 8, rh - 2))
	var spento: bool = not m.in_gara(a)
	var fs := int(rh * .62)
	UI.metti(b, UI.testo(pos, fs, UI.GIALLO if not spento else UI.GRIGIO, UI.f_forte), Rect2(4, 0, 32, rh - 2))
	var o: int = int(a["ctrl"]) if a["tipo"] == "G" else -1
	var colg := ColorRect.new()
	colg.color = UI.colore(int(_posto_di(o).get("colore", o))) if o >= 0 else Color(.35, .35, .38)
	colg.mouse_filter = MOUSE_FILTER_IGNORE
	UI.metti(b, colg, Rect2(36, 3, 5, rh - 8))
	var t := UI.auto_tex(m.st["gioco"], str(a["num"]))
	var aw := (rh - 6) * 2.25
	var q := UI.quadro(t, Vector2(aw, rh - 6))
	if spento:
		q.modulate = Color(1, 1, 1, .4)
	UI.metti(b, q, Rect2(46, 2, aw, rh - 6))
	var x := 50 + aw
	var stato := ""
	match a["stato"]:
		"box":
			stato = "BOX"
		"fuori_pista":
			stato = "FUORI"
		"ritirata":
			stato = "RIT."
		"doppiata":
			stato = "DOPP."
		"finita", "arrivo":
			stato = "ARRIVO" if not a.get("squalif", false) else "SQUAL."
	if a.get("dopp", false) and stato == "":
		stato = "-1 GIRO"
	if stato != "":
		UI.metti(b, UI.testo(stato, int(rh * .5), UI.ARANCIO, UI.f_forte), Rect2(x, 0, 60, rh - 2))
		x += 58
	# segnalini usura (piccoli)
	var d := rh * .62
	var gioco: String = m.st["gioco"]
	for tipo in a["usura"]:
		for j in int(a["usura"][tipo]):
			if x + d > w - 10:
				break
			var ic := UI.segnalino(gioco, _icona_usura(gioco, tipo))
			UI.metti(b, UI.quadro(ic, Vector2(d, d)), Rect2(x, (rh - 2 - d) / 2, d, d))
			x += d * .8
	for j in int(a.get("rischio", 0)):
		if x + d > w - 10:
			break
		UI.metti(b, UI.quadro(UI.segnalino("GP", "close_call"), Vector2(d, d)), Rect2(x, (rh - 2 - d) / 2, d, d))
		x += d * .8
	if gioco == "GP" and a["tipo"] == "G" and x + d < w - 6:
		var gt := {"morbide": "tire_soft", "dure": "tire_hard", "bagnato": "tire_wet"}.get(a["gomme"], "tire_hard")
		UI.metti(b, UI.quadro(UI.segnalino("GP", gt), Vector2(d, d)), Rect2(w - 12 - d, (rh - 2 - d) / 2, d, d))

func _icona_usura(gioco: String, t: String) -> String:
	if gioco == "TA":
		match t:
			"gomme":
				return "temporary_tires"
			"cambio":
				return "permanent_transmission"
			"motore":
				return "permanent_engine"
	return Dati.ICONA_USURA.get(t, "close_call")

func _stato_turno(q: Dictionary, chi: String, W: float) -> void:
	var g: int = int(q.get("g", 0))
	var nome: String = _posto_di(g)["nome"]
	var t := ""
	match q["tipo"]:
		"azione":
			t = "Tocca a %s" % nome if nome != "Tu" else "Tocca a te"
		"gomme":
			t = "%s sceglie le gomme" % nome
		"box":
			t = "Soste ai box: decide %s" % nome
		"scelta":
			t = "%s deve scegliere" % nome
		"morbide":
			t = "%s: gomme morbide?" % nome
		"squadra":
			t = "%s: gioco di squadra" % nome
		"scarto":
			t = "%s scarta le carte" % nome
	if chi == "ia":
		t += " (IA)"
	elif chi == "remoto":
		t += " (sul telefono)"
	elif chi == "attesa":
		t += "..."
	var col := UI.colore(int(_posto_di(g).get("colore", g)))
	var lb := UI.fascia(t, 28, col.darkened(.25))
	var w := UI.f_titolo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 70
	UI.metti(hud, lb, Rect2((W - w) / 2 + 150, 74, w, 46))

func _copertina(g: int) -> void:
	var W := _dim().x
	var H := _dim().y
	var p := UI.pannello_ctrl(UI.colore(int(_posto_di(g).get("colore", g))))
	UI.metti(hud, p, Rect2(W / 2 - 360, H - 300, 720, 230))
	var t := UI.titolo("Tocca a %s" % _posto_di(g)["nome"], 46)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(p, t, Rect2(0, 20, 720, 60))
	UI.metti(p, UI.paragrafo("Le carte restano coperte finché il giocatore giusto non è davanti allo schermo.", 640, 22, UI.GRIGIO), Rect2(40, 86, 640, 60))
	var b := UI.bottone("Mostra le mie carte", func():
		_coperta_per = g
		_hud(), 360, 28)
	UI.metti(p, b, Rect2(180, 150, 360, 60))

# ---------------------------------------------------------------- scelta della mossa
func _ui_azione(g: int, W: float, H: float) -> void:
	var gg := _posto_di(g)
	var att := m.attivabili(g)
	tav.evidenzia = att if sel_auto < 0 else []
	tav.scelta = sel_auto
	# la mano: le carte sono i comandi
	var mano: Array = gg["mano"]
	var ch := clampf(H * .23, 180, 300)
	var cw := ch * 450.0 / 630.0
	var n := mano.size()
	var x_ini := 320.0
	var spazio := W - x_ini - 10
	var passo := minf(cw + 8, (spazio - cw) / maxf(n - 1, 1))
	var tot := passo * (n - 1) + cw
	var x0 := x_ini + (spazio - tot) / 2
	tav.area = Rect2(316, 70, W - 326, H - 70 - ch - 20)
	for i in n:
		var cid: int = mano[i]
		var su := cid == sel_carta
		var b := TextureButton.new()
		b.texture_normal = UI.carta_tex(m.st["gioco"], "corsa", cid)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = m.carta_corsa(cid).get("testo", "")
		b.pressed.connect(func(): _scegli_carta(cid))
		var y := H - ch - (30 if su else 8)
		UI.metti(hud, b, Rect2(x0 + i * passo, y, cw, ch))
		if passo < cw:
			# carte sovrapposte: passandoci sopra la carta si alza e si vede tutta
			var base_y := y
			b.mouse_entered.connect(func():
				b.z_index = 5
				b.position.y = base_y - 22)
			b.mouse_exited.connect(func():
				b.z_index = 0
				b.position.y = base_y)
		if su:
			var cornice := Panel.new()
			cornice.mouse_filter = MOUSE_FILTER_IGNORE
			cornice.add_theme_stylebox_override("panel", UI.riquadro(Color(0, 0, 0, 0), UI.GIALLO, 5, 10, 0))
			UI.metti(b, cornice, Rect2(-4, -4, cw + 8, ch + 8))
	# pannello di destra, sopra le carte
	var pw := 400.0
	var ph := 300.0 if (sel_auto >= 0 or sel_gruppo >= 0) else 200.0
	var p := UI.pannello_ctrl(UI.colore(int(gg.get("colore", g))))
	UI.metti(hud, p, Rect2(W - pw - 10, H - ch - 50 - ph, pw, ph))
	var y := 12.0
	var msg := ""
	if sel_carta < 0 and sel_auto < 0:
		msg = "Scegli una carta della mano e un'auto evidenziata in giallo (tua o NPC)."
	elif sel_carta < 0:
		msg = "Ora scegli la carta da giocare su %s." % m.nome_auto(sel_auto)
	elif sel_auto < 0:
		msg = "Ora tocca un'auto evidenziata: la carta si gioca su quella."
	elif gruppi.is_empty():
		msg = "Nessun movimento possibile."
	elif sel_gruppo < 0:
		msg = "Tocca un numero sulla pista: è dove arriverà l'auto. Passa sul numero per vedere l'anteprima."
	if sel_auto >= 0:
		var a := m.auto(sel_auto)
		var tit := m.nome_auto(sel_auto) + ("  NPC" if a["tipo"] != "G" else "")
		UI.metti(p, UI.titolo(tit, 32), Rect2(16, y, pw - 32, 40))
		var dett := "Usura %d" % m.n_usure(a)
		if m.penalita(a) > 0:
			dett += " (velocità -%d)" % m.penalita(a)
		if a["stato"] == "box":
			dett = "Ai box: esce con la velocità box della carta"
		elif a["stato"] == "fuori_pista":
			dett = "Fuori pista: rientra dal bordo esterno"
		UI.metti(p, UI.testo(dett, 22, UI.GRIGIO, UI.f_testo), Rect2(16, y + 40, pw - 32, 28))
		y += 72
	if msg != "":
		UI.metti(p, UI.paragrafo(msg, pw - 32, 22), Rect2(16, y, pw - 32, 90))
		y += 92
	if sel_gruppo >= 0:
		var gr: Dictionary = gruppi[sel_gruppo]
		var e: Dictionary = esiti[gr["idx"][sel_var]]
		var info := _descrivi_esito(e)
		UI.metti(p, UI.paragrafo(info, pw - 32, 22), Rect2(16, y, pw - 32, 70))
		y += 72
		if gr["idx"].size() > 1:
			var bv := UI.bottone2("Variante %d di %d" % [sel_var + 1, gr["idx"].size()], func():
				sel_var = (sel_var + 1) % gr["idx"].size()
				_anteprima()
				_hud(), pw - 32, 22)
			UI.metti(p, bv, Rect2(16, y, pw - 32, 44))
			y += 52
	# pulsanti in basso
	var by := ph - 64
	if sel_gruppo >= 0:
		UI.metti(p, UI.bottone("Conferma", _conferma_mossa, 220, 26, UI.VERDE), Rect2(pw - 236, by, 220, 52))
		UI.metti(p, UI.bottone2("Annulla", func(): _azzera_scelta(); _hud(), 140, 22), Rect2(16, by, 140, 52))
	else:
		var altre := []
		for x in m.azioni(g):
			if x["k"] == "passa":
				altre.append(["Passa", x])
		if sel_auto >= 0 and m.auto(sel_auto)["tipo"] == "G" and m.auto(sel_auto)["ctrl"] == g:
			altre.append(["Ritira l'auto", {"k": "ritira", "a": sel_auto}])
		var bx := 16.0
		for v in altre:
			var r: Dictionary = v[1]
			var b := UI.bottone2(v[0], func(): _invia_azione(r), 170, 22)
			UI.metti(p, b, Rect2(bx, by, 170, 52))
			bx += 182
		if sel_carta >= 0 or sel_auto >= 0:
			UI.metti(p, UI.bottone2("Annulla", func(): _azzera_scelta(); _hud(), 140, 22), Rect2(pw - 156, by, 140, 52))

func _descrivi_esito(e: Dictionary) -> String:
	var t := ""
	var spinte: int = int(e.get("spinte", 0))
	if spinte > 0:
		t += "Muove con sé %d auto. " % spinte
	else:
		t += "Muove da sola. "
	if int(e.get("cc", 0)) > 0:
		t += "Prende %d segnalino Rischio. " % int(e["cc"])
	t += str(e.get("nota", "")).strip_edges()
	if sel_carta >= 0 and sel_auto >= 0 and m.auto(sel_auto)["tipo"] == "G" and m.auto(sel_auto)["stato"] == "pista":
		var u: Array = m.carta_corsa(sel_carta).get("usura", [])
		if u.size() > 0:
			var nn := []
			for x in u:
				nn.append(UI.nome_usura(x))
			t += " Usura: " + ", ".join(nn) + "."
	return t

func _scegli_carta(cid: int) -> void:
	sel_carta = -1 if sel_carta == cid else cid
	_calcola()

func _auto_toccata(id: int) -> void:
	var q = richiesta()
	if q == null or schermata != "gioco":
		tav.inquadra_auto(id)
		return
	var g: int = int(q.get("g", 0))
	if chi_decide(g) != "io":
		return
	if q["tipo"] == "azione":
		if m.attivabili(g).has(id):
			sel_auto = -1 if sel_auto == id else id
			_calcola()
	elif q["tipo"] == "squadra":
		if q["altre"].has(id):
			squadra_b = id
			esiti = m.genera(id, -1, "squadra")
			_fai_gruppi()
			_hud()
	elif q["tipo"] == "scelta" and q.get("cosa", "") in ["usura", "togli"]:
		if q["opz"].has(id):
			_rispondi_umano({"a": id})

func _calcola() -> void:
	esiti = []
	gruppi = []
	sel_gruppo = -1
	sel_var = 0
	tav.fantasma = null
	if sel_carta >= 0 and sel_auto >= 0:
		esiti = m.genera(sel_auto, sel_carta)
		_fai_gruppi()
	else:
		tav.marcatori = []
	_hud()

func _fai_gruppi() -> void:
	gruppi = []
	var per := {}
	for i in esiti.size():
		var d: int = esiti[i]["dest"]
		if not per.has(d):
			per[d] = gruppi.size()
			gruppi.append({"cella": d, "idx": []})
		gruppi[per[d]]["idx"].append(i)
	tav.marcatori = []
	var celle := []
	for i in gruppi.size():
		tav.marcatori.append({"cella": gruppi[i]["cella"], "n": i + 1})
		celle.append(gruppi[i]["cella"])
	sel_gruppo = -1
	if celle.size() > 0 and sel_auto >= 0 and m.auto(sel_auto)["cella"] >= 0:
		celle.append(m.auto(sel_auto)["cella"])
	tav.mostra_celle(celle)
	tav.queue_redraw()

func _marcatore(i: int) -> void:
	sel_gruppo = i
	sel_var = 0
	_anteprima()
	_hud()

func _anteprima() -> void:
	if sel_gruppo < 0:
		tav.fantasma = null
		return
	var e: Dictionary = esiti[gruppi[sel_gruppo]["idx"][sel_var]]
	tav.fantasma = e["pos"]
	tav.fantasma_aid = int(e["aid"])
	tav.marcatore_su = sel_gruppo
	tav.queue_redraw()

func _conferma_mossa() -> void:
	var q = richiesta()
	if q == null or sel_gruppo < 0:
		return
	var e: Dictionary = esiti[gruppi[sel_gruppo]["idx"][sel_var]]
	match q["tipo"]:
		"azione":
			_invia_azione({"k": "carta", "c": sel_carta, "a": sel_auto, "sig": e["sig"]})
		"morbide":
			_rispondi_umano({"usa": true, "sig": e["sig"]})
		"squadra":
			_rispondi_umano({"b": squadra_b, "sig": e["sig"]})

func _invia_azione(r: Dictionary) -> void:
	_rispondi_umano(r)

func _rispondi_umano(r: Dictionary) -> void:
	var q = richiesta()
	if q == null:
		return
	tav.fantasma = null
	tav.marcatori = []
	if modo == "ospite":
		rete.azione("r", {"nr": int(_stato_ospite.get("nr", -1)), "r": r})
		_azzera_scelta()
		var W := _dim().x
		UI.svuota(hud)
		_barra(W)
		_ordine_gara(_dim().y)
		return
	_registra(q, r, "umano")
	if guida != null:
		guida.risposta(self, q, r)
	m.rispondi(r)
	_azzera_scelta()
	_dopo_risposta()

# ---------------------------------------------------------------- altre decisioni
func _finestra(w: float, h: float, accento := UI.ROSSO) -> Panel:
	var W := _dim().x
	var H := _dim().y
	var p := UI.pannello_ctrl(accento)
	UI.metti(hud, p, Rect2((W - w) / 2 + 150, (H - h) / 2 + 30, w, h))
	return p

func _ui_gomme(g: int, W: float, H: float) -> void:
	var gg := _posto_di(g)
	var auto: Array = gg["auto"]
	var p := _finestra(760, 216 + auto.size() * 100)
	UI.metti(p, UI.titolo("Gomme per la partenza", 38), Rect2(24, 14, 600, 50))
	var bag: bool = m.st["meteo"] == "bagnato"
	var t := "La pista è bagnata: si parte con le gomme da bagnato." if bag else "Le morbide danno una spinta in più una volta per giro ma si consumano. In gara devi cambiare tipo di gomme almeno una volta, o l'auto sarà squalificata."
	UI.metti(p, UI.paragrafo(t, 710, 21, UI.GRIGIO), Rect2(24, 62, 710, 84))
	if not box_dec.has("gomme"):
		box_dec["gomme"] = {}
		for i in auto.size():
			box_dec["gomme"][str(auto[i])] = "bagnato" if bag else ("morbide" if i == 0 else "dure")
	var y := 156.0
	for id in auto:
		var a := m.auto(id)
		UI.metti(p, UI.quadro(UI.auto_tex("GP", str(a["num"])), Vector2(180, 80)), Rect2(24, y, 180, 80))
		UI.metti(p, UI.titolo(m.nome_auto(id), 32), Rect2(214, y, 100, 80))
		if not bag:
			var scelte := ["morbide", "dure"]
			var sg := UI.segmenti(["Morbide", "Dure"], scelte.find(box_dec["gomme"][str(id)]), func(i):
				box_dec["gomme"][str(id)] = scelte[i]
				_hud(), 170, 24)
			UI.metti(p, sg, Rect2(330, y + 14, 360, 54))
		y += 100
	UI.metti(p, UI.bottone("Conferma", func(): _rispondi_umano({"gomme": box_dec["gomme"]}), 240, 28, UI.VERDE), Rect2(500, y + 10, 240, 60))

func _ui_box(g: int, W: float, H: float) -> void:
	var cand := []
	for id in _posto_di(g)["auto"]:
		var a := m.auto(id)
		if a["stato"] == "pista" and not m.pista.pit(a["cella"]):
			cand.append(id)
	var gp: bool = m.st["gioco"] == "GP"
	var rip: String = m.st.get("ripartenza", "")
	var rh := 150.0 if gp else 96.0
	var w := 1180.0 if gp else 900.0
	var p := _finestra(w, 170 + cand.size() * rh)
	var tt := "Soste ai box" + (" con bandiera gialla" if rip == "gialla" else (" con bandiera rossa" if rip == "rossa" else ""))
	UI.metti(p, UI.titolo(tt, 38), Rect2(24, 12, w - 48, 50))
	var spieg := ""
	if gp:
		spieg = "Ogni segnalino tolto fa arretrare l'auto nella corsia box: Gomme e Sospensioni 1 casella, Freni e Alettone 5, Cambio e Motore 10. Cambiare gomme costa almeno 2 caselle (gratis se ne spendi già 2)."
		if rip != "":
			spieg = "Con la ripartenza chi si ferma riparte in fondo al gruppo, senza perdere caselle."
	else:
		spieg = "Ai box si tolgono tutti i segnalini temporanei (Gomme, Sospensioni blu, Carrozzeria grigia, Carburante). Con bandiera verde l'auto arretra di 5 caselle; con bandiera gialla riparte in fondo al gruppo."
	UI.metti(p, UI.paragrafo(spieg, w - 48, 20, UI.GRIGIO), Rect2(24, 62, w - 48, 60))
	var y := 128.0
	for id in cand:
		var a := m.auto(id)
		var k := str(id)
		var forz = a.get("box_forzato")
		if not box_dec.has(k):
			box_dec[k] = {"box": forz != null, "togli": [], "gomme": ""}
			for t in a["usura"]:
				if gp and Dati.DURATA_GP.get(t, 0) > 0:
					box_dec[k]["togli"].append(t)
		var d: Dictionary = box_dec[k]
		var riga := Panel.new()
		riga.add_theme_stylebox_override("panel", UI.riquadro(Color(1, 1, 1, .05), Color(0, 0, 0, 0), 0, 6, 0))
		UI.metti(p, riga, Rect2(16, y, w - 32, rh - 10))
		UI.metti(riga, UI.quadro(UI.auto_tex(m.st["gioco"], str(a["num"])), Vector2(140, 62)), Rect2(8, 8, 140, 62))
		UI.metti(riga, UI.titolo(m.nome_auto(id), 30), Rect2(156, 8, 90, 62))
		var sb := UI.segmenti(["Resta in pista", "Ai box"], 1 if d["box"] else 0, func(i):
			d["box"] = i == 1
			_hud(), 160, 22)
		UI.metti(riga, sb, Rect2(250, 14, 340, 50))
		if forz != null:
			UI.metti(riga, UI.testo("Sosta obbligatoria", 22, UI.GIALLO, UI.f_forte), Rect2(600, 14, 220, 50))
		var x := 600.0 if forz == null else 820.0
		if not gp:
			var tmp := []
			for t in Dati.TEMP_TA:
				if int(a["usura"].get(t, 0)) > 0:
					tmp.append("%s x%d" % [UI.nome_usura(t), int(a["usura"][t])])
			UI.metti(riga, UI.testo("Temporanei: " + (", ".join(tmp) if tmp.size() > 0 else "nessuno"), 20, UI.BIANCO, UI.f_testo), Rect2(x, 14, w - x - 40, 50))
		else:
			# usure da togliere
			var xx := 156.0
			var yy := 78.0
			for t in a["usura"]:
				if Dati.DURATA_GP.get(t, 0) <= 0:
					continue
				var on: bool = d["togli"].has(t)
				var lab := "%s x%d (%d)" % [UI.nome_usura(t), int(a["usura"][t]), Dati.DURATA_GP[t] * int(a["usura"][t])]
				var bt := UI.bottone2(lab, func():
					if d["togli"].has(t):
						d["togli"].erase(t)
					else:
						d["togli"].append(t)
					d["box"] = true
					_hud(), 200, 18, on)
				UI.metti(riga, bt, Rect2(xx, yy, 200, 46))
				xx += 208
			var gopz := ["", "morbide", "dure", "bagnato"]
			var gnomi := ["Stesse gomme", "Morbide", "Dure", "Bagnato"]
			var sg := UI.segmenti(gnomi, gopz.find(d["gomme"]), func(i):
				d["gomme"] = gopz[i]
				if i > 0:
					d["box"] = true
				_hud(), 120, 18)
			UI.metti(riga, sg, Rect2(w - 32 - 520, 78, 510, 46))
			var att := "Gomme: %s%s" % [a["gomme"], "" if a["cambiate"] else "  (cambio obbligatorio non ancora fatto)"]
			UI.metti(riga, UI.testo(att, 18, UI.GRIGIO, UI.f_testo), Rect2(x, 52, w - x - 40, 24))
			if d["box"]:
				var costo := 0
				for t in d["togli"]:
					costo += Dati.DURATA_GP[t] * int(a["usura"].get(t, 0))
				if d["gomme"] != "" and d["gomme"] != a["gomme"]:
					costo = max(costo, 2)
				if rip == "":
					UI.metti(riga, UI.testo("Arretra di %d caselle" % costo, 22, UI.GIALLO, UI.f_forte), Rect2(x, 14, 260, 40))
		y += rh
	UI.metti(p, UI.bottone("Conferma", func(): _rispondi_umano({"auto": box_dec}), 240, 28, UI.VERDE), Rect2(w - 264, y + 6, 240, 58))

func _ui_scelta(q: Dictionary, W: float, H: float) -> void:
	var p := _finestra(820, 300)
	UI.metti(p, UI.paragrafo(q.get("testo", "Scegli"), 770, 26), Rect2(24, 18, 770, 90))
	if q.get("cosa", "") == "meteo":
		UI.metti(p, UI.bottone("Ai box a cambiare", func(): _rispondi_umano({"v": "box"}), 360, 26, UI.BLU), Rect2(24, 180, 360, 64))
		UI.metti(p, UI.bottone2("Resto fuori: penalità", func(): _rispondi_umano({"v": "penalita"}), 360, 24), Rect2(420, 180, 360, 64))
		return
	tav.evidenzia = q["opz"]
	var x := 24.0
	for id in q["opz"]:
		var b := UI.bottone2(m.nome_auto(id), func(): _rispondi_umano({"a": id}), 150, 26)
		UI.metti(p, b, Rect2(x, 180, 150, 64))
		x += 162
	UI.metti(p, UI.testo("Oppure tocca l'auto sulla pista", 20, UI.GRIGIO, UI.f_testo), Rect2(24, 120, 600, 40))

func _ui_morbide(q: Dictionary, W: float, H: float) -> void:
	if esiti.is_empty() and sel_gruppo < 0:
		esiti = m.genera(int(q["a"]), int(q["c"]), "morbide")
		_fai_gruppi()
	tav.scelta = int(q["a"])
	var p := UI.pannello_ctrl(UI.VERDE)
	UI.metti(hud, p, Rect2(W - 430, H - 330, 420, 320))
	UI.metti(p, UI.titolo("Gomme morbide", 34), Rect2(16, 10, 380, 44))
	var vb: int = int(m.carta_corsa(int(q["c"])).get("box", 0))
	UI.metti(p, UI.paragrafo("Una volta per giro puoi muovere ancora %s di %d caselle (velocità box della carta), in movimento solitario. L'auto prende un segnalino Gomme." % [m.nome_auto(int(q["a"])), vb], 388, 21), Rect2(16, 58, 388, 120))
	if sel_gruppo >= 0:
		UI.metti(p, UI.bottone("Conferma", _conferma_mossa, 200, 26, UI.VERDE), Rect2(204, 250, 200, 54))
	else:
		UI.metti(p, UI.testo("Tocca un numero sulla pista", 22, UI.GIALLO, UI.f_forte), Rect2(16, 186, 388, 40))
	UI.metti(p, UI.bottone2("Non usarle", func(): _rispondi_umano({"usa": false}), 180, 22), Rect2(16, 250, 180, 54))

func _ui_squadra(q: Dictionary, W: float, H: float) -> void:
	tav.evidenzia = q["altre"] if squadra_b < 0 else []
	tav.scelta = squadra_b
	var p := UI.pannello_ctrl(UI.BLU)
	UI.metti(hud, p, Rect2(W - 430, H - 320, 420, 310))
	UI.metti(p, UI.titolo("Gioco di squadra", 34), Rect2(16, 10, 380, 44))
	var t := "Scegli un'altra tua auto: avanzerà di 3 caselle in scia." if squadra_b < 0 else "Tocca un numero sulla pista per %s." % m.nome_auto(squadra_b)
	UI.metti(p, UI.paragrafo(t, 388, 22), Rect2(16, 58, 388, 90))
	if sel_gruppo >= 0:
		UI.metti(p, UI.bottone("Conferma", _conferma_mossa, 200, 26, UI.VERDE), Rect2(204, 240, 200, 54))
	UI.metti(p, UI.bottone2("Rinuncia", func(): _rispondi_umano({"b": -1}), 180, 22), Rect2(16, 240, 180, 54))

func _ui_scarto(g: int, W: float, H: float) -> void:
	var mano: Array = _posto_di(g)["mano"]
	var n := mano.size()
	var ch := clampf(H * .30, 200, 330)
	var cw := ch * 450.0 / 630.0
	var w := maxf(700.0, n * (cw + 12) + 60)
	w = minf(w, W - 360)
	var passo := minf(cw + 12, (w - 60 - cw) / maxf(n - 1, 1))
	var p := _finestra(w, ch + 220, UI.GIALLO)
	UI.metti(p, UI.titolo("Fine turno: vuoi scartare?", 36), Rect2(24, 12, w - 48, 48))
	UI.metti(p, UI.testo("Tocca le carte da scartare; poi pescherai fino a riempire la mano.", 21, UI.GRIGIO, UI.f_testo), Rect2(24, 60, w - 48, 30))
	for i in n:
		var cid: int = mano[i]
		var on := scarto_sel.has(cid)
		var b := TextureButton.new()
		b.texture_normal = UI.carta_tex(m.st["gioco"], "corsa", cid)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.focus_mode = Control.FOCUS_NONE
		b.modulate = Color(1, 1, 1, .45) if on else Color.WHITE
		b.pressed.connect(func():
			if scarto_sel.has(cid):
				scarto_sel.erase(cid)
			else:
				scarto_sel.append(cid)
			_hud())
		UI.metti(p, b, Rect2(30 + i * passo, 100, cw, ch))
		if on:
			var x := UI.testo("SCARTA", 30, UI.ROSSO, UI.f_titolo)
			x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UI.metti(b, x, Rect2(0, ch / 2 - 20, cw, 40))
	var tb := "Scarta %d carte" % scarto_sel.size() if scarto_sel.size() > 0 else "Tengo tutte le carte"
	UI.metti(p, UI.bottone(tb, func(): _rispondi_umano({"carte": scarto_sel.duplicate()}), 320, 26, UI.VERDE), Rect2(w - 344, ch + 130, 320, 62))

# ---------------------------------------------------------------- carta evento
func _mostra_evento(eid: int, auto_chiudi := true) -> void:
	UI.svuota(fin)
	var W := _dim().x
	var H := _dim().y
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, .82)
	velo.mouse_filter = MOUSE_FILTER_STOP
	velo.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.pressed:
			_chiudi_evento())
	UI.metti(fin, velo, Rect2(0, 0, W, H))
	var ch := H * .66
	var cw := ch * 450.0 / 630.0
	var c := UI.quadro(UI.carta_tex(m.st["gioco"], "eventi", eid), Vector2(cw, ch))
	UI.metti(fin, c, Rect2(W / 2 - cw - 20, (H - ch) / 2, cw, ch))
	var ev := m.carta_evento(eid)
	var x := W / 2 + 20
	var tit := UI.fascia("CARTA EVENTO", 30, UI.GIALLO.darkened(.1))
	UI.metti(fin, tit, Rect2(x, (H - ch) / 2, 360, 48))
	UI.metti(fin, UI.titolo(ev.get("nome", ""), 54), Rect2(x, (H - ch) / 2 + 60, W / 2 - 60, 70))
	var band: String = ev.get("bandiera", "verde")
	var nb := {"verde": "Bandiera verde: si continua", "gialla": "Bandiera gialla", "giallorossa": "Bandiera a strisce gialle e rosse: zona di sicurezza",
		"doppia gialla": "Doppia gialla: ripartenza lanciata", "rossa": "Bandiera rossa", "nera": "Bandiera nera: ritiro", "neroarancio": "Bandiera nera con disco arancio: ai box"}
	UI.metti(fin, UI.testo(nb.get(band, band), 26, UI.GIALLO, UI.f_forte), Rect2(x, (H - ch) / 2 + 134, W / 2 - 60, 40))
	UI.metti(fin, UI.paragrafo(ev.get("testo", ""), minf(W / 2 - 80, 700), 26), Rect2(x, (H - ch) / 2 + 184, minf(W / 2 - 80, 700), ch - 260))
	# cosa è successo (ultime righe del diario dopo l'evento)
	var log: Array = m.st["log"]
	var da := log.size() - 1
	while da > 0 and not str(log[da]).begins_with("Evento:"):
		da -= 1
	var righe := log.slice(da + 1, mini(log.size(), da + 5))
	if righe.size() > 0:
		UI.metti(fin, UI.paragrafo("\n".join(righe), minf(W / 2 - 80, 700), 22, UI.GRIGIO), Rect2(x, (H + ch) / 2 - 150, minf(W / 2 - 80, 700), 150))
	UI.metti(fin, UI.testo("Tocca per continuare", 22, Color(1, 1, 1, .6), UI.f_testo), Rect2(x, (H + ch) / 2 - 10, 400, 30))
	_evento_aperto = 4.5 if auto_chiudi else 9999.0
	if guida != null:
		_evento_aperto = 9999.0

func _chiudi_evento() -> void:
	_evento_aperto = 0
	UI.svuota(fin)
	_hud()

# ---------------------------------------------------------------- finestre
func _velo() -> Panel:
	UI.svuota(fin)
	var W := _dim().x
	var H := _dim().y
	var v := ColorRect.new()
	v.color = Color(0, 0, 0, .65)
	v.mouse_filter = MOUSE_FILTER_STOP
	UI.metti(fin, v, Rect2(0, 0, W, H))
	var p := UI.pannello_ctrl(UI.ROSSO)
	return p

func _menu_partita() -> void:
	var W := _dim().x
	var H := _dim().y
	var p := _velo()
	UI.metti(fin, p, Rect2(W / 2 - 330, H / 2 - 330, 660, 660))
	UI.metti(p, UI.titolo("Pausa ai box", 46), Rect2(30, 16, 600, 60))
	var voci := [["Torna alla gara", func(): UI.svuota(fin); _hud()],
		["Regolamento", func(): _apri_regole(_pag_regole)],
		["Salva ed esci al menu", func():
			_scrivi_salvataggio()
			if modo == "tv":
				rete.chiudi()
			guida = null
			salvata = rete.carica("grandprix_partita")
			_menu()],
		["Abbandona la gara", func():
			rete.salva("grandprix_partita", "")
			salvata = ""
			guida = null
			if modo in ["tv", "ospite"]:
				rete.chiudi()
			_menu()]]
	if modo == "tv" and url_stanza != "":
		voci.insert(1, ["Mostra il QR code", _mostra_qr])
	if rete.web:
		voci.append(["Schermo intero", func(): rete.schermo_intero()])
	var y := 96.0
	for v in voci:
		UI.metti(p, UI.bottone(v[0], v[1], 560, 28, UI.ROSSO if v == voci[0] else Color(.25, .25, .3)), Rect2(50, y, 560, 64))
		y += 76
	UI.metti(p, UI.testo("Velocità delle animazioni", 22, UI.GRIGIO), Rect2(50, y + 4, 400, 30))
	var seg := UI.segmenti(NOMI_VEL, int(cfg["vel"]), func(i):
		cfg["vel"] = i
		tav.velocita = VELOCITA[i]
		_salva_scelte()
		_menu_partita(), 132, 22)
	UI.metti(p, seg, Rect2(50, y + 38, 560, 44))

func _apri_diario() -> void:
	var W := _dim().x
	var H := _dim().y
	var p := _velo()
	var w := minf(1100.0, W - 100)
	var h := H - 120
	UI.metti(fin, p, Rect2((W - w) / 2, 60, w, h))
	UI.metti(p, UI.titolo("Diario di gara", 42), Rect2(24, 12, 500, 54))
	var log: Array = m.st["log"]
	var per := int((h - 160) / 32)
	var pagine := maxi(1, int(ceil(float(log.size()) / per)))
	_pag_diario = clampi(_pag_diario, 0, pagine - 1)
	# pagina 0 = le righe più recenti
	var fine_i := log.size() - _pag_diario * per
	var ini := maxi(0, fine_i - per)
	var y := 76.0
	for i in range(ini, fine_i):
		var t: String = log[i]
		var col := UI.GIALLO if t.begins_with("—") or t.begins_with("Evento") else UI.BIANCO
		UI.metti(p, UI.testo(t, UI.px_per(t, UI.f_testo, 22, w - 48), col, UI.f_testo), Rect2(24, y, w - 48, 30))
		y += 32
	UI.metti(p, UI.bottone2("Più vecchie", func(): _pag_diario += 1; _apri_diario(), 200, 22), Rect2(24, h - 70, 200, 54)).disabled = _pag_diario >= pagine - 1
	UI.metti(p, UI.bottone2("Più recenti", func(): _pag_diario -= 1; _apri_diario(), 200, 22), Rect2(236, h - 70, 200, 54)).disabled = _pag_diario <= 0
	UI.metti(p, UI.bottone("Chiudi", func(): _pag_diario = 0; UI.svuota(fin); _hud(), 200, 26), Rect2(w - 224, h - 70, 200, 54))

func _apri_regole(pag: int) -> void:
	var W := _dim().x
	var H := _dim().y
	var p := _velo()
	UI.metti(fin, p, Rect2(30, 20, W - 60, H - 40))
	_pag_regole = clampi(pag, 0, Regole.pagine().size() - 1)
	Regole.disegna(p, Vector2(W - 60, H - 40), _pag_regole, func(k): _apri_regole(k), func():
		UI.svuota(fin)
		if schermata == "gioco":
			_hud())

func _mostra_qr() -> void:
	var W := _dim().x
	var H := _dim().y
	var p := _velo()
	UI.metti(fin, p, Rect2(W / 2 - 330, H / 2 - 400, 660, 800))
	var q := QR.new()
	q.dati = rete.qr(url_stanza)
	UI.metti(p, q, Rect2(70, 40, 520, 520))
	var c := UI.titolo(" ".join(rete.codice.split("")), 80)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(p, c, Rect2(0, 570, 660, 100))
	UI.metti(p, UI.bottone("Chiudi", func(): UI.svuota(fin); _hud(), 220, 26), Rect2(220, 700, 220, 60))

# ---------------------------------------------------------------- fine gara
func _fine_gara() -> void:
	_scrivi_salvataggio()
	if guida != null:
		guida.fine(self)
	var W := _dim().x
	var H := _dim().y
	UI.svuota(hud)
	_barra(W)
	var p := _velo()
	var w := minf(1500.0, W - 80)
	var h := H - 140
	UI.metti(fin, p, Rect2((W - w) / 2, 90, w, h))
	UI.metti(p, UI.scacchi(w - 20, 16, 2), Rect2(10, 10, w - 20, 32))
	UI.metti(p, UI.titolo("Bandiera a scacchi!", 52), Rect2(30, 48, w - 60, 66))
	var cl := m.classifica()
	# classifica dei giocatori
	var y := 124.0
	var lw := w * .42
	UI.metti(p, UI.testo("CAMPIONATO PILOTI", 26, UI.GIALLO, UI.f_forte), Rect2(30, y, lw, 34))
	y += 40
	var k := 1
	for i in cl:
		var g: Dictionary = m.st["giocatori"][i]
		var col := UI.colore(int(g.get("colore", i)))
		var r := Panel.new()
		r.add_theme_stylebox_override("panel", UI.riquadro(Color(col, .25), col, 2, 6, 0))
		UI.metti(p, r, Rect2(30, y, lw, 54))
		UI.metti(r, UI.titolo(str(k), 34, UI.GIALLO), Rect2(12, 0, 40, 54))
		var nome: String = g["nome"] + ("  (IA)" if g["tipo"] == "ia" else "")
		UI.metti(r, UI.testo(nome, UI.px_per(nome, UI.f_forte, 30, lw - 200), UI.BIANCO, UI.f_forte), Rect2(56, 0, lw - 200, 54))
		UI.metti(r, UI.titolo("%d pt" % int(g["punti"]), 34), Rect2(lw - 130, 0, 120, 54))
		y += 62
		k += 1
	# podio
	var lista0 := []
	for a in m.st["auto"]:
		if int(a["pos"]) >= 1 and int(a["pos"]) <= 3 and not a.get("squalif", false):
			lista0.append(a)
	lista0.sort_custom(func(a1, a2): return int(a1["pos"]) < int(a2["pos"]))
	var py := y + 20
	if py + 260 < h - 100:
		UI.metti(p, UI.testo("PODIO", 26, UI.GIALLO, UI.f_forte), Rect2(30, py, lw, 34))
		var alt := [150.0, 110.0, 80.0]
		var ord_x := [1, 0, 2]
		var bw0 := lw / 3
		for k2 in lista0.size():
			var a: Dictionary = lista0[k2]
			var cx: float = 30 + ord_x[k2] * bw0
			var base := py + 250
			var col_p := Panel.new()
			col_p.add_theme_stylebox_override("panel", UI.riquadro([UI.GIALLO, UI.GRIGIO, UI.ARANCIO][k2].darkened(.3), Color(1, 1, 1, .3), 1, 4, 0))
			UI.metti(p, col_p, Rect2(cx + 8, base - alt[k2], bw0 - 16, alt[k2]))
			var nn := UI.titolo(str(k2 + 1), 44)
			nn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UI.metti(col_p, nn, Rect2(0, 6, bw0 - 16, 54))
			var aw := bw0 - 30
			UI.metti(p, UI.quadro(UI.auto_tex(m.st["gioco"], str(a["num"])), Vector2(aw, aw / 2.25)), Rect2(cx + 15, base - alt[k2] - aw / 2.25 - 6, aw, aw / 2.25))
	# ordine d'arrivo
	var x2 := 60 + lw
	var w2 := w - x2 - 30
	UI.metti(p, UI.testo("ORDINE D'ARRIVO", 26, UI.GIALLO, UI.f_forte), Rect2(x2, 124, w2, 34))
	var lista := []
	for a in m.st["auto"]:
		lista.append(a)
	lista.sort_custom(func(a1, a2): return int(a1["pos"]) < int(a2["pos"]))
	var nrig := mini(lista.size(), 24)
	var col_n := 2 if nrig > 12 else 1
	var per_col := int(ceil(float(nrig) / col_n))
	var rh := minf(36.0, (h - 300) / per_col)
	for i in nrig:
		var a: Dictionary = lista[i]
		var cx := x2 + (i / per_col) * (w2 / col_n)
		var cy := 166 + (i % per_col) * rh
		var t := "%s  %s" % [str(a["pos"]) if not a.get("squalif", false) else "SQ", m.nome_auto(a["id"])]
		var o: int = int(a["ctrl"]) if a["tipo"] == "G" else -1
		var cc := UI.colore(int(_posto_di(o).get("colore", o))) if o >= 0 else UI.GRIGIO
		UI.metti(p, UI.testo(t, int(rh * .62), cc, UI.f_forte), Rect2(cx, cy, 140, rh))
		var ex := ""
		if a["tipo"] == "G":
			ex = "%d pt" % int(a.get("punti", 0))
		if a["stato"] != "finita":
			ex += " " + str(a["stato"])
		UI.metti(p, UI.testo(ex, int(rh * .55), UI.BIANCO, UI.f_testo), Rect2(cx + 140, cy, w2 / col_n - 150, rh))
	var by := h - 84
	var bb := [["Rivedi la gara", _rivedi, UI.BLU], ["Scarica il LOG", _scarica_log, Color(.25, .25, .3)], ["Nuova gara", func(): UI.svuota(fin); _prepara() if guida == null else _menu(), UI.ROSSO], ["Menu", func(): guida = null; UI.svuota(fin); _menu(), Color(.25, .25, .3)]]
	var bw := (w - 60 - 3 * 16) / 4
	for i in bb.size():
		UI.metti(p, UI.bottone(bb[i][0], bb[i][1], bw, 26, bb[i][2]), Rect2(30 + i * (bw + 16), by, bw, 62))
	rete.salva("grandprix_partita", "")
	salvata = ""

func _rivedi() -> void:
	UI.svuota(fin)
	UI.svuota(hud)
	var W := _dim().x
	_barra(W)
	_replay = true
	tav.finisci_animazioni()
	# torna alla griglia e rigioca tutto di seguito, senza fermarsi fra un turno e l'altro
	var ini: PackedInt32Array = storia[0]
	tav.nascoste.clear()
	for id in ini.size():
		if ini[id] >= 0:
			tav.mostra_pos[id] = m.pista.pos(ini[id])
			tav.mostra_ang[id] = tav._ang_cella(ini[id])
	tav.velocita = 5.0
	for i in range(1, storia.size()):
		tav.anima([storia[i]])
	var b := UI.bottone("Fine replay", func():
		tav.finisci_animazioni()
		tav.velocita = VELOCITA[int(cfg["vel"])]
		_finale_visto = false, 260, 26)
	UI.metti(hud, b, Rect2(W - 280, _dim().y - 80, 260, 60))

func _scarica_log() -> void:
	var d := {"gioco": m.st["gioco"], "pista": m.st["pista"], "giri": m.st["giri"], "seme": m.st["seme"],
		"giocatori": m.st["giocatori"].map(func(g): return {"nome": g["nome"], "tipo": g["tipo"], "forza": g["forza"], "punti": g["punti"]}),
		"arrivo": m.st["auto"].map(func(a): return {"num": a["num"], "ctrl": a["ctrl"], "tipo": a["tipo"], "pos": a["pos"], "stato": a["stato"], "usura": a["usura"]}),
		"decisioni": registro, "diario": m.st["log"]}
	var nome := "grandprix_%s_%s.json" % [m.st["pista"], Time.get_datetime_string_from_system().replace(":", "-")]
	var dove := rete.scarica(nome, JSON.stringify(d, " "))
	if dove != "":
		errore = "LOG salvato in " + dove

# ---------------------------------------------------------------- salvataggi
func _scrivi_salvataggio() -> void:
	if m == null or guida != null or modo == "ospite":
		return
	if m.st["finita"]:
		return
	var d := {"st": m.st, "modo": modo, "cfg": cfg, "registro": registro.slice(-400), "stanza": rete.codice}
	salvata = JSON.stringify(d)
	rete.salva("grandprix_partita", salvata)
	if rete.web:
		rete.salva_remoto(salvata)

func _riprendi(j: String) -> void:
	var d = JSON.parse_string(j) if j != "" else null
	if not d is Dictionary or not d.has("st"):
		errore = "Non trovo la gara salvata"
		salvata = ""
		_menu()
		return
	m = Motore.new()
	if not m.importa(JSON.stringify(d["st"])):
		errore = "La gara salvata non si può riprendere"
		_menu()
		return
	modo = str(d.get("modo", "locale"))
	guida = null
	_inizia_partita()
	registro = d.get("registro", [])
	if modo == "tv" and rete.web:
		rete.avvia(str(d.get("stanza", "")))

# ---------------------------------------------------------------- tutorial
func _avvia_tutorial() -> void:
	modo = "tutorial"
	guida = Guida.new()
	cfg["gioco"] = "GP"
	m = Motore.new()
	m.nuova({"gioco": "GP", "pista": "bucketeyo", "giri": 1, "meteo": "asciutto", "seme": 4242,
		"posti": [{"nome": "Pilota", "tipo": "umano", "forza": 2, "squadra": 0, "colore": 0}, {"nome": "Ayrton Sventa", "tipo": "ia", "forza": 1, "squadra": 5, "colore": 1}]})
	_inizia_partita()

# ---------------------------------------------------------------- TV, telefoni e ospiti
func _apri_stanza() -> void:
	if not rete.web:
		errore = "La TV con i telefoni funziona nella versione web del gioco"
		modo = "locale"
		_prepara()
		UI.metti(hud, UI.testo(errore, 24, UI.GIALLO), Rect2(40, _dim().y - 150, 900, 40))
		return
	_remoti = {}
	url_stanza = ""
	rete.avvia("")
	_stanza()

func _stanza() -> void:
	schermata = "stanza"
	UI.svuota(hud)
	UI.svuota(fin)
	_sfondo("sfondo.webp")
	var W := _dim().x
	var H := _dim().y
	var lato := minf(H - 330, W * .34)
	var mx := W * .05
	UI.metti(hud, UI.fascia("STANZA DI GARA", 40), Rect2(mx, 30, lato, 60))
	var fp := Panel.new()
	fp.add_theme_stylebox_override("panel", UI.riquadro(Color.WHITE, UI.ROSSO, 6, 10, 0))
	UI.metti(hud, fp, Rect2(mx, 110, lato, lato))
	var q := QR.new()
	q.dati = rete.qr(url_stanza) if url_stanza != "" else ""
	UI.metti(hud, q, Rect2(mx + 10, 120, lato - 20, lato - 20))
	var co := UI.titolo(" ".join(rete.codice.split("")) if rete.codice != "" else "...", 96)
	co.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(hud, co, Rect2(mx, 120 + lato, lato, 110))
	UI.metti(hud, UI.paragrafo("Inquadra il QR code col telefono, oppure apri il gioco e scrivi le 4 lettere.", lato, 22, UI.GRIGIO), Rect2(mx, 230 + lato, lato, 70))
	var x := mx + lato + W * .05
	var w := W - x - mx
	var p := UI.pannello_ctrl(UI.BLU)
	UI.metti(hud, p, Rect2(x, 30, w, H - 160))
	UI.metti(p, UI.titolo("Chi è in griglia?", 40), Rect2(20, 10, w - 40, 54))
	var posti := _posti_gara()
	var rh := minf(70.0, (H - 260) / maxf(posti.size(), 1))
	var assegn := _assegna_remoti(posti)
	for i in posti.size():
		var ps: Dictionary = posti[i]
		var y := 74 + i * rh
		var col := UI.colore(int(ps["colore"]))
		var r := Panel.new()
		r.add_theme_stylebox_override("panel", UI.riquadro(Color(col, .18), col, 2, 6, 0))
		UI.metti(p, r, Rect2(20, y, w - 40, rh - 8))
		var t := ""
		if ps["tipo"] == "ia":
			t = "%s  (IA %s)" % [ps["nome"], FORZE[int(ps["forza"]) - 1]]
		else:
			var u: String = assegn.get(i, "")
			t = ("%s  sul telefono" % _remoti[u]["nome"]) if u != "" else "In attesa di un telefono..."
		UI.metti(r, UI.testo(t, int(rh * .42), UI.BIANCO if not t.begins_with("In attesa") else UI.GRIGIO, UI.f_forte), Rect2(16, 0, w - 80, rh - 8))
	UI.metti(hud, UI.bottone2("Chiudi la stanza", func():
		rete.chiudi()
		modo = "tv"
		_prepara(), 280, 24), Rect2(x, H - 110, 280, 70))
	var via := UI.bottone("PARTENZA!", _avvia_tv, 340, 34)
	via.disabled = rete.codice == ""
	UI.metti(hud, via, Rect2(W - mx - 340, H - 112, 340, 76))
	UI.metti(hud, UI.testo("I posti umani senza telefono saranno guidati dalla IA", 20, UI.GRIGIO, UI.f_testo), Rect2(x, H - 152, w, 34))

## posti umani -> uid dei telefoni, nell'ordine di arrivo
func _assegna_remoti(posti: Array) -> Dictionary:
	var out := {}
	var liberi := []
	for i in posti.size():
		if posti[i]["tipo"] == "umano":
			liberi.append(i)
	var k := 0
	for u in _remoti:
		if k < liberi.size():
			out[liberi[k]] = u
			k += 1
	return out

func _avvia_tv() -> void:
	var posti := _posti_gara()
	var assegn := _assegna_remoti(posti)
	for i in posti.size():
		if posti[i]["tipo"] == "umano":
			var u: String = assegn.get(i, "")
			if u == "":
				posti[i]["tipo"] = "ia"
			else:
				posti[i]["id"] = u
				posti[i]["nome"] = _remoti[u]["nome"]
	_avvia_gara(posti)

func _evento_rete(e: Dictionary) -> void:
	match e.get("e", ""):
		"stanza":
			url_stanza = rete.url
			if schermata == "stanza":
				_stanza()
			elif schermata == "gioco":
				_pubblica_stato()
		"entra":
			var u: String = e["uid"]
			if schermata == "gioco" and m != null:
				_pubblica_stato()
				return
			_remoti[u] = {"nome": str(e.get("nome", "Pilota")).substr(0, 16)}
			if schermata == "stanza":
				_stanza()
		"esce":
			if schermata == "stanza":
				_remoti.erase(e["uid"])
				_stanza()
		"azione":
			_azione_remota(str(e.get("uid", "")), str(e.get("k", "")), str(e.get("p", "")))
		"dentro":
			mio_posto = -1
			_attesa_ospite()
		"stato":
			_stato_ricevuto(str(e.get("j", "")))
		"errore":
			errore = str(e.get("msg", "errore di rete"))
			if schermata in ["stanza", "attesa"]:
				_menu()
		"salvataggio":
			pass

func _posto_uid(u: String) -> int:
	if m == null:
		return -1
	for i in m.st["giocatori"].size():
		if str(m.st["giocatori"][i].get("id", "")) == u:
			return i
	return -1

func _azione_remota(u: String, k: String, p: String) -> void:
	if m == null or schermata != "gioco":
		return
	var d = JSON.parse_string(p)
	if not d is Dictionary:
		return
	var g := _posto_uid(u)
	if g < 0:
		return
	var q = m.st["richiesta"]
	match k:
		"r":
			if q == null or int(q.get("g", -1)) != g or int(d.get("nr", -1)) != _num_rich:
				return
			var r: Dictionary = _interi(d.get("r", {}))
			_registra(q, r, "remoto")
			m.rispondi(r)
			_opz_tel.erase(u)
			_dopo_risposta()
		"prova":
			# il telefono chiede dove può andare un'auto con una carta: le opzioni compaiono sulla TV e sul telefono
			if q == null or int(q.get("g", -1)) != g:
				return
			var a := int(d.get("a", -1))
			var c := int(d.get("c", -1))
			var modo_m := str(d.get("modo", ""))
			var es: Array
			if q["tipo"] == "azione":
				es = m.genera(a, c)
			elif q["tipo"] == "morbide":
				es = m.genera(int(q["a"]), int(q["c"]), "morbide")
			elif q["tipo"] == "squadra":
				es = m.genera(a, -1, "squadra")
			esiti = es
			sel_auto = a
			sel_carta = c
			squadra_b = a
			_fai_gruppi()
			var opz := []
			for i in gruppi.size():
				var e: Dictionary = esiti[gruppi[i]["idx"][0]]
				var desc := _descrivi_esito(e)
				opz.append({"n": i + 1, "sig": e["sig"], "t": desc, "var": gruppi[i]["idx"].size(),
					"s": m.pista.s_of(gruppi[i]["cella"]), "l": m.pista.l_of(gruppi[i]["cella"])})
			_opz_tel[u] = {"a": a, "c": c, "opz": opz, "nr": _num_rich}
			_hud()
			_pubblica_stato()
		"vedi":
			# il telefono indica un'opzione: anteprima sulla TV
			var i := int(d.get("i", -1))
			if i >= 0 and i < gruppi.size():
				_marcatore(i)

func _interi(r: Dictionary) -> Dictionary:
	var o := {}
	for k in r:
		var v = r[k]
		if v is float and v == floor(v):
			v = int(v)
		elif v is Array:
			var a := []
			for x in v:
				a.append(int(x) if x is float and x == floor(x) else x)
			v = a
		elif v is Dictionary:
			v = _interi(v)
		o[k] = v
	return o

func _pubblica_stato() -> void:
	if not rete.web or rete.codice == "" or m == null or not modo in ["tv", "locale"]:
		return
	var s := m.st.duplicate()
	s["log"] = m.st["log"].slice(-40)
	var d := {"st": s, "nr": _num_rich, "opz": _opz_tel, "mossa": _ultima_mossa, "pista": m.st["pista"],
		"giro": m.giro_attuale(), "ordine": m.ordine()}
	var q = m.st["richiesta"]
	if q != null and q["tipo"] == "azione":
		d["attivabili"] = m.attivabili(int(q["g"]))
		for x in m.azioni(int(q["g"])):
			if x["k"] in ["passa", "elimina"]:
				d["passa"] = x
	rete.stato(d)

# ---------------------------------------------------------------- ospite (gioco completo su un altro dispositivo)
func _chiedi_codice() -> void:
	var W := _dim().x
	var H := _dim().y
	var p := _velo()
	UI.metti(fin, p, Rect2(W / 2 - 360, H / 2 - 260, 720, 520))
	UI.metti(p, UI.titolo("Entra in una gara", 44), Rect2(30, 16, 660, 60))
	UI.metti(p, UI.testo("Codice della stanza (4 lettere)", 24, UI.GRIGIO, UI.f_testo), Rect2(30, 96, 660, 34))
	var c := LineEdit.new()
	c.max_length = 4
	c.add_theme_font_override("font", UI.f_titolo)
	c.add_theme_font_size_override("font_size", 56)
	c.alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(p, c, Rect2(30, 132, 660, 90))
	UI.metti(p, UI.testo("Il tuo nome", 24, UI.GRIGIO, UI.f_testo), Rect2(30, 238, 660, 34))
	var n := LineEdit.new()
	n.max_length = 16
	n.text = str(cfg.get("nome_ospite", "Pilota"))
	n.add_theme_font_size_override("font_size", 36)
	UI.metti(p, n, Rect2(30, 274, 660, 70))
	UI.metti(p, UI.bottone2("Annulla", func(): UI.svuota(fin), 200, 24), Rect2(30, 420, 200, 64))
	UI.metti(p, UI.bottone("Entra", func():
		cfg["nome_ospite"] = n.text
		_salva_scelte()
		UI.svuota(fin)
		_entra_ospite(c.text.to_upper(), n.text), 260, 28), Rect2(430, 420, 260, 64))
	c.grab_focus()

func _entra_ospite(codice: String, nome := "") -> void:
	if not rete.web:
		errore = "Le gare online funzionano nella versione web del gioco"
		_menu()
		return
	modo = "ospite"
	if nome == "":
		nome = str(cfg.get("nome_ospite", "Pilota"))
	rete.entra(codice, nome, 0)
	_attesa_ospite()

func _attesa_ospite() -> void:
	schermata = "attesa"
	UI.svuota(hud)
	_sfondo("sfondo.webp")
	var W := _dim().x
	var H := _dim().y
	var p := UI.pannello_ctrl(UI.BLU)
	UI.metti(hud, p, Rect2(W / 2 - 480, H / 2 - 160, 960, 320))
	var t := UI.titolo("Stanza %s" % rete.codice if rete.codice != "" else "Mi collego...", 64)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(p, t, Rect2(0, 30, 960, 80))
	var l := UI.testo("Si parte quando chi ospita dà il via", 28, UI.GRIGIO, UI.f_testo)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(p, l, Rect2(0, 130, 960, 50))
	UI.metti(p, UI.bottone2("Esci", func(): rete.chiudi(); _menu(), 200, 24), Rect2(380, 220, 200, 64))

func _stato_ricevuto(j: String) -> void:
	if modo != "ospite":
		return
	var d = JSON.parse_string(j)
	if not d is Dictionary or not d.has("st"):
		return
	_stato_ospite = d
	var nuovo := m == null
	if nuovo:
		m = Motore.new()
	var vecchio := m.st.duplicate() if not nuovo else {}
	m.importa(JSON.stringify(d["st"]))
	mio_posto = _posto_uid(rete.uid)
	if nuovo or schermata != "gioco":
		ia = IA.new(m)
		_entra_gioco()
		return
	var mm: Dictionary = d.get("mossa", {})
	if mm.has("passi") and int(mm.get("n", -1)) != _ospite_ultima:
		_ospite_ultima = int(mm.get("n", -1))
		var passi := []
		for x in mm["passi"]:
			passi.append(PackedInt32Array(x))
		tav.anima(passi)
	else:
		tav.sincronizza()
	if str(vecchio.get("ultimo_evento")) != str(m.st.get("ultimo_evento")) and m.st.get("ultimo_evento") != null:
		_mostra_evento(int(m.st["ultimo_evento"]))
	var q = m.st["richiesta"]
	var k := JSON.stringify(q)
	if k != _ultima_rich:
		_ultima_rich = k
		_azzera_scelta()
	_hud()
	if m.st["finita"] and not _finale_visto:
		_finale_visto = true
		_fine_gara()
