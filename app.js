// Accento Zero – App-Logik
'use strict';
(() => {
  const $app = document.getElementById('app');
  const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const fmt = v => v.toFixed(2).replace('.', ',');
  const today = () => new Date().toISOString().slice(0, 10);
  const byW = Object.fromEntries(WORDS.map(x => [x.w, x]));

  // ---------- Speicher ----------
  const KEY = 'accentozero.v1';
  let S = { cal: null, hist: [], days: [], diagDone: false, showIpa: true };
  try { const raw = localStorage.getItem(KEY); if (raw) S = Object.assign(S, JSON.parse(raw)); } catch (_) {}
  const save = () => { try { localStorage.setItem(KEY, JSON.stringify(S)); } catch (_) {} };

  // ---------- Icons ----------
  const I = {
    mic: '<svg width="34" height="34" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/></svg>',
    stop: '<svg width="30" height="30" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><rect x="6" y="6" width="12" height="12" rx="2"/></svg>',
    x: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg>',
    flame: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#FF5A36" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 2c1 4 5 6 5 11a5 5 0 0 1-10 0c0-3 2-4 2-7 2 1 3 3 3 3"/></svg>',
    home: '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M3 11l9-7 9 7v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"/></svg>',
    chart: '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/></svg>',
    play: '<svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M7 4l13 8-13 8z"/></svg>'
  };

  // ---------- Aufnahme ----------
  const Rec = {
    ac: null, stream: null, finish: null,
    async ensure() {
      if (!this.ac) this.ac = new (window.AudioContext || window.webkitAudioContext)();
      if (this.ac.state !== 'running') await this.ac.resume();
      if (!this.stream || this.stream.getTracks().some(t => t.readyState !== 'live')) {
        this.stream = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: false, noiseSuppression: false, autoGainControl: false } });
      }
    },
    async record(maxSec) {
      await this.ensure();
      const ac = this.ac, src = ac.createMediaStreamSource(this.stream);
      const node = ac.createScriptProcessor(4096, 1, 1), mute = ac.createGain();
      mute.gain.value = 0; src.connect(node); node.connect(mute); mute.connect(ac.destination);
      const chunks = [], rate = ac.sampleRate, bufSec = 4096 / rate;
      let floor = null, started = false, quiet = 0, total = 0, n = 0;
      return new Promise(resolve => {
        const done = () => {
          if (!this.finish) return;
          this.finish = null;
          try { node.disconnect(); src.disconnect(); mute.disconnect(); } catch (_) {}
          const len = chunks.reduce((s, c) => s + c.length, 0), data = new Float32Array(len);
          let o = 0; for (const c of chunks) { data.set(c, o); o += c.length; }
          resolve({ data, rate, started });
        };
        this.finish = done;
        node.onaudioprocess = e => {
          const d = e.inputBuffer.getChannelData(0);
          chunks.push(new Float32Array(d));
          let s = 0; for (let i = 0; i < d.length; i++) s += d[i] * d[i];
          const r = Math.sqrt(s / d.length); n++; total += bufSec;
          if (n <= 3) { floor = floor == null ? r : Math.min(floor, r); return; }
          if (!started && r > Math.max(floor * 4, 0.006)) started = true;
          if (started) { quiet = r < Math.max(floor * 2.5, 0.004) ? quiet + 1 : 0; if (quiet * bufSec > 0.6) done(); }
          if (total > maxSec || (!started && total > 4)) done();
        };
      });
    },
    stop() { if (this.finish) this.finish(); },
    release() { if (this.stream) { this.stream.getTracks().forEach(t => t.stop()); this.stream = null; } }
  };

  function wavBlob(data, rate) {
    const n = data.length, buf = new ArrayBuffer(44 + n * 2), v = new DataView(buf);
    const w = (o, s) => { for (let i = 0; i < s.length; i++) v.setUint8(o + i, s.charCodeAt(i)); };
    w(0, 'RIFF'); v.setUint32(4, 36 + n * 2, true); w(8, 'WAVE'); w(12, 'fmt '); v.setUint32(16, 16, true);
    v.setUint16(20, 1, true); v.setUint16(22, 1, true); v.setUint32(24, rate, true); v.setUint32(28, rate * 2, true);
    v.setUint16(32, 2, true); v.setUint16(34, 16, true); w(36, 'data'); v.setUint32(40, n * 2, true);
    for (let i = 0; i < n; i++) { const s = Math.max(-1, Math.min(1, data[i])); v.setInt16(44 + i * 2, s < 0 ? s * 0x8000 : s * 0x7fff, true); }
    return new Blob([buf], { type: 'audio/wav' });
  }
  let lastClip = null, player = null;
  function playLast() {
    if (!lastClip) return;
    try {
      if (!player) { player = new Audio(); player.setAttribute('playsinline', ''); }
      if (player.src) URL.revokeObjectURL(player.src);
      player.src = URL.createObjectURL(wavBlob(lastClip.data, lastClip.rate));
      player.play().catch(() => toast('Riproduzione non riuscita.'));
    } catch (_) { toast('Riproduzione non riuscita.'); }
  }

  // ---------- Auswertung ----------
  const DEF = { E: 0.42, O: 0.33 };
  function thr(F) {
    const L = S.hist.filter(h => famOf(h.v) === F && h.p != null).slice(-80).map(h => ({ p: h.p, closed: isClosed(h.v) }));
    const c = L.filter(x => x.closed).length;
    return c >= 3 && L.length - c >= 3 ? DSP.bestSplit(L).t : DEF[F];
  }
  function judge(v, p, t) {
    const ok = (p < t) === isClosed(v);
    return ok ? (Math.abs(p - t) > 0.07 ? 'top' : 'quasi') : 'no';
  }
  function stats(F) {
    const t = thr(F);
    const L = S.hist.filter(h => famOf(h.v) === F && h.p != null).slice(-40);
    const cl = L.filter(h => isClosed(h.v)).map(h => h.p), op = L.filter(h => !isClosed(h.v)).map(h => h.p);
    if (cl.length < 2 || op.length < 2) return { t, n: L.length };
    const mean = a => a.reduce((s, x) => s + x, 0) / a.length;
    const sd = a => { const k = mean(a); return Math.sqrt(a.reduce((s, x) => s + (x - k) ** 2, 0) / (a.length - 1)); };
    const gap = mean(op) - mean(cl), d = gap / Math.max(0.02, Math.sqrt((sd(cl) ** 2 + sd(op) ** 2) / 2));
    const acc = L.filter(h => judge(h.v, h.p, t) !== 'no').length / L.length;
    return { t, n: L.length, gap, d, acc, kons: d >= 3 ? 'alta' : d >= 1.5 ? 'media' : 'bassa' };
  }
  function lastByWord() {
    const m = {};
    for (const h of S.hist) if (h.p != null) m[h.w] = h;
    return m;
  }
  function errorWords() {
    const m = lastByWord(), t = { E: thr('E'), O: thr('O') };
    return Object.values(m).filter(h => judge(h.v, h.p, t[famOf(h.v)]) === 'no').map(h => h.w);
  }
  function streak() {
    const set = new Set(S.days); let d = new Date(), n = 0;
    if (!set.has(today())) d.setDate(d.getDate() - 1);
    while (set.has(d.toISOString().slice(0, 10))) { n++; d.setDate(d.getDate() - 1); }
    return n;
  }

  async function measureClip(clip, v) {
    const x = await DSP.resample(clip.data, clip.rate);
    if (!clip.started) return { err: 'silence' };
    return DSP.openness(x, famOf(v), S.cal);
  }

  // ---------- UI-Helfer ----------
  let view = 'home', sess = null, busy = false;
  function toast(t) {
    const el = document.createElement('div'); el.className = 'toast'; el.setAttribute('role', 'status'); el.textContent = t;
    document.body.appendChild(el); setTimeout(() => el.remove(), 2600);
  }
  const nav = () => `<nav class="nav"><button data-act="go" data-to="home" class="${view === 'home' ? 'on' : ''}">${I.home}Oggi</button><button data-act="go" data-to="progress" class="${view === 'progress' ? 'on' : ''}">${I.chart}Progressi</button></nav>`;
  const pos = p => Math.max(3, Math.min(97, (p + 0.1) / 1.2 * 100));
  function meter(p, t, v) {
    const closed = isClosed(v), j = judge(v, p, t);
    const col = j === 'top' ? 'var(--ok)' : j === 'quasi' ? '#E0A200' : 'var(--red)';
    const tl = closed ? 0 : pos(t), tw = closed ? pos(t) : 100 - pos(t);
    return `<div class="meter" role="img" aria-label="Apertura ${fmt(p)}, soglia ${fmt(t)}"><div class="trk"></div><div class="tgt" style="left:${tl}%;width:${tw}%"></div><div class="thr" style="left:${pos(t)}%"></div><div class="dot" style="left:${pos(p)}%;background:${col}"></div></div><div class="axis"><span>chiusa</span><span>aperta</span></div>`;
  }
  const vowelName = v => ({ e: 'é chiusa', E: 'è aperta', o: 'ó chiusa', O: 'ò aperta' }[v]);

  // ---------- Screens ----------
  function render() {
    if (view === 'home') return renderHome();
    if (view === 'progress') return renderProgress();
    if (view === 'calib') return renderCalib();
    if (view === 'run') return renderRun();
    if (view === 'end') return renderEnd();
  }

  function statCard(F) {
    const s = stats(F), name = F === 'E' ? 'e · é / è' : 'o · ó / ò';
    if (s.gap == null) return `<div class="card stat"><div class="eyebrow">${name}</div><div class="mute" style="margin-top:6px">Ancora pochi dati</div></div>`;
    return `<div class="card stat"><div class="eyebrow">${name}</div><div class="big">${Math.round(s.acc * 100)}%</div><div class="mute" style="font-size:14px">distanza ${fmt(s.gap)} · costanza ${s.kons}</div></div>`;
  }

  function renderHome() {
    const st = streak(), errs = errorWords();
    let hero;
    if (!DSP.calibOk(S.cal)) {
      hero = `<div class="hero"><span class="eyebrow">Primo passo</span><h1>Calibra la tua voce</h1><span>Tre vocali tenute: i, a, u. Serve a misurare le tue e e o.</span><button class="btn" data-act="calib">Inizia la calibrazione</button></div>`;
    } else if (!S.diagDone) {
      hero = `<div class="hero"><span class="eyebrow">Diagnosi · 20 parole</span><h1>Dove sta il tuo accento?</h1><span>Leggi 20 parole come in dizione. Niente correzioni, solo misura.</span><button class="btn" data-act="diag">Inizia la diagnosi</button></div>`;
    } else {
      const sE = stats('E'), sO = stats('O');
      const weak = (sE.acc ?? 1) <= (sO.acc ?? 1) ? 'e aperte e chiuse' : 'o aperte e chiuse';
      hero = `<div class="hero"><div class="row"><span class="eyebrow">Allenamento di oggi</span><span style="font-weight:600;font-size:14px">12 parole · 4 min</span></div><h1>Focus: ${weak}</h1><span>${errs.length ? 'Con le tue parole difficili: ' + esc(errs.slice(0, 3).join(', ')) : 'Parole nuove e coppie minime.'}</span><button class="btn" data-act="train">Inizia</button></div>`;
    }
    $app.innerHTML = `<section class="screen">
      <div class="top"><div><div class="mute" style="font-size:13px">${new Date().toLocaleDateString('it-IT', { weekday: 'long', day: 'numeric', month: 'long' })}</div><h1 style="font-size:26px">Accento Zero</h1></div><span class="pill">${I.flame}${st}</span></div>
      ${hero}
      ${S.diagDone ? `<div class="grid2">${statCard('E')}${statCard('O')}</div>` : ''}
      ${errs.length ? `<div class="card"><h2 style="margin-bottom:10px">Parole da sistemare</h2><div class="chips">${errs.map(w => `<span class="chip bad">${esc(w)}</span>`).join('')}</div></div>` : ''}
      ${nav()}</section>`;
  }

  function renderProgress() {
    const m = lastByWord(), t = { E: thr('E'), O: thr('O') };
    const rows = WORDS.filter(x => m[x.w]).map(x => {
      const h = m[x.w], j = judge(x.v, h.p, t[famOf(x.v)]);
      return `<div class="li"><span><b>${esc(x.w)}</b> <span class="mute">[${esc(x.ipa)}]</span></span><span class="tag ${j === 'no' ? 'no' : 'ok'}">${fmt(h.p)} · ${j === 'no' ? 'sbagliata' : 'giusta'}</span></div>`;
    }).join('');
    const sE = stats('E'), sO = stats('O');
    const line = (s, n) => s.gap == null ? `<div class="li"><span>${n}</span><span class="mute">pochi dati</span></div>` : `<div class="li"><span>${n}</span><span>soglia ${fmt(s.t)} · distanza ${fmt(s.gap)} · ${s.kons}</span></div>`;
    $app.innerHTML = `<section class="screen">
      <h1>Progressi</h1>
      <div class="grid2">${statCard('E')}${statCard('O')}</div>
      <div class="card"><h2>Dettagli</h2><div class="list">${line(sE, 'e')}${line(sO, 'o')}<div class="li"><span>Misure totali</span><span>${S.hist.filter(h => h.p != null).length}</span></div><div class="li"><span>Giorni di fila</span><span>${streak()}</span></div></div></div>
      <div class="card"><h2>Ultima misura per parola</h2><div class="list">${rows || '<div class="mute">Ancora nessuna parola.</div>'}</div></div>
      <div class="card"><h2>Impostazioni</h2><div class="list">
        <div class="li"><span>Mostra trascrizione IPA</span><button class="tag" data-act="ipa" style="min-height:36px;padding:0 12px">${S.showIpa ? 'sì' : 'no'}</button></div>
        <div class="li"><span>Calibra di nuovo la voce</span><button class="tag" data-act="calib" style="min-height:36px;padding:0 12px">avvia</button></div>
        <div class="li"><span>Rifai la diagnosi</span><button class="tag" data-act="diag" style="min-height:36px;padding:0 12px">avvia</button></div>
        <div class="li"><span>Copia dati (per Claude)</span><button class="tag" data-act="export" style="min-height:36px;padding:0 12px">copia</button></div>
        <div class="li"><span>Cancella tutti i dati</span><button class="tag no" data-act="reset" style="min-height:36px;padding:0 12px">${resetArm ? 'conferma' : 'cancella'}</button></div>
      </div></div>
      ${nav()}</section>`;
  }

  // Kalibrierung
  let calStep = 0, calTmp = {};
  const CAL = [['i', 'iii', 'come in «vino», tenuta'], ['a', 'aaa', 'come in «casa», tenuta'], ['u', 'uuu', 'come in «luna», tenuta']];
  function renderCalib(msg) {
    const [k, big, sub] = CAL[calStep];
    $app.innerHTML = `<section class="screen">
      <div class="top"><button class="icon" data-act="quit" aria-label="Chiudi">${I.x}</button><div class="segs" style="flex:1">${CAL.map((_, i) => `<i class="${i <= calStep ? 'on' : ''}"></i>`).join('')}</div><span class="mute" style="font-size:13px">${calStep + 1}/3</span></div>
      <span class="eyebrow">Calibrazione</span>
      <div class="spacer"></div>
      <div class="word">${big}</div><div class="ipa">${sub} · circa 1 secondo</div>
      <div class="spacer"></div>
      ${msg ? `<div class="card" style="text-align:center">${esc(msg)}</div>` : ''}
      <button class="mic" data-act="calrec" aria-label="Registra">${I.mic}</button>
      <div class="mute" style="text-align:center;font-size:14px">Tocca e parla. Si ferma da solo.</div>
    </section>`;
  }
  async function doCalRec(btn) {
    if (busy) { Rec.stop(); return; }
    busy = true; btn.classList.add('rec'); btn.innerHTML = I.stop;
    try {
      const clip = await Rec.record(2.5);
      busy = false;
      if (view !== 'calib') return;
      const x = await DSP.resample(clip.data, clip.rate);
      const r = clip.started ? DSP.calibVowel(x) : null;
      if (!r) { renderCalib('Non ho misurato la vocale. Tienila più a lungo e più forte.'); return; }
      calTmp[CAL[calStep][0]] = r;
      if (calStep < 2) { calStep++; renderCalib(); return; }
      if (!DSP.calibOk(calTmp)) { calStep = 0; calTmp = {}; renderCalib('Le tre vocali non tornano. Riproviamo, con vocali ben distinte.'); return; }
      S.cal = calTmp; save(); Rec.release();
      toast('Calibrazione fatta.');
      view = 'home'; render();
    } catch (e) { busy = false; micError(e); renderCalib(); }
  }
  function micError(e) {
    toast(e && e.name === 'NotAllowedError' ? 'Accesso al microfono negato. Abilitalo in Impostazioni › Safari.' : 'Microfono non disponibile.');
  }

  // Diagnose & Training
  function shuffle(a) { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; }
  function buildTraining() {
    const errs = shuffle(errorWords()).slice(0, 4);
    const sE = stats('E'), sO = stats('O');
    const weak = (sE.acc ?? 1) <= (sO.acc ?? 1) ? 'E' : 'O';
    const pairs = WORDS.filter(x => x.pair && isClosed(x.v));
    const pr = pairs[Math.floor(Math.random() * pairs.length)];
    const pairW = [pr.w, pr.pair];
    const used = new Set([...errs, ...pairW]);
    const classes = weak === 'E' ? ['e', 'E', 'e', 'E', 'o', 'O'] : ['o', 'O', 'o', 'O', 'e', 'E'];
    const rest = []; let ci = 0;
    while (errs.length + rest.length + 2 < 12) {
      const v = classes[ci++ % classes.length];
      const cand = shuffle(WORDS.filter(x => x.v === v && !x.pair && !used.has(x.w)));
      if (!cand.length) continue;
      used.add(cand[0].w); rest.push(cand[0].w);
    }
    const items = shuffle([...errs, ...rest]);
    const at = Math.floor(Math.random() * (items.length + 1));
    items.splice(at, 0, ...shuffle(pairW));
    return items;
  }
  function startSession(kind) {
    sess = { kind, items: kind === 'diag' ? DIAG.slice() : buildTraining(), idx: 0, res: [], pts: 0, combo: 0, phase: 'ask', cur: null };
    view = 'run'; render();
  }
  function renderRun() {
    const it = byW[sess.items[sess.idx]], diag = sess.kind === 'diag';
    const segs = sess.items.length <= 12 ? `<div class="segs" style="flex:1">${sess.items.map((_, i) => `<i class="${i <= sess.idx ? 'on' : ''}"></i>`).join('')}</div>` : `<div class="bar" style="flex:1"><i style="width:${(sess.idx + 1) / sess.items.length * 100}%"></i></div>`;
    let body = '';
    const c = sess.cur;
    if (sess.phase === 'ask' || sess.phase === 'rec') {
      body = `<div class="spacer"></div>
        ${it.pair ? `<div style="text-align:center"><span class="tag">coppia minima</span></div>` : ''}
        <div class="word">${esc(it.w)}</div>
        <div class="ipa">${S.showIpa && !diag ? '[' + esc(it.ipa) + '] · ' : ''}${it.note ? esc(it.note) : (diag ? 'leggi come in dizione' : vowelName(it.v))}</div>
        <div class="spacer"></div>
        ${c && c.err ? `<div class="card" style="text-align:center">${c.err === 'silence' ? 'Non ho sentito niente. Avvicina il telefono e riprova.' : 'Non riesco a misurare la vocale. Allunga un po’ la vocale tonica e riprova.'}</div>` : ''}
        <button class="mic${sess.phase === 'rec' ? ' rec' : ''}" data-act="rec" aria-label="${sess.phase === 'rec' ? 'Ferma' : 'Registra'}">${sess.phase === 'rec' ? I.stop : I.mic}</button>
        <div class="mute" style="text-align:center;font-size:14px">${sess.phase === 'rec' ? 'Sto ascoltando…' : 'Tocca e pronuncia la parola'}</div>
        ${diag ? '' : '<button class="btn sec" data-act="skip">Salta</button>'}`;
    } else if (sess.phase === 'wait') {
      body = `<div class="spacer"></div><div class="word">${esc(it.w)}</div><div class="ipa">Analizzo…</div><div class="spacer"></div>`;
    } else if (sess.phase === 'fb') {
      const t = thr(famOf(it.v)), j = judge(it.v, c.p, t);
      const want = isClosed(it.v);
      const tip = j === 'top' ? 'Esatto, vocale ben ' + (want ? 'chiusa.' : 'aperta.')
        : j === 'quasi' ? 'Giusta, ma al limite. Esagera un po’ di più.'
        : want ? (famOf(it.v) === 'E' ? 'Troppo aperta. Lingua più alta, verso la i: come in «perché».' : 'Troppo aperta. Labbra più arrotondate, verso la u: come in «sole».')
               : (famOf(it.v) === 'E' ? 'Troppo chiusa. Abbassa la mandibola, verso la a: come in «bène».' : 'Troppo chiusa. Apri la bocca, verso la a: come in «còsa».');
      body = `<div style="text-align:center;margin-top:8px"><div class="word" style="font-size:44px">${esc(it.w)}</div><div class="ipa">[${esc(it.ipa)}] · ${vowelName(it.v)}</div></div>
        <div class="card"><div class="verdict ${j === 'top' ? 'good' : j === 'quasi' ? 'warn' : 'badc'}">${j === 'top' ? 'Perfetto!' : j === 'quasi' ? 'Quasi.' : 'Non ancora.'}</div>
        ${meter(c.p, t, it.v)}<p style="margin:10px 0 0">${tip}</p><p class="mute" style="margin:8px 0 0;font-size:12px">apertura ${fmt(c.p)} · soglia ${fmt(t)} · F1 ${Math.round(c.f1)} · F2 ${Math.round(c.f2)}</p></div>
        ${sess.combo >= 3 ? `<div style="text-align:center;font-weight:700">${I.flame} ${sess.combo} di fila</div>` : ''}
        <div class="spacer"></div>
        <div class="grid2"><button class="btn sec" data-act="play">${I.play} La tua voce</button><button class="btn sec" data-act="again">Riprova</button></div>
        <button class="btn or" data-act="next">${sess.idx + 1 < sess.items.length ? 'Avanti' : 'Fine'}</button>`;
    }
    $app.innerHTML = `<section class="screen">
      <div class="top"><button class="icon" data-act="quit" aria-label="Chiudi">${I.x}</button>${segs}<span class="mute" style="font-size:13px">${sess.idx + 1}/${sess.items.length}</span></div>
      <span class="eyebrow">${diag ? 'Diagnosi' : 'Allenamento'}${diag ? '' : ' · ' + sess.pts + ' punti'}</span>
      ${body}</section>`;
  }
  async function doRec() {
    if (sess.phase === 'rec') { Rec.stop(); return; }
    const it = byW[sess.items[sess.idx]];
    sess.phase = 'rec'; sess.cur = null; render();
    let clip;
    try { clip = await Rec.record(3.5); } catch (e) { micError(e); if (sess) { sess.phase = 'ask'; render(); } return; }
    if (!sess || view !== 'run') return;
    sess.phase = 'wait'; render();
    lastClip = clip;
    const r = await measureClip(clip, it.v);
    if (!sess || view !== 'run') return;
    if (r.err) { sess.cur = r; sess.phase = 'ask'; render(); return; }
    sess.cur = r;
    S.hist.push({ w: it.w, v: it.v, p: Math.round(r.p * 1000) / 1000, f1: Math.round(r.f1), f2: Math.round(r.f2), k: sess.kind, ts: Date.now() });
    if (S.hist.length > 3000) S.hist = S.hist.slice(-3000);
    save();
    if (sess.kind === 'diag') { sess.res.push({ w: it.w, p: r.p }); advance(); return; }
    const j = judge(it.v, r.p, thr(famOf(it.v)));
    sess.res.push({ w: it.w, j });
    sess.pts += j === 'top' ? 10 : j === 'quasi' ? 5 : 0;
    sess.combo = j === 'no' ? 0 : sess.combo + 1;
    sess.phase = 'fb'; render();
  }
  function advance() {
    sess.cur = null;
    if (sess.idx + 1 < sess.items.length) { sess.idx++; sess.phase = 'ask'; render(); return; }
    Rec.release();
    if (!S.days.includes(today())) S.days.push(today());
    if (sess.kind === 'diag') S.diagDone = true;
    save(); view = 'end'; render();
  }
  function renderEnd() {
    const diag = sess.kind === 'diag';
    let inner;
    if (diag) {
      const errs = errorWords();
      inner = `<h1>Diagnosi fatta</h1><div class="grid2">${statCard('E')}${statCard('O')}</div>
        <div class="card"><h2 style="margin-bottom:10px">${errs.length ? 'Le tue parole sbagliate' : 'Nessuna parola sbagliata'}</h2>${errs.length ? `<div class="chips">${errs.map(w => `<span class="chip bad">${esc(w)}</span>`).join('')}</div>` : '<span class="mute">Ottimo contrasto. L’allenamento manterrà la forma.</span>'}</div>
        <p class="mute" style="margin:0">La soglia tra chiusa e aperta viene dalla tua voce. Più ti alleni, più diventa precisa.</p>`;
    } else {
      const n = sess.res.length, ok = sess.res.filter(r => r.j !== 'no').length, bad = sess.res.filter(r => r.j === 'no').map(r => r.w);
      inner = `<h1>${n && ok / n >= 0.8 ? 'Bravissimo!' : 'Fatto!'}</h1>
        <div class="grid2"><div class="card stat"><div class="eyebrow">Punti</div><div class="big">${sess.pts}</div></div><div class="card stat"><div class="eyebrow">Giuste</div><div class="big">${ok}/${n}</div></div></div>
        ${bad.length ? `<div class="card"><h2 style="margin-bottom:10px">Da ripetere</h2><div class="chips">${[...new Set(bad)].map(w => `<span class="chip bad">${esc(w)}</span>`).join('')}</div></div>` : ''}`;
    }
    $app.innerHTML = `<section class="screen">${inner}<div class="spacer"></div><button class="btn" data-act="go" data-to="home">Torna a Oggi</button></section>`;
  }

  // ---------- Ereignisse ----------
  let resetArm = false;
  $app.addEventListener('click', async e => {
    const b = e.target.closest('[data-act]'); if (!b) return;
    const a = b.dataset.act;
    if (a !== 'reset') resetArm = false;
    if (a === 'go') { view = b.dataset.to; sess = null; render(); }
    else if (a === 'calib') { calStep = 0; calTmp = {}; view = 'calib'; render(); }
    else if (a === 'calrec') doCalRec(b);
    else if (a === 'diag') { if (!DSP.calibOk(S.cal)) { toast('Prima la calibrazione.'); return; } startSession('diag'); }
    else if (a === 'train') startSession('train');
    else if (a === 'rec') doRec();
    else if (a === 'skip' || a === 'next') advance();
    else if (a === 'again') { sess.phase = 'ask'; sess.cur = null; render(); }
    else if (a === 'play') playLast();
    else if (a === 'quit') { Rec.stop(); Rec.release(); busy = false; sess = null; view = 'home'; render(); }
    else if (a === 'ipa') { S.showIpa = !S.showIpa; save(); render(); }
    else if (a === 'export') {
      const txt = JSON.stringify({ cal: S.cal, soglie: { e: thr('E'), o: thr('O') }, misure: S.hist.slice(-200) });
      try { await navigator.clipboard.writeText(txt); toast('Dati copiati.'); } catch (_) { toast('Copia non riuscita.'); }
    }
    else if (a === 'reset') {
      if (!resetArm) { resetArm = true; render(); return; }
      resetArm = false; S = { cal: null, hist: [], days: [], diagDone: false, showIpa: true }; save(); toast('Dati cancellati.'); view = 'home'; render();
    }
  });
  document.addEventListener('visibilitychange', () => { if (document.hidden) { Rec.stop(); Rec.release(); } });

  if ('serviceWorker' in navigator) window.addEventListener('load', () => navigator.serviceWorker.register('sw.js').catch(() => {}));
  render();
})();
