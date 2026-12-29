extends SceneTree
## Tante partite fra IA su tutte le piste, per scovare blocchi ed errori.
func _init() -> void:
	var piste := ["snug_stradale", "wellington_stradale", "renay", "renay_interno"] if OS.get_cmdline_user_args().size() > 1 else ["bucketeyo", "niedra", "gomez", "vasel", "yunta", "adriana", "pullinger", "verghn", "lanius", "fraley", "snug", "wellington", "snug_stradale", "wellington_stradale", "renay", "renay_interno"]
	var seme := 100
	var a := OS.get_cmdline_user_args()
	var quante: int = int(a[0]) if a.size() > 0 else 1
	for pid in piste:
		for gioco in ["GP", "TA"]:
			for k in quante:
				seme += 1
				var np := 2 + (seme % 5)
				var m := Motore.new()
				var posti := []
				for i in np:
					posti.append({"nome": "IA %d" % i, "tipo": "ia", "forza": 1 + (i % 3), "squadra": i})
				m.nuova({"gioco": gioco, "pista": pid, "posti": posti, "seme": seme})
				var ia := IA.new(m)
				var passi := 0
				var t0 := Time.get_ticks_msec()
				while not m.st["finita"] and passi < 5000:
					var q = m.st["richiesta"]
					if q == null:
						break
					m.rispondi(ia.rispondi(q))
					passi += 1
					# salva e ricarica ogni tanto
					if passi % 97 == 0:
						var j := m.esporta()
						var m2 := Motore.new()
						m2.importa(j)
						m = m2
						ia = IA.new(m)
				var esito := "ok" if m.st["finita"] else ("BLOCCO " + str(m.st["fase"]))
				print(pid, " ", gioco, " np ", np, " seme ", seme, " turni ", m.st["turno"], " ", esito, " ms ", Time.get_ticks_msec() - t0)
	quit()
