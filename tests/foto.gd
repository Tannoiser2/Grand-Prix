extends SceneTree
## Fotografie dell'interfaccia: xvfb-run godot --path . -s tests/foto.gd -- LARGxALT cartella scena
var main
var cart := ""
var pref := ""
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var p := a[0].split("x")
	cart = a[1]
	pref = a[0]
	DirAccess.make_dir_recursive_absolute(cart)
	root.size = Vector2i(int(p[0]), int(p[1]))
	_giro.call_deferred(a)
func scatta(n: String, attesa := 30) -> void:
	for i in attesa:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [cart, pref, n], .88)
## fa decidere alla IA finché tocca all'umano (posto 0) con la richiesta indicata
func avanza(tipo: String, turno_min := 0) -> void:
	var lim := 4000
	while lim > 0 and not main.m.st["finita"]:
		lim -= 1
		var q = main.m.st["richiesta"]
		if q == null:
			break
		if int(q.get("g", -1)) == 0 and q["tipo"] == tipo and int(main.m.st["turno"]) >= turno_min:
			break
		main.m.rispondi(main.ia.rispondi(q))
	main.tav.finisci_animazioni()
	main._evento_aperto = 0
	UI.svuota(main.fin)
	main._ultima_rich = ""
	main._controlla_nuova_richiesta(main.m.st["richiesta"]) if main.m.st["richiesta"] != null else main._hud()
func _giro(a: Array) -> void:
	seed(7)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var p: PackedStringArray = a[0].split("x")
	DisplayServer.window_set_size(Vector2i(int(p[0]), int(p[1])))
	root.size = Vector2i(int(p[0]), int(p[1]))
	await process_frame
	var sc: String = a[2]
	match sc:
		"menu":
			await scatta("splash")
			main._menu()
			await scatta("menu")
			main.modo = "locale"
			main.cfg["gioco"] = "GP"
			main._prepara()
			await scatta("prepara_gp")
			main.cfg["gioco"] = "TA"
			main._prepara()
			await scatta("prepara_ta")
			main.cfg["gioco"] = "GP"
			main._prepara()
		"regole":
			for q in Regole.pagine().size():
				main._apri_regole(q)
				await scatta("regole_%02d" % q, 6)
		"gioco", "gioco_ta":
			var g := "GP" if sc == "gioco" else "TA"
			main.cfg["gioco"] = g
			main.cfg["pista"] = (a[3] if a.size() > 3 else "bucketeyo") if g == "GP" else (a[3] if a.size() > 3 else "adriana")
			main.cfg["giri"] = 2
			main.modo = "locale"
			main._avvia_gara([{"nome": "Stefano", "tipo": "umano", "forza": 2, "squadra": 0, "colore": 0},
				{"nome": "Nina Lauda", "tipo": "ia", "forza": 2, "squadra": 1, "colore": 1},
				{"nome": "Kimi Calma", "tipo": "ia", "forza": 2, "squadra": 2, "colore": 2}], 11)
			main.set_process(false)
			if g == "GP":
				await scatta("gomme")
				avanza("azione")
			else:
				avanza("azione")
			await scatta("azione")
			# scelgo carta e auto
			var q = main.m.st["richiesta"]
			var mano: Array = main.m.st["giocatori"][0]["mano"]
			var att: Array = main.m.attivabili(0)
			main._scegli_carta(int(mano[0]))
			main._auto_toccata(int(att[0]))
			await scatta("mossa")
			if main.gruppi.size() > 0:
				main._marcatore(0)
				await scatta("anteprima")
			main.tav.zoom *= 2.2
			main.tav.centro = main.tav.mostra_pos[int(att[0])]
			main.tav.queue_redraw()
			await scatta("zoom")
			main.tav.inquadra()
			avanza("box", 2)
			await scatta("box")
			avanza("scarto", 2)
			await scatta("scarto")
			main._mostra_evento(int(main.m.st["ev_scarti"][0]), false)
			await scatta("evento")
			main._chiudi_evento()
			main._apri_diario()
			await scatta("diario")
			avanza("___")
			main._finale_visto = true
			main._fine_gara()
			await scatta("fine")
		"tutteia":
			main.cfg["vel"] = 3
			main.cfg["giri"] = 2
			main.cfg["pista"] = a[3] if a.size() > 3 else "yunta"
			main.cfg["gioco"] = a[4] if a.size() > 4 else "GP"
			main._avvia_gara([{"nome": "IA uno", "tipo": "ia", "forza": 2, "squadra": 0, "colore": 0},
				{"nome": "IA due", "tipo": "ia", "forza": 3, "squadra": 1, "colore": 1}], 5)
			var t0 := Time.get_ticks_msec()
			var k := 0
			while not main._finale_visto and Time.get_ticks_msec() - t0 < 400000:
				await create_timer(10.0).timeout
				k += 1
				print("t ", k * 10, " turno ", main.m.st["turno"], " fase ", main.m.st["fase"], " giro ", main.m.giro_attuale())
				if k % 6 == 1:
					await scatta("ia_%02d" % k, 2)
			await scatta("ia_fine", 10)
		"tutorial":
			main._avvia_tutorial()
			main.set_process(false)
			await scatta("tut1")
			main.guida.avanti(main)
			await scatta("tut2")
			main.guida.avanti(main)
			main.guida.avanti(main)
			await scatta("tut3")
			avanza("azione")
			await scatta("tut4")
	quit()
