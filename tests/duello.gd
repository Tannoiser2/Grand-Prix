extends SceneTree
## Forte contro Facile: chi vince più gare? godot --headless -s tests/duello.gd -- GP 6
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var gioco: String = a[0] if a.size() > 0 else "TA"
	var n: int = int(a[1]) if a.size() > 1 else 6
	var piste := ["bucketeyo", "adriana", "vasel", "pullinger", "fraley", "snug"]
	var vinte := [0, 0]
	for k in n:
		var m := Motore.new()
		var f0 := 3 if k % 2 == 0 else 1
		m.nuova({"gioco": gioco, "pista": piste[k % piste.size()], "seme": 500 + k, "posti": [
			{"nome": "A", "tipo": "ia", "forza": f0, "squadra": 0}, {"nome": "B", "tipo": "ia", "forza": 4 - f0, "squadra": 1}]})
		var ia := IA.new(m)
		var passi := 0
		while not m.st["finita"] and passi < 5000 and m.st["richiesta"] != null:
			m.rispondi(ia.rispondi(m.st["richiesta"]))
			passi += 1
		var w: int = m.classifica()[0]
		var forte: bool = (w == 0 and f0 == 3) or (w == 1 and f0 == 1)
		vinte[0 if forte else 1] += 1
		print(piste[k % piste.size()], " vince ", "Forte" if forte else "Facile", " ", m.st["giocatori"][0]["punti"], "-", m.st["giocatori"][1]["punti"])
	print("Forte ", vinte[0], " Facile ", vinte[1])
	quit()
