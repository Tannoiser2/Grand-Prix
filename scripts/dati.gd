class_name Dati
extends RefCounted
## Dati fissi dei due giochi: squadre, auto, carte, usure, punteggi.

static var carte := {}
static var piste: Array = []

static func carica() -> void:
	if carte.is_empty():
		var f := FileAccess.open("res://assets/carte/carte.json", FileAccess.READ)
		carte = JSON.parse_string(f.get_as_text())
	if piste.is_empty():
		var g := FileAccess.open("res://assets/piste/elenco.json", FileAccess.READ)
		piste = JSON.parse_string(g.get_as_text())

## Grand Prix: 12 squadre (nome, colore, numeri delle due auto, logo)
const SQUADRE_GP := [
	{"nome": "Bull Racing", "col": "#2f6fb5", "auto": ["33", "80"], "logo": "team_bull"},
	{"nome": "Coleson-Conway", "col": "#f39a26", "auto": ["00", "98"], "logo": "team_coleson"},
	{"nome": "Team Elise", "col": "#4fc2b8", "auto": ["55", "85"], "logo": "team_elise"},
	{"nome": "Flux Capacity", "col": "#1e78c8", "auto": ["5", "99"], "logo": "team_flux"},
	{"nome": "GSM Racing", "col": "#f2d31b", "auto": ["1", "9"], "logo": "team_gsm"},
	{"nome": "Light Speed", "col": "#d9302c", "auto": ["66", "88"], "logo": "team_lightspeed"},
	{"nome": "Midnight Runners", "col": "#3d3d3d", "auto": ["12", "35"], "logo": "team_midnight"},
	{"nome": "Nothing Now", "col": "#7fb9e6", "auto": ["4", "44"], "logo": "team_nothing_now"},
	{"nome": "Osage Pride", "col": "#7b3fa0", "auto": ["14", "24"], "logo": "team_osage"},
	{"nome": "Pacific Star", "col": "#a8a8a8", "auto": ["10", "11"], "logo": "team_pacific"},
	{"nome": "Pockets Racing", "col": "#2e9a43", "auto": ["22", "77"], "logo": "team_pockets"},
	{"nome": "Teamski", "col": "#b0242b", "auto": ["2", "3"], "logo": "team_teamski"},
]
## auto non giocanti (NPC) di Grand Prix per simbolo
const NPC_GP := {
	"stella": ["19", "23", "20", "31"],
	"rombo": ["6", "7", "21", "13"],
	"cerchio": ["16", "17", "30"],
	"quadrato": ["26", "39", "41"],
	"triangolo": ["27", "43"],
	"nessuno": ["29", "40"],
}
const ICONE_ORDINE := ["stella", "rombo", "cerchio", "quadrato", "triangolo"]
const ICONE_NOME := {"stella": "stella grigia", "rombo": "rombo blu", "cerchio": "cerchio verde", "quadrato": "quadrato giallo", "triangolo": "triangolo viola", "nessuno": "nessun simbolo"}
const ICONE_COL := {"stella": "#b8b8b8", "rombo": "#2aa3dc", "cerchio": "#2ea84a", "quadrato": "#f2c41b", "triangolo": "#7a3fa0", "nessuno": "#ffffff"}
## giocatori -> [NPC di squadra a testa, NPC neutrali, carte in mano]
const TABELLA_GP := {2: [4, 10, 12], 3: [3, 7, 8], 4: [3, 2, 6], 5: [2, 2, 5], 6: [0, 10, 4], 7: [0, 8, 4], 8: [0, 6, 3], 9: [0, 4, 3], 10: [0, 2, 3], 11: [0, 0, 3]}
const PUNTI_GP := [25, 18, 15, 12, 10, 8, 6, 4, 2, 1]

## Thunder Alley: 7 squadre da 6 auto
const SQUADRE_TA := [
	{"id": "princess", "nome": "Princess", "col": "#eba6d2", "auto": ["23", "56", "53", "26", "20", "5"]},
	{"id": "stubbs", "nome": "Stubbs", "col": "#2c6fbe", "auto": ["24", "9", "12", "15", "4", "17"]},
	{"id": "kymos", "nome": "Kymos", "col": "#333333", "auto": ["66", "71", "70", "19", "88", "28"]},
	{"id": "oracle", "nome": "Oracle", "col": "#7346a0", "auto": ["2", "13", "21", "10", "27", "6"]},
	{"id": "howitzer", "nome": "Howitzer", "col": "#f2df3a", "auto": ["43", "16", "44", "8", "54", "11"]},
	{"id": "redfury", "nome": "Red Fury", "col": "#d93a26", "auto": ["69", "41", "77", "42", "25", "29"]},
	{"id": "pockets", "nome": "Pockets", "col": "#3db04b", "auto": ["18", "22", "1", "7", "40", "3"]},
]
const AUTO_TA := {2: 6, 3: 5, 4: 4, 5: 3, 6: 3, 7: 3}

## usure di Grand Prix: tempo ai box (0 = non si toglie)
const DURATA_GP := {"gomme": 1, "sosp": 1, "freni": 5, "alettone": 5, "cambio": 10, "motore": 10, "carrozzeria": 0}
const NOME_USURA := {
	"gomme": "Gomme", "sosp": "Sospensioni", "freni": "Freni", "alettone": "Alettone", "cambio": "Cambio",
	"motore": "Motore", "carrozzeria": "Carrozzeria", "rischio": "Rischio",
	"sosp_t": "Sospensioni (blu)", "carro_t": "Carrozzeria (grigio)", "benzina": "Carburante",
	"sosp_p": "Sospensioni (giallo)", "carro_p": "Carrozzeria (rosso)"}
const COL_USURA := {"gomme": "#1a1a1a", "sosp": "#3b82c4", "freni": "#f5e13c", "alettone": "#f4b8c0", "cambio": "#b9a4d8",
	"motore": "#f39a26", "carrozzeria": "#e23b2e", "rischio": "#3aa24a", "sosp_t": "#3b82c4", "carro_t": "#9a9a9a",
	"benzina": "#3aa24a", "sosp_p": "#f2d31b", "carro_p": "#e23b2e"}
const ICONA_USURA := {"gomme": "tire_wear_1", "sosp": "suspension_wear_1", "freni": "brake_wear_5", "alettone": "wing_wear_5",
	"cambio": "transmission_wear_10", "motore": "engine_wear_10", "carrozzeria": "catastrophic_wear", "rischio": "close_call",
	"sosp_t": "temporary_suspension", "carro_t": "temporary_body", "benzina": "temporary_fuel", "sosp_p": "permanent_suspension",
	"cambio_ta": "permanent_transmission", "motore_ta": "permanent_engine", "carro_p": "permanent_serious_body", "gomme_ta": "temporary_tires"}
const TEMP_TA := ["gomme", "sosp_t", "carro_t", "benzina"]
const PERM_TA := ["sosp_p", "cambio", "carro_p", "motore"]

const MOVIMENTO := {"solo": "Solitario", "linea": "In fila", "scia": "In scia", "insegui": "Inseguimento", "testa": "Di testa"}

static func punti_ta(pos: int) -> int:
	if pos == 1:
		return 46
	return max(0, 44 - pos)

static func carta(gioco: String, tipo: String, cid: int) -> Dictionary:
	var k := ("gp_" if gioco == "GP" else "ta_") + tipo
	for c in carte[k]:
		if int(c["id"]) == cid:
			return c
	return {}

static func pista_info(pid: String) -> Dictionary:
	for p in piste:
		if p["id"] == pid:
			return p
	return {}

## giri consigliati per il gioco scelto sulla pista
static func giri_per(pid: String, gioco: String) -> int:
	var tab := {"bucketeyo": [3, 2], "niedra": [3, 2], "gomez": [3, 2], "vasel": [3, 2],
		"adriana": [3, 3], "yunta": [4, 4], "pullinger": [3, 3], "verghn": [3, 3], "lanius": [4, 4],
		"fraley": [4, 4], "snug": [3, 2], "wellington": [4, 3],
		"snug_stradale": [3, 2], "wellington_stradale": [4, 3], "renay": [3, 2], "renay_interno": [3, 2]}
	var v: Array = tab.get(pid, [3, 3])
	return v[0] if gioco == "GP" else v[1]
