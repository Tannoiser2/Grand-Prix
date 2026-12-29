// Il telefono del pilota: entra nella stanza col QR code, tiene le carte in mano e decide da qui.
// La pista resta sulla TV: quando scegli carta e auto, i numeri delle caselle d'arrivo compaiono sia qui sia sulla TV.
import { creaRete, RADICE, unisci } from './rete.js';

const VERSIONE = '__VERSIONE__';
const q = new URLSearchParams(location.search);
const app = document.getElementById('app');
const COLORI = ['#e62929', '#2473eb', '#fac214', '#33b84d', '#9e4dd9', '#fa801a', '#1abfcc', '#f266b3', '#9e7347', '#cccccf', '#73cc1a'];
const DURATA = { gomme: 1, sosp: 1, freni: 5, alettone: 5, cambio: 10, motore: 10, carrozzeria: 0 };
const NOMI_U = { gomme: 'Gomme', sosp: 'Sospensioni', freni: 'Freni', alettone: 'Alettone', cambio: 'Cambio', motore: 'Motore', carrozzeria: 'Carrozzeria',
  sosp_t: 'Sospensioni blu', carro_t: 'Carrozzeria grigia', benzina: 'Carburante', sosp_p: 'Sospensioni gialle', carro_p: 'Carrozzeria rossa' };
const ICONA_U = { gomme: 'tire_wear_1', sosp: 'suspension_wear_1', freni: 'brake_wear_5', alettone: 'wing_wear_5', cambio: 'transmission_wear_10',
  motore: 'engine_wear_10', carrozzeria: 'catastrophic_wear', sosp_t: 'temporary_suspension', carro_t: 'temporary_body', benzina: 'temporary_fuel',
  sosp_p: 'permanent_suspension', carro_p: 'permanent_serious_body' };
const ICONA_TA = { gomme: 'temporary_tires', cambio: 'permanent_transmission', motore: 'permanent_engine' };
const TEMP_TA = ['gomme', 'sosp_t', 'carro_t', 'benzina'];
const MOV = { solo: 'Solitario', linea: 'In fila', scia: 'In scia', insegui: 'Inseguimento', testa: 'Di testa' };

let CARTE = {};
let rete = null;
let uid = '';
let codice = (q.get('s') || '').toUpperCase().slice(0, 4);
let nome = '';
try { nome = localStorage.getItem('grandprix_nome') || ''; } catch (e) { /* ok */ }
let D = null;          // stato pubblicato dalla TV
let dentro = false;
let errore = '';
let scheda = 'gioca';
let selC = -1;
let selA = -1;
let selO = -1;
let scarto = [];
let box = {};
let gomme = {};
let inviata = -1;
let chiesta = '';
let ingrandita = '';

function el(tag, attr, figli) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attr || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k === 'testo') e.textContent = v;
    else if (k === 'tocca') e.addEventListener('click', v);
    else if (k === 'classe') e.className = v;
    else e.setAttribute(k, v === true ? '' : v);
  }
  for (const f of figli || []) if (f) e.appendChild(f);
  return e;
}
const G = () => (D && D.st ? D.st.gioco : 'GP');
const pref = () => (G() === 'GP' ? 'gp' : 'ta');
const carta = (tipo, id) => (CARTE[pref() + '_' + tipo] || []).find((c) => c.id === id) || {};
const imgCarta = (tipo, id) => 'img/carte/' + (carta(tipo, id).img || '');
const imgAuto = (num) => `img/auto/${pref()}/n${num}_a.webp`;
const segn = (n) => `img/segnalini/${pref()}/${n}.webp`;
const iconaU = (t) => (G() === 'TA' && ICONA_TA[t] ? ICONA_TA[t] : ICONA_U[t] || 'close_call');

async function entra() {
  errore = '';
  try {
    if (!rete) { const r = creaRete(); uid = await r.init(); rete = r; }
    const h = await rete.get(`${RADICE}/${codice}/host`);
    if (!h) { errore = 'La stanza ' + codice + ' non esiste'; disegna(); return; }
    try { localStorage.setItem('grandprix_nome', nome); } catch (e) { /* ok */ }
    await rete.set(`${RADICE}/${codice}/seats/${uid}`, { uid, name: nome.trim().slice(0, 16) || 'Pilota', volto: 0 });
    dentro = true;
    rete.on(`${RADICE}/${codice}/game`, (v) => {
      const j = unisci(v);
      if (!j) return;
      try { D = JSON.parse(j); } catch (e) { return; }
      disegna();
    });
    rete.onConnessione = () => disegna();
    disegna();
  } catch (e) {
    errore = String(e?.message || e);
    disegna();
  }
}
const manda = (k, v) => rete.push(`${RADICE}/${codice}/acts`, { s: uid, k, v: JSON.stringify(v) });

function mioPosto() {
  if (!D || !D.st) return -1;
  return D.st.giocatori.findIndex((g) => g.id === uid);
}
function rispondi(r) {
  inviata = D.nr;
  manda('r', { nr: D.nr, r });
  selC = -1; selA = -1; selO = -1; scarto = []; box = {}; gomme = {}; chiesta = '';
  disegna();
}
function prova(a, c, modo) {
  chiesta = `${D.nr}:${a}:${c}`;
  selO = -1;
  manda('prova', { a, c, modo: modo || '' });
}
function opzioni(a, c) {
  const o = D.opz && D.opz[uid];
  if (!o || o.nr !== D.nr || o.a !== a || (c >= 0 && o.c !== c)) return null;
  return o.opz;
}

// ---------------------------------------------------------------- pagine
function disegna() {
  app.innerHTML = '';
  if (!dentro) { paginaIngresso(); return; }
  if (!D || !D.st) { paginaAttesa('Sei nella stanza ' + codice + '. Aspetta che la gara parta sulla TV.'); return; }
  const io = mioPosto();
  if (io < 0) { paginaAttesa('La gara è partita senza di te: segui la corsa sulla TV.'); return; }
  const st = D.st;
  const g = st.giocatori[io];
  document.documentElement.style.setProperty('--col', COLORI[(g.colore ?? io) % COLORI.length]);
  app.appendChild(el('div', { classe: 'testa' }, [
    el('img', { classe: 'logo', src: G() === 'GP' ? 'logo_gp.webp' : 'logo_ta.webp', alt: '' }),
    el('div', { classe: 'nome', testo: g.nome }),
    el('div', { classe: 'giro', testo: st.finita ? 'Arrivo' : `Giro ${D.giro || 1}/${st.giri}` })]));
  if (st.finita) { paginaFine(io); return; }
  const r = st.richiesta;
  const mio = r && r.g === io && inviata !== D.nr;
  if (inviata === D.nr && r && r.g === io) {
    // ho risposto: aspetto lo stato nuovo
  }
  let titolo = '';
  if (!r) titolo = 'Fine del turno...';
  else if (mio) titolo = { azione: 'Tocca a te!', gomme: 'Scegli le gomme', box: 'Soste ai box', scelta: 'Devi scegliere', morbide: 'Gomme morbide?', squadra: 'Gioco di squadra', scarto: 'Vuoi scartare?' }[r.tipo] || 'Tocca a te';
  else titolo = `Tocca a ${st.giocatori[r.g]?.nome || ''}`;
  app.appendChild(el('div', { classe: 'cosa' + (mio ? '' : ' fermo') }, [el('span', { testo: titolo })]));
  const c = el('div', { classe: 'corpo' });
  app.appendChild(c);
  let piede = null;
  if (scheda === 'gioca') piede = mio ? corpoDecisione(c, io, r) : corpoMano(c, io);
  else if (scheda === 'ordine') corpoOrdine(c, io);
  else corpoAuto(c, io);
  if (piede) app.appendChild(piede);
  app.appendChild(el('div', { classe: 'schede' }, [['gioca', 'Gioca'], ['ordine', 'Ordine'], ['auto', 'Le mie auto']].map(([k, t]) => el('div', { classe: scheda === k ? 'qui' : '', testo: t, tocca: () => { scheda = k; disegna(); } }))));
  if (ingrandita) app.appendChild(el('div', { classe: 'big', tocca: () => { ingrandita = ''; disegna(); } }, [el('img', { src: ingrandita, alt: '' })]));
}

function paginaIngresso() {
  const c = el('div', { classe: 'ingresso' });
  c.appendChild(el('img', { classe: 'l', src: 'splash.webp', alt: '' }));
  const ic = el('input', { maxlength: 4, placeholder: 'CODICE', value: codice, autocapitalize: 'characters' });
  const inn = el('input', { maxlength: 16, placeholder: 'Il tuo nome', value: nome });
  ic.addEventListener('input', () => { codice = ic.value.toUpperCase(); });
  inn.addEventListener('input', () => { nome = inn.value; });
  c.appendChild(ic);
  c.appendChild(inn);
  c.appendChild(el('button', { classe: 'ok', style: 'flex:none', testo: 'Entra ai box', tocca: () => { if (codice.length === 4) entra(); } }));
  if (errore) c.appendChild(el('div', { classe: 'err', testo: errore }));
  app.appendChild(c);
}
function paginaAttesa(t) {
  const c = el('div', { classe: 'ingresso' });
  c.appendChild(el('img', { classe: 'l', src: 'splash.webp', alt: '' }));
  c.appendChild(el('div', { classe: 'nota', testo: t }));
  app.appendChild(c);
}

function vediCarta(tipo, id, attr) {
  const d = el('div', Object.assign({ classe: 'carta' }, attr || {}), [el('img', { src: imgCarta(tipo, id), alt: carta(tipo, id).nome || '' })]);
  return d;
}
function usure(a) {
  const s = el('span', { classe: 'usure' });
  for (const [t, n] of Object.entries(a.usura || {})) for (let i = 0; i < n; i++) s.appendChild(el('img', { src: segn(iconaU(t)), alt: NOMI_U[t] || t }));
  for (let i = 0; i < (a.rischio || 0); i++) s.appendChild(el('img', { src: 'img/segnalini/gp/close_call.webp', alt: 'Rischio' }));
  return s;
}
function rigaAuto(id, attr) {
  const a = D.st.auto[id];
  const pos = (D.ordine || []).indexOf(id) + 1;
  const n = Object.values(a.usura || {}).reduce((x, y) => x + y, 0);
  let info = a.tipo === 'G' ? `Usura ${n}` : 'NPC';
  if (a.stato === 'box') info += ' - ai box';
  if (a.stato === 'fuori_pista') info += ' - fuori pista';
  if (G() === 'GP' && a.tipo === 'G') info += ` - gomme ${a.gomme}` + (a.cambiate ? '' : ' (da cambiare)');
  return el('div', Object.assign({ classe: 'auto' }, attr || {}), [
    el('div', { classe: 'pos', testo: pos ? String(pos) : '-' }),
    el('img', { classe: 'car', src: imgAuto(a.num), alt: '' }),
    el('div', { classe: 'num', testo: '#' + a.num }),
    el('div', { classe: 'info' }, [document.createTextNode(info + ' '), usure(a)])]);
}

function corpoMano(c, io) {
  const g = D.st.giocatori[io];
  c.appendChild(el('div', { classe: 'titoletto', testo: 'Le tue carte' }));
  c.appendChild(el('div', { classe: 'mano' }, g.mano.map((id) => vediCarta('corsa', id, { tocca: () => { ingrandita = imgCarta('corsa', id); disegna(); } }))));
  c.appendChild(el('div', { classe: 'titoletto', testo: 'Le tue auto' }));
  for (const id of g.auto) c.appendChild(rigaAuto(id));
  return null;
}

function corpoDecisione(c, io, r) {
  const g = D.st.giocatori[io];
  switch (r.tipo) {
    case 'azione': return decidiAzione(c, io, g);
    case 'gomme': return decidiGomme(c, g);
    case 'box': return decidiBox(c, g);
    case 'scelta': return decidiScelta(c, r);
    case 'morbide': return decidiMovimento(c, r.a, r.c, 'morbide', () => rispondi({ usa: false }), 'Non usarle',
      `Puoi muovere ancora #${D.st.auto[r.a].num} con la velocità box della carta (${carta('corsa', r.c).box}), in movimento solitario. L'auto prende un segnalino Gomme.`);
    case 'squadra': return decidiSquadra(c, r);
    case 'scarto': return decidiScarto(c, g);
    default: return null;
  }
}

function decidiAzione(c, io, g) {
  c.appendChild(el('div', { classe: 'titoletto', testo: '1. Scegli la carta' }));
  c.appendChild(el('div', { classe: 'mano' }, g.mano.map((id) => vediCarta('corsa', id, { classe: 'carta' + (selC === id ? ' sel' : ''), tocca: () => { selC = selC === id ? -1 : id; selO = -1; if (selC >= 0 && selA >= 0) prova(selA, selC); disegna(); } }))));
  if (selC >= 0) {
    const k = carta('corsa', selC);
    c.appendChild(el('div', { classe: 'nota' }, [el('b', { testo: `${k.nome}: ` }), document.createTextNode(`${MOV[k.mov] || ''}, velocità ${k.vel}, box ${k.box}. ${k.testo || ''}`)]));
  }
  c.appendChild(el('div', { classe: 'titoletto', testo: '2. Scegli l\'auto' }));
  const att = D.attivabili || [];
  for (const id of att) c.appendChild(rigaAuto(id, { classe: 'auto' + (selA === id ? ' sel' : ''), tocca: () => { selA = selA === id ? -1 : id; selO = -1; if (selC >= 0 && selA >= 0) prova(selA, selC); disegna(); } }));
  let pronto = false;
  if (selC >= 0 && selA >= 0) {
    c.appendChild(el('div', { classe: 'titoletto', testo: '3. Dove arriva? (numeri anche sulla TV)' }));
    pronto = mostraOpzioni(c, selA, selC);
  }
  const btn = [];
  if (D.passa) btn.push(el('button', { testo: 'Passa', tocca: () => rispondi(D.passa) }));
  if (selA >= 0 && D.st.auto[selA].tipo === 'G' && D.st.auto[selA].ctrl === io && selO < 0) btn.push(el('button', { testo: 'Ritira l\'auto', tocca: () => { if (confirm('Ritirare l\'auto #' + D.st.auto[selA].num + '?')) rispondi({ k: 'ritira', a: selA }); } }));
  btn.push(el('button', { classe: 'ok', testo: 'Conferma', disabled: !pronto || selO < 0, tocca: () => { const o = opzioni(selA, selC); rispondi({ k: 'carta', c: selC, a: selA, sig: o[selO].sig }); } }));
  return el('div', { classe: 'piede' }, btn);
}

function mostraOpzioni(c, a, cc) {
  const o = opzioni(a, cc);
  if (!o) { c.appendChild(el('div', { classe: 'nota', testo: 'Calcolo le mosse...' })); return false; }
  if (!o.length) { c.appendChild(el('div', { classe: 'nota', testo: 'Nessuna mossa possibile.' })); return false; }
  c.appendChild(el('div', { classe: 'opz' }, o.map((x, i) => el('button', { classe: selO === i ? 'sel' : '', tocca: () => { selO = i; manda('vedi', { i }); disegna(); } }, [
    el('span', { classe: 'n', testo: String(x.n) }), document.createTextNode((x.t || '') + (x.var > 1 ? ` (${x.var} varianti)` : ''))]))));
  return true;
}

function decidiMovimento(c, a, cc, modo, rinuncia, testoR, spieg) {
  c.appendChild(el('div', { classe: 'nota', testo: spieg }));
  if (chiesta !== `${D.nr}:${a}:${cc}`) prova(a, cc, modo);
  const ok = mostraOpzioni(c, a, cc);
  return el('div', { classe: 'piede' }, [el('button', { testo: testoR, tocca: rinuncia }),
    el('button', { classe: 'ok', testo: 'Conferma', disabled: !ok || selO < 0, tocca: () => { const o = opzioni(a, cc); rispondi(modo === 'morbide' ? { usa: true, sig: o[selO].sig } : { b: a, sig: o[selO].sig }); } })]);
}

function decidiSquadra(c, r) {
  c.appendChild(el('div', { classe: 'nota', testo: 'Scegli un\'altra tua auto: avanza di 3 caselle in scia.' }));
  for (const id of r.altre) c.appendChild(rigaAuto(id, { classe: 'auto' + (selA === id ? ' sel' : ''), tocca: () => { selA = id; selO = -1; prova(id, -1, 'squadra'); disegna(); } }));
  let ok = false;
  if (selA >= 0) ok = mostraOpzioni(c, selA, -1);
  return el('div', { classe: 'piede' }, [el('button', { testo: 'Rinuncia', tocca: () => rispondi({ b: -1 }) }),
    el('button', { classe: 'ok', testo: 'Conferma', disabled: !ok || selO < 0, tocca: () => { const o = opzioni(selA, -1); rispondi({ b: selA, sig: o[selO].sig }); } })]);
}

function seg(voci, scelto, f) {
  return el('div', { classe: 'seg' }, voci.map(([k, t]) => el('button', { classe: scelto === k ? 'on' : '', testo: t, tocca: () => { f(k); disegna(); } })));
}

function decidiGomme(c, g) {
  const bag = D.st.meteo === 'bagnato';
  c.appendChild(el('div', { classe: 'nota', testo: bag ? 'Piove: si parte con le gomme da bagnato.' : 'Le morbide, una volta per giro, ti fanno muovere ancora con la velocità box della carta (con un segnalino Gomme). Ricorda: in gara devi cambiare tipo di gomme almeno una volta.' }));
  g.auto.forEach((id, i) => {
    if (!gomme[id]) gomme[id] = bag ? 'bagnato' : (i === 0 ? 'morbide' : 'dure');
    c.appendChild(rigaAuto(id));
    if (!bag) c.appendChild(seg([['morbide', 'Morbide'], ['dure', 'Dure']], gomme[id], (k) => { gomme[id] = k; }));
  });
  return el('div', { classe: 'piede' }, [el('button', { classe: 'ok', testo: 'Conferma', tocca: () => rispondi({ gomme: Object.fromEntries(Object.entries(gomme).map(([k, v]) => [String(k), v])) }) })]);
}

function decidiBox(c, g) {
  const gp = G() === 'GP';
  const rip = D.st.ripartenza || '';
  c.appendChild(el('div', { classe: 'nota', testo: gp ? (rip ? 'Ripartenza: chi si ferma riparte in fondo al gruppo senza perdere caselle.' : 'Ogni segnalino tolto fa arretrare l\'auto: Gomme e Sospensioni 1, Freni e Alettone 5, Cambio e Motore 10. Cambiare gomme costa almeno 2.') : 'Ai box si tolgono tutti i segnalini temporanei. Con bandiera verde si arretra di 5 caselle; con la gialla si riparte in fondo al gruppo.' }));
  for (const id of g.auto) {
    const a = D.st.auto[id];
    if (a.stato !== 'pista') continue;
    if (!box[id]) {
      box[id] = { box: !!a.box_forzato, togli: [], gomme: '' };
      if (gp) for (const t of Object.keys(a.usura || {})) if (DURATA[t] > 0) box[id].togli.push(t);
    }
    const d = box[id];
    c.appendChild(rigaAuto(id));
    if (a.box_forzato) c.appendChild(el('div', { classe: 'titoletto', testo: 'Sosta obbligatoria' }));
    c.appendChild(seg([[false, 'Resta in pista'], [true, 'Ai box']], d.box, (k) => { d.box = k; }));
    if (gp && d.box) {
      const rip2 = Object.keys(a.usura || {}).filter((t) => DURATA[t] > 0);
      if (rip2.length) c.appendChild(el('div', { classe: 'seg' }, rip2.map((t) => el('button', { classe: d.togli.includes(t) ? 'on' : '', testo: `${NOMI_U[t]} x${a.usura[t]}`, tocca: () => { if (d.togli.includes(t)) d.togli = d.togli.filter((x) => x !== t); else d.togli.push(t); disegna(); } }))));
      c.appendChild(seg([['', 'Stesse gomme'], ['morbide', 'Morbide'], ['dure', 'Dure'], ['bagnato', 'Bagnato']], d.gomme, (k) => { d.gomme = k; }));
      let costo = d.togli.reduce((s, t) => s + DURATA[t] * (a.usura[t] || 0), 0);
      if (d.gomme && d.gomme !== a.gomme) costo = Math.max(costo, 2);
      if (!rip) c.appendChild(el('div', { classe: 'titoletto', testo: `Arretra di ${costo} caselle` }));
    } else if (!gp && d.box) {
      const tmp = TEMP_TA.filter((t) => a.usura?.[t]).map((t) => `${NOMI_U[t]} x${a.usura[t]}`);
      c.appendChild(el('div', { classe: 'nota', testo: 'Toglie: ' + (tmp.join(', ') || 'nessun segnalino temporaneo') }));
    }
  }
  return el('div', { classe: 'piede' }, [el('button', { classe: 'ok', testo: 'Conferma', tocca: () => rispondi({ auto: Object.fromEntries(Object.entries(box).map(([k, v]) => [String(k), v])) }) })]);
}

function decidiScelta(c, r) {
  c.appendChild(el('div', { classe: 'nota', testo: r.testo || 'Scegli' }));
  if (r.cosa === 'meteo') {
    return el('div', { classe: 'piede' }, [el('button', { classe: 'blu', testo: 'Ai box a cambiare', tocca: () => rispondi({ v: 'box' }) }), el('button', { testo: 'Resto: penalità', tocca: () => rispondi({ v: 'penalita' }) })]);
  }
  for (const id of r.opz) c.appendChild(rigaAuto(id, { tocca: () => rispondi({ a: id }) }));
  return null;
}

function decidiScarto(c, g) {
  c.appendChild(el('div', { classe: 'nota', testo: 'Tocca le carte da scartare: poi pescherai fino a riempire la mano.' }));
  c.appendChild(el('div', { classe: 'mano' }, g.mano.map((id) => el('div', { classe: 'carta' + (scarto.includes(id) ? ' via' : ''), tocca: () => { if (scarto.includes(id)) scarto = scarto.filter((x) => x !== id); else scarto.push(id); disegna(); } }, [
    el('img', { src: imgCarta('corsa', id), alt: '' }), scarto.includes(id) ? el('div', { classe: 'x', testo: 'SCARTA' }) : null]))));
  return el('div', { classe: 'piede' }, [el('button', { classe: 'ok', testo: scarto.length ? `Scarta ${scarto.length} carte` : 'Tengo tutte le carte', tocca: () => rispondi({ carte: scarto.slice() }) })]);
}

function corpoOrdine(c, io) {
  c.appendChild(el('div', { classe: 'titoletto', testo: 'Ordine di gara' }));
  for (const id of D.ordine || []) {
    const a = D.st.auto[id];
    const r = rigaAuto(id);
    if (a.tipo === 'G') r.style.borderColor = COLORI[(D.st.giocatori[a.ctrl]?.colore ?? a.ctrl) % COLORI.length];
    c.appendChild(r);
  }
}
function corpoAuto(c, io) {
  const g = D.st.giocatori[io];
  for (const id of g.auto) c.appendChild(rigaAuto(id));
  if (D.st.ultimo_evento != null) {
    c.appendChild(el('div', { classe: 'titoletto', testo: 'Ultima carta Evento' }));
    const ev = carta('eventi', D.st.ultimo_evento);
    c.appendChild(el('div', { classe: 'mano' }, [vediCarta('eventi', D.st.ultimo_evento, { tocca: () => { ingrandita = imgCarta('eventi', D.st.ultimo_evento); disegna(); } }),
      el('div', { classe: 'nota', style: 'grid-column: span 2', testo: (ev.nome || '') + ': ' + (ev.testo || '') })]));
  }
}
function paginaFine(io) {
  const st = D.st;
  const ord = st.giocatori.map((g, i) => i).sort((x, y) => st.giocatori[y].punti - st.giocatori[x].punti);
  app.appendChild(el('div', { classe: 'cosa' }, [el('span', { testo: ord[0] === io ? 'Hai vinto!' : `Vince ${st.giocatori[ord[0]].nome}` })]));
  const c = el('div', { classe: 'corpo' });
  c.appendChild(el('table', {}, ord.map((i, k) => el('tr', {}, [el('td', { classe: 'p', testo: String(k + 1) }), el('td', { testo: st.giocatori[i].nome }), el('td', { classe: 't', testo: st.giocatori[i].punti + ' pt' })]))));
  for (const id of st.giocatori[io].auto) {
    const a = st.auto[id];
    c.appendChild(el('div', { classe: 'auto' }, [el('div', { classe: 'pos', testo: a.squalif ? 'SQ' : String(a.pos) }), el('img', { classe: 'car', src: imgAuto(a.num), alt: '' }), el('div', { classe: 'num', testo: '#' + a.num }), el('div', { classe: 'info', testo: (a.punti || 0) + ' punti' })]));
  }
  app.appendChild(c);
}

fetch('dati/carte.json?v=' + VERSIONE).then((r) => r.json()).then((j) => { CARTE = j; disegna(); }).catch(() => {});
disegna();
if (codice.length === 4 && nome.trim()) entra();
