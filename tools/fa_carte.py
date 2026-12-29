# Dati delle carte di Grand Prix (GP) e Thunder Alley (TA), con i testi italiani.
import json
MOV={'solo':'Movimento solitario','linea':'Movimento in fila','scia':'Movimento in scia','insegui':'Movimento d\'inseguimento','testa':'Movimento di testa'}
NOLAT='L\'auto attiva non può fare spostamenti laterali.'
DIAG_GP='L\'auto attiva può avanzare in diagonale in una casella vuota, una volta, in qualsiasi momento del movimento.'
DIAG_LEAD='L\'auto attiva può avanzare in diagonale in una casella vuota, una volta, in qualsiasi momento del movimento.\nTutte le auto che seguono l\'auto di testa fanno lo stesso movimento diagonale.'
OVER_GP='Finito il movimento deve spostarsi di una corsia verso l\'interno. Se quella casella non è libera o è la corsia box, non si sposta. Questo spostamento è gratuito e non consuma punti movimento.'
UNDER_GP='Finito il movimento deve spostarsi di una corsia verso l\'esterno. Se quella casella non è libera o è già nella corsia esterna, non si sposta. Questo spostamento è gratuito e non consuma punti movimento.'
OVER_TA='Finito il movimento deve spostarsi di una corsia verso la banchina. Se quella casella non è libera o è la banchina, non si sposta. Questo spostamento è gratuito e non consuma punti movimento.'
UNDER_TA='Finito il movimento deve spostarsi di una corsia verso il muro esterno. Se quella casella non è libera o è il muro esterno, non si sposta. Questo spostamento è gratuito e non consuma punti movimento.'
CLEAN_GP='Se dopo il movimento da 4 l\'auto attiva è sola nel suo settore e non è in testa alla gara, può avanzare di quanti settori vuole senza entrare nel settore di un\'auto in pista. Si mette in qualsiasi corsia, ma in fila dietro un\'altra auto.'
CLEAN_TA='Se dopo il movimento da 4 l\'auto attiva è sola nel suo settore e non è in testa alla gara, può avanzare di quanti settori vuole senza entrare nel settore di un\'auto in pista. Si mette in qualsiasi corsia.'
WEAVE='Ogni spostamento laterale è gratuito, anche se per entrare nella casella sposta lateralmente un\'altra auto.'
OVERTAKE='L\'auto attiva può scambiarsi di posto con l\'auto subito davanti, al costo di 1 PM. Può superare così più auto nello stesso turno.'
LATE='Spesi tutti i PM, l\'auto attiva può scambiarsi di posto con l\'auto subito davanti.'
WORK='L\'auto attiva può scambiarsi di posto con l\'auto subito davanti, al costo di 1 PM. Può superare così più auto nello stesso turno.'
TEAM='Mossa l\'auto attiva, muovi una seconda auto della tua squadra di 3 caselle: riceve tutti e 3 i PM qualunque sia la sua usura. Entrambe usano il movimento in scia. La seconda auto può essere una che ha già mosso.'
OUTL='L\'auto attiva può spostarsi solo verso il muro esterno o dritto. Niente spostamenti verso l\'interno. Entrando o uscendo da una curva deve prendere la corsia più esterna possibile.'
INL='L\'auto attiva può spostarsi solo verso la banchina o dritto. Niente spostamenti verso l\'esterno. Entrando o uscendo da una curva deve prendere la corsia più interna possibile.'
SLING_TA='Una volta per turno l\'auto attiva può avanzare in diagonale in una casella vuota, in qualsiasi momento del movimento.\nTutte le auto che seguono l\'auto di testa fanno lo stesso movimento diagonale.'

# (en, it, velocita, box, movimento, usure, speciale, testo, quante)
GP=[('Slingshot','Fionda',7,3,'testa',['gomme'],'diag',DIAG_LEAD,4),
 ('Conservative','Prudenza',4,2,'linea',[],'nolat',NOLAT,6),
 ('Clean Air','Aria pulita',4,2,'solo',[],'clean',CLEAN_GP,4),
 ('Chasing the Race','Inseguire la gara',5,2,'linea',['sosp'],'nolat',NOLAT,5),
 ('Oversteer','Sovrasterzo',5,2,'insegui',['sosp'],'over',OVER_GP,3),
 ('Understeer','Sottosterzo',5,2,'insegui',['sosp'],'under',UNDER_GP,4),
 ('Follow the Leader','Segui il leader',8,4,'testa',['motore'],'',"",3),
 ('Floor It','Tutto giù',8,4,'solo',['motore'],'',"",3),
 ('Late Brake','Staccata al limite',6,3,'insegui',['freni'],'late',LATE,5),
 ('Set the Pace','Detta il ritmo',8,4,'testa',['cambio'],'',"",3),
 ('Top Gear','Marcia alta',8,4,'solo',['cambio'],'',"",3),
 ('Weaving','Zig-zag',4,3,'solo',['rischio'],'weave',WEAVE,3),
 ('Overtake','Sorpasso',4,4,'solo',['rischio'],'swap',OVERTAKE,3),
 ('Challenge','Sfida',7,3,'solo',['rischio'],'diag',DIAG_GP,3),
 ('Flat Out','A tavoletta',9,4,'testa',['rischio','gomme'],'diag',DIAG_LEAD,5),
 ('Power Line','Traiettoria di potenza',7,4,'linea',['gomme'],'',"",2),
 ('Solid Line','Linea solida',6,3,'linea',['gomme'],'',"",8),
 ('Charge','Carica',7,3,'solo',['gomme'],'',"",4),
 ('Fast Pace','Ritmo veloce',7,3,'insegui',['gomme'],'nolat',NOLAT,3),
 ('Out in Front','Davanti a tutti',7,3,'testa',['gomme'],'',"",4)]
# Thunder Alley: (numeri, en, it, vel, box, mov, usure, speciale, testo)
TA=[((1,3),'Rubbin\' is Racin\'','Sportellate',4,3,'scia',[],'weave',WEAVE),
 ((4,6),'Teamwork','Gioco di squadra',4,2,'scia',[],'team',TEAM),
 ((7,12),'Riding the Draft','In scia',4,2,'scia',[],'nolat',NOLAT),
 ((13,15),'Clean Air','Aria pulita',4,2,'solo',[],'clean',CLEAN_TA),
 ((16,18),'Working the Pack','Nel gruppo',4,2,'solo',[],'swap',WORK),
 ((19,23),'Chasing the Race','Inseguire la gara',5,2,'scia',['sosp_t'],'nolat',NOLAT),
 ((24,27),'Oversteer','Sovrasterzo',5,2,'insegui',['sosp_t'],'over',OVER_TA),
 ((28,32),'Making a Move','Tentare l\'attacco',6,2,'testa',['benzina'],'',""),
 ((33,40),'Watch the Gauge','Occhio al serbatoio',6,2,'scia',['benzina'],'',""),
 ((41,45),'Staying with the Pack','Restare nel gruppo',6,2,'insegui',['benzina'],'',""),
 ((46,49),'Dirty Air','Aria sporca',6,2,'solo',['benzina'],'',""),
 ((50,52),'Set the Pace','Detta il ritmo',8,4,'testa',['cambio'],'',""),
 ((53,55),'Top Gear','Marcia alta',8,4,'solo',['cambio'],'',""),
 ((56,58),'Follow the Leader','Segui il leader',8,4,'testa',['motore'],'',""),
 ((59,61),'Floor It','Tutto giù',8,4,'solo',['motore'],'',""),
 ((62,64),'Fast Pace','Ritmo veloce',7,3,'insegui',['gomme'],'',""),
 ((65,68),'Charge','Carica',7,3,'solo',['gomme'],'',""),
 ((69,72),'Slingshot','Fionda',7,3,'testa',['gomme'],'diag',SLING_TA),
 ((73,76),'Out in Front','Davanti a tutti',7,3,'testa',['gomme'],'',""),
 ((77,78),'Outside Line','Linea esterna',7,3,'scia',['gomme'],'outside',OUTL),
 ((79,80),'Inside Line','Linea interna',7,3,'scia',['gomme'],'inside',INL),
 ((81,84),'Understeer','Sottosterzo',5,2,'insegui',['sosp_t'],'under',UNDER_TA)]

# Eventi GP: numero -> (en, it, bandiera, box, effetto, testo)
EV_GP={
 9:('Traction Hazard','Pericolo aderenza','giallorossa',6,'aderenza','Metti una Zona di sicurezza centrata sul settore del leader.'),
 10:('Traction Hazard','Pericolo aderenza','giallorossa',7,'aderenza','Metti una Zona di sicurezza centrata sul settore del leader.'),
 11:('Spin Off','Uscita di pista','gialla',9,'uscita','L\'auto con più segnalini Rischio e Gomme (sommati) esce di pista. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Gomme o Rischio, tocca all\'NPC più vicino alla testa.\nToglile tutti i segnalini Rischio e mettila fuori dalla pista accanto al suo settore. Al prossimo turno deve rientrare dal muro esterno con la velocità di uscita box.'),
 12:('Spin Around','Testacoda','gialla',0,'testacoda','L\'auto con più segnalini Rischio e Gomme (sommati) fa un testacoda. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Gomme o Rischio, tocca all\'NPC più vicino alla testa.\nToglile tutti i segnalini Rischio e mettila nella corsia box dello stesso settore con il segnalino Testacoda: non può usare la sosta di questo turno. Al prossimo turno riparte con la velocità di uscita box.'),
 13:('Brake Failure','Rottura dei freni','nera',1,'rottura_freni','L\'auto con più segnalini Freni ha un guasto ai freni e si ritira dalla gara. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Freni, tocca all\'NPC più vicino alla testa.'),
 14:('Strike the Barrier','Contro le barriere','gialla',3,'barriera','L\'auto con più segnalini Rischio urta le barriere. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Rischio, tocca all\'NPC più vicino alla testa.\nToglile tutti i segnalini Rischio e dalle un segnalino Carrozzeria.\nSe è un NPC, si ritira dalla gara.'),
 15:('Hard Hit','Urto violento','gialla',6,'urto','L\'auto con più segnalini Rischio urta tutte le auto adiacenti. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Rischio, tocca all\'NPC più vicino alla testa. Se non è adiacente a nessuno, urta le barriere e danneggia solo sé stessa.\nOgni auto coinvolta riceve 1 segnalino Carrozzeria e perde tutti i Rischio.\nGli NPC coinvolti si ritirano.'),
 16:('Wheel Rub','Ruote a contatto','verde',7,'ruote','L\'auto con più segnalini Rischio struscia le ruote con tutte le auto adiacenti. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Rischio, tocca all\'NPC più vicino alla testa e adiacente a un\'altra auto.\nOgni auto coinvolta riceve 1 segnalino Gomme e perde tutti i Rischio.\nGli NPC coinvolti vanno ai box (4 caselle).'),
 17:('Collision','Collisione','doppia gialla',-1,'collisione','L\'auto con più segnalini Rischio adiacente ad almeno un\'altra auto la tampona, insieme a tutte le auto adiacenti. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Rischio, tocca all\'NPC più vicino alla testa e adiacente a un\'altra auto. Ogni squadra ha al massimo un\'auto coinvolta: se ne avesse di più, sceglie il proprietario.\nTutte le auto coinvolte ricevono 1 segnalino Carrozzeria e perdono i Rischio.'),
 18:('Wing Damage','Alettone danneggiato','verde',9,'alettone','L\'auto con più segnalini Rischio rompe l\'alettone. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Rischio, tocca all\'NPC più vicino alla testa.\nToglile tutti i segnalini Rischio e dalle un segnalino Alettone.\nSe è un NPC, va ai box (10 caselle).'),
 19:('Transmission Problems','Problemi al cambio','verde',0,'prob_cambio','L\'auto con più segnalini Cambio ne riceve un altro. In caso di parità lo ricevono tutte le auto pari. Se nessuna Auto Giocatore ha segnalini Cambio, tocca all\'NPC più vicino alla testa.\nSe è un NPC, va ai box (15 caselle).'),
 20:('Gear Box Failure','Rottura del cambio','nera',1,'rottura_cambio','L\'auto con più segnalini Cambio rompe il cambio e si ritira dalla gara. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Cambio, tocca all\'NPC più vicino alla testa.\nSe è un NPC, si ritira.'),
 21:('Engine Problems','Problemi al motore','verde',3,'prob_motore','L\'auto con più segnalini Motore ne riceve un altro. In caso di parità lo ricevono tutte le auto pari. Se nessuna Auto Giocatore ha segnalini Motore, tocca all\'NPC più vicino alla testa.\nSe è un NPC, va ai box (15 caselle).'),
 22:('Blown Engine','Motore rotto','nera',6,'rottura_motore','L\'auto con più segnalini Motore rompe il motore e si ritira dalla gara. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Motore, tocca all\'NPC più vicino alla testa.\nSe è un NPC, si ritira.'),
 23:('Mechanical Failure','Guasto meccanico','neroarancio',7,'guasto','L\'auto con più segnalini Usura (di tutti i tipi) deve fermarsi ai box in questo turno, togliere tutta l\'usura e spendere il doppio del tempo previsto. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Usura, tocca all\'NPC più vicino alla testa.\nSe è un NPC, va ai box (20 caselle).'),
 24:('Mechanical Failure','Guasto meccanico','neroarancio',9,'guasto','L\'auto con più segnalini Usura (di tutti i tipi) deve fermarsi ai box in questo turno, togliere tutta l\'usura e spendere il doppio del tempo previsto. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Usura, tocca all\'NPC più vicino alla testa.\nSe è un NPC, va ai box (20 caselle).'),
 25:('Drive-Through Penalty','Drive-through','verde',0,'drive','L\'auto con più segnalini Rischio commette un\'infrazione. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Rischio, tocca all\'NPC più vicino alla testa.\nToglile tutti i segnalini Rischio: deve passare dai box in questo turno senza arretrare, ma non può togliere usura né cambiare le gomme.'),
 26:('Stop & Go Penalty','Stop & Go','verde',1,'stopgo','L\'auto con più segnalini Rischio commette un\'infrazione. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Rischio, tocca all\'NPC più vicino alla testa.\nToglile tutti i segnalini Rischio: deve fermarsi ai box in questo turno e arretrare di 4 caselle, senza togliere usura né cambiare le gomme.'),
 27:('Serious Crash','Incidente grave','rossa',-2,'incidente','L\'auto con più segnalini Rischio adiacente ad almeno un\'altra auto provoca un incidente con tutte le auto adiacenti. Se c\'è parità, sorteggio della squadra. Se nessuna Auto Giocatore ha segnalini Rischio, tocca all\'NPC più vicino alla testa e adiacente a un\'altra auto.\nOgni squadra ha al massimo un\'auto coinvolta. Le auto coinvolte ricevono 3 segnalini Carrozzeria e perdono i Rischio. Gli NPC coinvolti si ritirano.'),
 28:('Suspension Difficulties','Sospensioni in crisi','verde',3,'sosp_diff','Ogni giocatore deve dare 1 segnalino Sospensioni a una delle sue auto in pista.'),
 29:('Suspension Difficulties','Sospensioni in crisi','verde',6,'sosp_diff','Ogni giocatore deve dare 1 segnalino Sospensioni a una delle sue auto in pista.'),
 30:('Tire Wear','Usura delle gomme','verde',7,'usura_gomme','Ogni giocatore deve dare 1 segnalino Gomme a una delle sue auto in pista.'),
 31:('Tire Wear','Usura delle gomme','verde',9,'usura_gomme','Ogni giocatore deve dare 1 segnalino Gomme a una delle sue auto in pista.'),
 32:('Tire Wear','Usura delle gomme','verde',0,'usura_gomme','Ogni giocatore deve dare 1 segnalino Gomme a una delle sue auto in pista.'),
 1:('Weather Change','Cambio meteo','verde',1,'meteo',''),
 2:('Weather Change','Cambio meteo','verde',3,'meteo',''),
 3:('Tire Limits','Limiti delle gomme','verde',6,'limiti',''),
 4:('Tire Limits','Limiti delle gomme','verde',7,'limiti',''),
 5:('Tire Test','Prova delle gomme','verde',9,'prova',''),
 6:('Tire Test','Prova delle gomme','verde',0,'prova',''),
 7:('Suspension Stress','Sospensioni sotto sforzo','verde',1,'sosp_stress','Ogni auto con un segnalino Sospensioni blu ne riceve un altro.'),
 8:('NPC Retirement','Ritiro di un NPC','verde',3,'ritiro_npc','Un NPC si ritira dalla gara. Gira la prossima carta Evento e guarda il numero dei box in basso: si ritira l\'NPC con quella cifra finale più vicino alla testa. Se nessuna auto corrisponde, continua a pescare finché trovi un NPC in gara.'),
}
# testi a tre fasce (gomme rosse / bianche / blu)
FASCE={'meteo':['Se la pista diventa «Bagnata», ogni auto che non va ai box a montare gomme da bagnato prende 2 segnalini Rischio.',
                'Se la pista diventa «Bagnata», ogni auto che non va ai box a montare gomme da bagnato prende 1 segnalino Rischio.',
                'Se la pista diventa «Asciutta», ogni auto che non toglie le gomme da bagnato prende 1 segnalino Gomme.'],
       'meteo_testa':'Gira il segnalino Meteo sull\'altro lato. Si applica alle auto secondo le gomme montate.',
       'limiti':['Ogni auto con gomme rosse prende 1 segnalino Gomme.','Nessun effetto.','Se è asciutto, ogni auto con gomme blu prende 1 segnalino Gomme.'],
       'prova':['Se piove, prende 2 segnalini Rischio e 1 segnalino Gomme.','Se piove, prende 1 segnalino Rischio e 1 segnalino Gomme.','Se è asciutto, prende 2 segnalini Gomme.']}
# Eventi TA: indice del foglio -> (en, it, bandiera, effetto, testo)
EV_TA=[('Blown Tire','Gomma esplosa','verde','gomma_esplosa','L\'auto con più segnalini Gomme fora una gomma e deve fare una sosta ai box di 10 caselle. Se più auto sono pari, usa la Barra squadre.'),
 ('Blown Tire','Gomma esplosa','verde','gomma_esplosa','L\'auto con più segnalini Gomme fora una gomma e deve fare una sosta ai box di 10 caselle. Se più auto sono pari, usa la Barra squadre.'),
 ('Blown Transmission','Cambio rotto','gialla','cambio_rotto','L\'auto con più segnalini Cambio rompe il cambio. Se più auto sono pari, usa la Barra squadre. Bandiera gialla e ripartenza. L\'auto colpita si ritira dalla gara.'),
 ('Brush the Wall','Strisciata sul muro','gialla','muro','Un\'auto adiacente al muro esterno riceve 1 segnalino Carrozzeria rosso. Se più auto sono possibili, usa la Barra squadre.'),
 ('Collision','Collisione','gialla','collisione','Auto adiacenti si scontrano. Se più giocatori hanno auto adiacenti, la Barra squadre sceglie la squadra; quel giocatore sceglie una sua auto come origine dello scontro. Quell\'auto e le auto adiacenti ricevono 2 segnalini Carrozzeria rossi; ogni giocatore ha una sola auto coinvolta. Bandiera gialla: le auto coinvolte ripartono in fondo al gruppo nel loro ordine e possono andare ai box.'),
 ('Debris Caution','Detriti in pista','gialla','detriti','Esposta la bandiera gialla: tutte le auto si rischierano per la ripartenza.'),
 ('Debris Caution','Detriti in pista','gialla','detriti','Esposta la bandiera gialla: tutte le auto si rischierano per la ripartenza.'),
 ('Engine Damage','Motore danneggiato','verde','motore_danno','Dai all\'auto con più segnalini Motore un altro segnalino Motore. Se più auto sono pari, usa la Barra squadre. Se nessuna auto ha segnalini Motore, non succede nulla.'),
 ('Front End Damage','Muso danneggiato','gialla','muso','Un\'auto con un\'altra auto subito davanti riceve 1 segnalino Carrozzeria rosso. La Barra squadre della prossima carta Corsa decide quale. Bandiera gialla e ripartenza.'),
 ('Fuel Miscalculation','Errore di carburante','verde','benzina','L\'auto con più segnalini Carburante ne riceve un altro. Se più auto sono pari, usa la Barra squadre.'),
 ('Gear Box Damage','Cambio danneggiato','verde','cambio_danno','L\'auto con più segnalini Cambio ne riceve un altro. Se più auto sono pari, usa la Barra squadre. Se nessuna auto ha segnalini Cambio, non succede nulla.'),
 ('It\'s Getting Worse','Va sempre peggio','verde','peggio','L\'auto con più segnalini Sospensioni (blu e gialli) riceve 1 segnalino Sospensioni blu. Se più auto sono pari, usa la Barra squadre.'),
 ('Loose','Retrotreno nervoso','verde','sosp_perm','L\'auto con più segnalini Sospensioni blu ne cambia uno con un segnalino Sospensioni giallo. Se più auto sono pari, usa la Barra squadre.'),
 ('Loose','Retrotreno nervoso','verde','sosp_perm','L\'auto con più segnalini Sospensioni blu ne cambia uno con un segnalino Sospensioni giallo. Se più auto sono pari, usa la Barra squadre.'),
 ('Marbles','Gomma sull\'asfalto','verde','marbles','L\'auto in testa di ogni giocatore riceve 1 segnalino Gomme.'),
 ('Marbles','Gomma sull\'asfalto','verde','marbles','L\'auto in testa di ogni giocatore riceve 1 segnalino Gomme.'),
 ('Overcast','Cielo coperto','verde','coperto','Ogni squadra può rimettere nella scorta 1 segnalino Gomme di una sua auto, a scelta del proprietario.'),
 ('Pile-Up','Carambola','gialla','carambola','Pesca la prossima carta e guarda la Barra squadre. La prima squadra dà 2 segnalini Carrozzeria rossi alla sua auto più avanti. La seconda dà 1 segnalino rosso alla sua prima auto dietro la prima colpita. La terza dà 1 segnalino grigio alla sua prima auto dietro la precedente, e così via finché ogni giocatore ha colpito un\'auto o è stato saltato.'),
 ('Rain','Pioggia','rossa','pioggia','La prima volta che esce, mettila accanto alla pista: la pioggia si avvicina. La seconda volta, se è stato completato almeno un giro, la gara finisce subito per pioggia.'),
 ('Rain','Pioggia','rossa','pioggia','La prima volta che esce, mettila accanto alla pista: la pioggia si avvicina. La seconda volta, se è stato completato almeno un giro, la gara finisce subito per pioggia.'),
 ('Spinout','Testacoda','verde','spinout','L\'auto con più segnalini Gomme arretra dritta di 10 caselle e poi scende nella corsia interna. Se più auto sono pari, usa la Barra squadre. Aggiungi 1 segnalino Gomme a quell\'auto.'),
 ('Sun on the Track','Sole in pista','verde','sole','Ogni squadra deve mettere 1 segnalino Gomme su una sua auto, a scelta del proprietario.'),
 ('Tight','Avantreno duro','verde','sosp_perm','L\'auto con più segnalini Sospensioni ne cambia uno blu con un segnalino Sospensioni giallo. Se più auto sono pari, usa la Barra squadre.'),
 ('Tight','Avantreno duro','verde','sosp_perm','L\'auto con più segnalini Sospensioni ne cambia uno blu con un segnalino Sospensioni giallo. Se più auto sono pari, usa la Barra squadre.'),
 ('Debris Caution','Detriti in pista','gialla','detriti','Esposta la bandiera gialla: tutte le auto si rischierano per la ripartenza.'),
 ('Blown Engine','Motore rotto','gialla','motore_rotto','L\'auto con più segnalini Motore rompe il motore. Se più auto sono pari, usa la Barra squadre. Bandiera gialla e ripartenza. L\'auto colpita si ritira dalla gara.')]
