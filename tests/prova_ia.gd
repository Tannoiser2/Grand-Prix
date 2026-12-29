extends SceneTree
## Partite fra sole IA, senza grafica: godot --headless -s tests/prova_ia.gd -- GP bucketeyo 4 seme
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var gioco: String = a[0] if a.size() > 0 else "GP"
	var pid: String = a[1] if a.size() > 1 else "bucketeyo"
	var np: int = int(a[2]) if a.size() > 2 else 3
	var seme: int = int(a[3]) if a.size() > 3 else 7
	var m := Motore.new()
	var posti := []
	for i in np:
		posti.append({"nome": "IA %d" % (i + 1), "tipo": "ia", "forza": 2, "squadra": i * 2})
	m.nuova({"gioco": gioco, "pista": pid, "posti": posti, "seme": seme})
	var ia := IA.new(m)
	var t0 := Time.get_ticks_msec()
	var passi := 0
	var tmax := 0
	while not m.st["finita"] and passi < 6000:
		var q = m.st["richiesta"]
		if q == null:
			print("bloccato in fase ", m.st["fase"])
			break
		var t1 := Time.get_ticks_msec()
		var r := ia.rispondi(q)
		tmax = max(tmax, Time.get_ticks_msec() - t1)
		m.rispondi(r)
		if passi % 400 == 0:
			var l := m.leader()
			print("leader ", m.nome_auto(l) if l >= 0 else "-", " giri ", m.auto(l)["giri"] if l >= 0 else 0, " sett ", m.pista.s_of(m.auto(l)["cella"]) if l >= 0 else 0)
			print("passo ", passi, " turno ", m.st["turno"], " fase ", m.st["fase"], " ms ", Time.get_ticks_msec() - t0, " max ", tmax)
		passi += 1
	for l in m.st["log"].slice(-25):
		print(l)
	print("turni ", m.st["turno"], " passi ", passi, " ms ", Time.get_ticks_msec() - t0, " max decisione ms ", tmax)
	for au in m.st["auto"]:
		if au["tipo"] == "G":
			print(m.nome_auto(au["id"]), " sq ", au["sq"], " ", au["stato"], " pos ", au["pos"], " usure ", au["usura"], " gomme ", au["gomme"], " camb ", au["cambiate"], " squal ", au["squalif"])
	for i in m.classifica():
		print(m.st["giocatori"][i]["nome"], " ", m.st["giocatori"][i]["punti"])
	quit()
