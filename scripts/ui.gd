class_name UI
## Stile dell'interfaccia: box dei team, asfalto, bandiere e i colori dei loghi di Grand Prix e Thunder Alley.

static var f_titolo: Font      # Barlow Condensed nero corsivo, come i loghi
static var f_forte: Font       # Barlow Condensed extra grassetto
static var f_medio: Font       # Barlow Condensed semigrassetto
static var f_testo: Font       # Titillium Web
static var f_testo_g: Font
static var f_corsivo: Font
static var cache := {}

const NERO := Color(0.07, 0.07, 0.08)
const CARBONIO := Color(0.12, 0.12, 0.14)
const PANNELLO := Color(0.10, 0.10, 0.12, 0.92)
const BIANCO := Color(0.97, 0.97, 0.96)
const GRIGIO := Color(0.55, 0.56, 0.60)
const ROSSO := Color(0.84, 0.13, 0.15)
const BLU := Color(0.13, 0.25, 0.62)
const GIALLO := Color(0.98, 0.78, 0.10)
const VERDE := Color(0.18, 0.65, 0.30)
const ARANCIO := Color(0.96, 0.52, 0.12)
## colori dei giocatori (bordi, anelli sulle auto, nomi)
const COLORI := [Color(0.90, 0.16, 0.16), Color(0.14, 0.45, 0.92), Color(0.98, 0.76, 0.08), Color(0.20, 0.72, 0.30),
	Color(0.62, 0.30, 0.85), Color(0.98, 0.50, 0.10), Color(0.10, 0.75, 0.80), Color(0.95, 0.40, 0.70),
	Color(0.62, 0.45, 0.28), Color(0.80, 0.80, 0.82), Color(0.45, 0.80, 0.10)]

static func prepara() -> void:
	if f_titolo == null:
		f_titolo = load("res://assets/font/BarlowCondensed_900Black_Italic.ttf")
		f_forte = load("res://assets/font/BarlowCondensed_800ExtraBold.ttf")
		f_medio = load("res://assets/font/BarlowCondensed_600SemiBold.ttf")
		f_testo = load("res://assets/font/TitilliumWeb_400Regular.ttf")
		f_testo_g = load("res://assets/font/TitilliumWeb_700Bold.ttf")
		f_corsivo = load("res://assets/font/TitilliumWeb_400Regular_Italic.ttf")

static func tema() -> Theme:
	prepara()
	var t := Theme.new()
	t.default_font = f_medio
	t.default_font_size = 26
	return t

static func tex(p: String) -> Texture2D:
	var q := p if p.begins_with("res://") else "res://assets/" + p
	if not cache.has(q):
		cache[q] = load(q) if ResourceLoader.exists(q) else null
	return cache[q]

static func img(p: String) -> Texture2D:
	return tex("img/" + p)

static func carta_tex(gioco: String, tipo: String, cid: int) -> Texture2D:
	var c := Dati.carta(gioco, tipo, cid)
	return tex("carte/" + str(c.get("img", "")))

static func dorso(gioco: String, tipo: String) -> Texture2D:
	return tex("carte/%s/dorso_%s.webp" % ["gp" if gioco == "GP" else "ta", tipo])

static func auto_tex(gioco: String, num: String, lato := "a") -> Texture2D:
	return tex("auto/%s/n%s_%s.webp" % ["gp" if gioco == "GP" else "ta", num, lato])

static func segnalino(gioco: String, nome: String) -> Texture2D:
	return tex("segnalini/%s/%s.webp" % ["gp" if gioco == "GP" else "ta", nome])

static func colore(i: int) -> Color:
	return COLORI[posmod(i, COLORI.size())]

static func riquadro(col: Color, bordo := Color(0, 0, 0, 0), spess := 0, raggio := 8, margine := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.border_color = bordo
	s.set_border_width_all(spess)
	s.set_corner_radius_all(raggio)
	s.set_content_margin_all(margine)
	s.anti_aliasing = true
	return s

## pannello scuro dei box, con il filo rosso in alto come le barre dei loghi
static func pannello(accento := ROSSO, raggio := 10) -> StyleBoxFlat:
	var s := riquadro(PANNELLO, Color(1, 1, 1, .10), 1, raggio, 12)
	s.border_width_top = 4
	s.border_color = accento
	s.shadow_color = Color(0, 0, 0, .45)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	return s

static func testo(t: String, px := 26, col := BIANCO, f: Font = null) -> Label:
	prepara()
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f != null else f_medio)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = false
	return l

static func titolo(t: String, px := 44, col := BIANCO) -> Label:
	return testo(t, px, col, f_titolo)

## testo che va a capo: ha sempre una larghezza fissa, così non si schiaccia in colonna
static func paragrafo(t: String, larghezza: float, px := 24, col := BIANCO, f: Font = null) -> Label:
	prepara()
	var l := testo(t, px, col, f if f != null else f_testo)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size.x = larghezza
	l.size.x = larghezza
	return l

static func _colori_testo(b: Button, c: Color, spento: Color) -> void:
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, c)
	b.add_theme_color_override("font_disabled_color", spento)

## pulsante a "bandierina": rosso pieno, testo bianco corsivo
static func bottone(t: String, azione: Callable, larg := 240.0, px := 30, col := ROSSO) -> Button:
	prepara()
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(larg, px * 1.9)
	b.add_theme_font_override("font", f_titolo)
	b.add_theme_font_size_override("font_size", px)
	b.clip_text = false
	_colori_testo(b, BIANCO, Color(BIANCO, .45))
	b.add_theme_stylebox_override("normal", _sb_btn(col))
	b.add_theme_stylebox_override("hover", _sb_btn(col.lightened(.15)))
	b.add_theme_stylebox_override("pressed", _sb_btn(col.darkened(.2)))
	b.add_theme_stylebox_override("disabled", riquadro(Color(.25, .25, .28, .7), Color(1, 1, 1, .1), 1, 6, 6))
	var f := riquadro(Color(1, 1, 1, 0), GIALLO, 3, 8, 6)
	f.set_expand_margin_all(3)
	b.add_theme_stylebox_override("focus", f)
	if azione.is_valid():
		b.pressed.connect(azione)
	return b

static func _sb_btn(col: Color) -> StyleBoxFlat:
	var s := riquadro(col, Color(1, 1, 1, .35), 2, 6, 6)
	s.skew = Vector2(0.18, 0)
	s.shadow_color = Color(0, 0, 0, .4)
	s.shadow_size = 4
	s.shadow_offset = Vector2(2, 3)
	return s

## pulsante secondario scuro
static func bottone2(t: String, azione: Callable, larg := 200.0, px := 26, acceso := false) -> Button:
	var b := bottone(t, azione, larg, px)
	b.add_theme_font_override("font", f_forte)
	var base := Color(.22, .22, .26) if not acceso else BLU
	b.add_theme_stylebox_override("normal", _sb_btn(base))
	b.add_theme_stylebox_override("hover", _sb_btn(base.lightened(.18)))
	b.add_theme_stylebox_override("pressed", _sb_btn(base.darkened(.2)))
	return b

## pulsante piccolo della barra in alto
static func bottone_barra(t: String, azione: Callable, larg := 130.0) -> Button:
	var b := bottone2(t, azione, larg, 22)
	b.custom_minimum_size.y = 44
	b.focus_mode = Control.FOCUS_NONE
	return b

## scelta fra più opzioni (segmenti): ritorna un HBox; quando si tocca chiama f(indice)
static func segmenti(voci: Array, scelto: int, f: Callable, larg := 120.0, px := 22) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for i in voci.size():
		var b := bottone2(voci[i], func(): f.call(i), larg, px, i == scelto)
		b.custom_minimum_size.y = px * 1.8
		b.focus_mode = Control.FOCUS_NONE
		h.add_child(b)
	return h

static func quadro(t: Texture2D, d: Vector2, copri := false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if copri else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = d
	r.size = d
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func svuota(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

static func metti(p: Node, n: Control, r: Rect2) -> Control:
	n.position = r.position
	n.size = r.size
	p.add_child(n)
	return n

static func pannello_ctrl(accento := ROSSO) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", pannello(accento))
	return p

## testo ricco (grassetto con [b]) che va a capo
static func ricco(t: String, larg: float, px := 24, col := BIANCO) -> RichTextLabel:
	prepara()
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size.x = larg
	r.size.x = larg
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", f_testo)
	r.add_theme_font_override("bold_font", f_testo_g)
	r.add_theme_font_override("italics_font", f_corsivo)
	for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		r.add_theme_font_size_override(k, px)
	r.add_theme_color_override("default_color", col)
	r.text = t
	return r

## banda a scacchi (decorazione)
class Scacchi extends Control:
	var lato := 14.0
	var righe := 2
	func _draw() -> void:
		var n := int(ceil(size.x / lato))
		for r in righe:
			for i in n:
				draw_rect(Rect2(i * lato, r * lato, lato, lato), UI.BIANCO if (i + r) % 2 == 0 else UI.NERO)

static func scacchi(w: float, lato := 14.0, righe := 2) -> Control:
	var s := Scacchi.new()
	s.lato = lato
	s.righe = righe
	s.size = Vector2(w, lato * righe)
	s.custom_minimum_size = s.size
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s

## titolo a fascia: barra rossa inclinata con testo bianco, come i loghi
class Fascia extends Control:
	var t := ""
	var px := 40
	var col := UI.ROSSO
	func _draw() -> void:
		var h := size.y
		var k := h * .25
		draw_colored_polygon(PackedVector2Array([Vector2(k, 0), Vector2(size.x, 0), Vector2(size.x - k, h), Vector2(0, h)]), col)
		var w := UI.f_titolo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(UI.f_titolo, Vector2((size.x - w) / 2, h / 2 + px * .34), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UI.BIANCO)

static func fascia(t: String, px := 40, col := ROSSO) -> Control:
	prepara()
	var f := Fascia.new()
	f.t = t
	var p := px
	f.px = p
	f.col = col
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f

## adatta la dimensione del testo perché stia nella larghezza
static func px_per(t: String, f: Font, px: int, larg: float) -> int:
	prepara()
	var p := px
	while p > 10 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x > larg:
		p -= 1
	return p

static func nome_usura(t: String) -> String:
	return Dati.NOME_USURA.get(t, t)
