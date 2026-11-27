// Accento Zero – App-Logik (alle Module)
'use strict';
(() => {
  const $app = document.getElementById('app');
  const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const fmt = v => v.toFixed(2).replace('.', ',');
  const iso = d => d.toISOString().slice(0, 10);
  const today = () => iso(new Date());
  const addDays = n => { const d = new Date(); d.setDate(d.getDate() + n); return iso(d); };
  const dayIdx = () => Math.floor(Date.now() / 864e5);
  const shuffle = a => { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };

  // ---------- Module und Übungen ----------
  const MODS = {
    eo: { name: 'e / o', long: 'e e o aperte e chiuse', fams: { E: 'e · é / è', O: 'o · ó / ò' }, lo: 'chiusa', hi: 'aperta', range: [-0.1, 1.1], margin: 0.07, def: { E: 0.42, O: 0.33 }, cal: true },
    dop: { name: 'Doppie', long: 'Consonanti doppie', fams: { D: 'doppie' }, lo: 'scempia', hi: 'doppia', range: [0, 1], margin: 0.06, def: { D: 0.5 } },
    rs: { name: 'Raddoppiamento', long: 'Raddoppiamento sintattico', fams: { R: 'raddoppiamento' }, lo: 'breve', hi: 'raddoppiata', range: [0, 1], margin: 0.06, def: { R: 0.45 } },
    sz: { name: 's e z', long: 's e z sorde e sonore', fams: { S: 's · sorda / sonora', Z: 'z · sorda / sonora' }, lo: 'sorda', hi: 'sonora', range: [0, 1], margin: 0.12, def: { S: 0.5, Z: 0.5 } },
    ptk: { name: 'p t k', long: 'p t k senza soffio', fams: { P: 'p t k' }, lo: 'senza soffio', hi: 'aspirata', range: [0, 0.1], margin: 0.008, fixed: { P: 0.035 } }
  };
  const TTS_OK = { dop: true, rs: true, ptk: true };
  const ITEMS = [];
  WORDS.forEach(x => ITEMS.push({ id: 'eo:' + x.w, m: 'eo', f: famOf(x.v), w: x.w, ipa: x.ipa, t: isClosed(x.v), note: x.note, pair: x.pair ? 'eo:' + x.pair : null, v: x.v }));
  DOPPIE.forEach(([a, b]) => {
    ITEMS.push({ id: 'dop:' + a[0], m: 'dop', f: 'D', w: a[0], ipa: a[1], t: true, pair: 'dop:' + b[0] });
    ITEMS.push({ id: 'dop:' + b[0], m: 'dop', f: 'D', w: b[0], ipa: b[1], t: false, pair: 'dop:' + a[0] });
  });
  RADD.forEach(([w, ipa, r], i) => ITEMS.push({ id: 'rs:' + w, m: 'rs', f: 'R', w, ipa, t: !r, pair: i < 10 ? 'rs:' + RADD[i ^ 1][0] : null }));
  SZ.forEach(([w, ipa, sorda, g]) => ITEMS.push({ id: 'sz:' + w, m: 'sz', f: g, w, ipa, t: sorda }));
  PTK.forEach(([w, ipa]) => ITEMS.push({ id: 'ptk:' + w, m: 'ptk', f: 'P', w, ipa, t: true }));
  const byId = Object.fromEntries(ITEMS.map(i => [i.id, i]));
  const LEX = Object.fromEntries(LESSICO.map(l => [l.id, l]));

  function label(it) {
    if (it.m === 'eo') return { e: 'é chiusa', E: 'è aperta', o: 'ó chiusa', O: 'ò aperta' }[it.v];
    if (it.m === 'dop') return it.t ? 'consonante scempia' : 'consonante doppia';
    if (it.m === 'rs') return it.t ? 'senza raddoppiamento' : 'con raddoppiamento';
    if (it.m === 'sz') return it.f === 'S' ? (it.t ? 's sorda' : 's sonora') : (it.t ? 'z sorda [ts]' : 'z sonora [dz]');
    return 'senza soffio';
  }

  // ---------- Speicher ----------
  const KEY = 'accentozero.v1';
  let S = { cal: null, hist: [], days: [], diagDone: false, showIpa: true, xp: 0, srs: {}, newDay: '', newCount: 0, read: [] };
  try { const raw = localStorage.getItem(KEY); if (raw) S = Object.assign(S, JSON.parse(raw)); } catch (_) {}
  S.hist = S.hist.filter(h => h && h.p != null).map(h => h.m ? h : { id: 'eo:' + h.w, m: 'eo', f: famOf(h.v), t: isClosed(h.v), p: h.p, ts: h.ts });
  const save = () => { try { localStorage.setItem(KEY, JSON.stringify(S)); } catch (_) {} };

  // ---------- Icons ----------
  const I = {
    mic: '<svg width="34" height="34" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/></svg>',
    stop: '<svg width="30" height="30" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><rect x="6" y="6" width="12" height="12" rx="2"/></svg>',
    x: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg>',
    back: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 6l-6 6 6 6"/></svg>',
    flame: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#FF5A36" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 2c1 4 5 6 5 11a5 5 0 0 1-10 0c0-3 2-4 2-7 2 1 3 3 3 3"/></svg>',
    home: '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M3 11l9-7 9 7v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"/></svg>',
    book: '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2z"/><path d="M4 19V5"/></svg>',
    text: '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M4 6h16M4 11h16M4 16h10"/></svg>',
    chart: '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/></svg>',
    play: '<svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M7 4l13 8-13 8z"/></svg>',
    ear: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M11 5L6 9H3v6h3l5 4z"/><path d="M15.5 8.5a5 5 0 0 1 0 7"/></svg>'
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
    async record(maxSec, auto = true) {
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
          resolve({ data, rate, started: started || !auto });
        };
        this.finish = done;
        node.onaudioprocess = e => {
          const d = e.inputBuffer.getChannelData(0);
          chunks.push(new Float32Array(d));
          let s = 0; for (let i = 0; i < d.length; i++) s += d[i] * d[i];
          const r = Math.sqrt(s / d.length); n++; total += bufSec;
          if (n <= 3) { floor = floor == null ? r : Math.min(floor, r); return; }
          if (auto) {
            if (!started && r > Math.max(floor * 4, 0.006)) started = true;
            if (started) { quiet = r < Math.max(floor * 2.5, 0.004) ? quiet + 1 : 0; if (quiet * bufSec > 0.6) done(); }
            if (!started && total > 4) done();
          }
          if (total > maxSec) done();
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
  function playClip(clip) {
    if (!clip) return;
    try {
      TTS.stop();
      if (!player) { player = new Audio(); player.setAttribute('playsinline', ''); }
      if (player.src) URL.revokeObjectURL(player.src);
      player.src = URL.createObjectURL(wavBlob(clip.data, clip.rate));
      player.play().catch(() => toast('Riproduzione non riuscita.'));
    } catch (_) { toast('Riproduzione non riuscita.'); }
  }

  // ---------- Sprachausgabe ----------
  const TTS = {
    voice: null,
    init() {
      if (!('speechSynthesis' in window)) return;
      const pick = () => {
        const vs = speechSynthesis.getVoices().filter(v => /^it/i.test(v.lang));
        this.voice = vs.find(v => /premium|enhanced|siri/i.test(v.name)) || vs[0] || null;
      };
      pick(); speechSynthesis.onvoiceschanged = pick;
    },
    speak(t, onend) {
      if (!('speechSynthesis' in window)) { toast('Voce sintetica non disponibile.'); return; }
      speechSynthesis.cancel();
      const u = new SpeechSynthesisUtterance(t);
      u.lang = 'it-IT'; if (this.voice) u.voice = this.voice; u.rate = 0.95;
      if (onend) u.onend = onend;
      speechSynthesis.speak(u);
    },
    stop() { if ('speechSynthesis' in window) speechSynthesis.cancel(); }
  };
  TTS.init();

  // ---------- Auswertung ----------
  function thr(m, f) {
    const M = MODS[m];
    if (M.fixed) return M.fixed[f];
    const L = S.hist.filter(h => h.m === m && h.f === f).slice(-80).map(h => ({ p: h.p, closed: h.t }));
    const c = L.filter(x => x.closed).length;
    return c >= 3 && L.length - c >= 3 ? DSP.bestSplit(L).t : M.def[f];
  }
  function judgeRaw(m, f, tWant, p) {
    const t = thr(m, f), ok = (p < t) === tWant;
    return ok ? (Math.abs(p - t) > MODS[m].margin ? 'top' : 'quasi') : 'no';
  }
  const judge = (it, p) => judgeRaw(it.m, it.f, it.t, p);
  function stats(m, f) {
    const L = S.hist.filter(h => h.m === m && (!f || h.f === f)).slice(-40);
    if (L.length < 3) return { n: L.length };
    const acc = L.filter(h => judgeRaw(h.m, h.f, h.t, h.p) !== 'no').length / L.length;
    const out = { n: L.length, acc };
    if (f && !MODS[m].fixed) {
      const lo = L.filter(h => h.t).map(h => h.p), hi = L.filter(h => !h.t).map(h => h.p);
      if (lo.length >= 2 && hi.length >= 2) {
        const mean = a => a.reduce((s, x) => s + x, 0) / a.length;
        const sd = a => { const k = mean(a); return Math.sqrt(a.reduce((s, x) => s + (x - k) ** 2, 0) / (a.length - 1)); };
        out.gap = mean(hi) - mean(lo);
        out.d = out.gap / Math.max(0.02, Math.sqrt((sd(lo) ** 2 + sd(hi) ** 2) / 2));
        out.kons = out.d >= 3 ? 'alta' : out.d >= 1.5 ? 'media' : 'bassa';
      }
    }
    if (m === 'ptk') out.mean = L.reduce((s, h) => s + h.p, 0) / L.length;
    return out;
  }
  function lastById() { const r = {}; for (const h of S.hist) r[h.id] = h; return r; }
  function errorIds(m) {
    return Object.values(lastById()).filter(h => (!m || h.m === m) && byId[h.id] && judgeRaw(h.m, h.f, h.t, h.p) === 'no').map(h => h.id);
  }
  function streak() {
    const set = new Set(S.days); const d = new Date(); let n = 0;
    if (!set.has(today())) d.setDate(d.getDate() - 1);
    while (set.has(iso(d))) { n++; d.setDate(d.getDate() - 1); }
    return n;
  }
  const level = () => 1 + Math.floor(Math.sqrt(S.xp / 40));
  const levelProg = () => { const l = level(), a = 40 * (l - 1) ** 2, b = 40 * l ** 2; return (S.xp - a) / (b - a); };
  function available(m) { return !MODS[m].cal || DSP.calibOk(S.cal); }
  function weakest() {
    let best = null, bv = 2;
    for (const m of Object.keys(MODS)) { if (!available(m)) continue; const s = stats(m); const v = s.acc == null ? 0.7 : s.acc; if (v < bv) { bv = v; best = m; } }
    return best || 'dop';
  }

  async function measure(it, clip) {
    if (!clip.started) return { err: 'silence' };
    const x = await DSP.resample(clip.data, clip.rate);
    if (it.m === 'eo') return DSP.openness(x, it.f, S.cal);
    if (it.m === 'dop' || it.m === 'rs') return DSP.gemination(x);
    if (it.m === 'sz') return DSP.voicing(x);
    return DSP.vot(x);
  }
  const showVal = (m, p) => m === 'ptk' ? Math.round(p * 1000) + ' ms' : fmt(p);
  function detail(it, r) {
    if (it.m === 'eo') return `apertura ${fmt(r.p)} · F1 ${Math.round(r.f1)} · F2 ${Math.round(r.f2)}`;
    if (it.m === 'dop' || it.m === 'rs') return `consonante ${Math.round(r.c * 1000)} ms · vocale prima ${Math.round(r.v * 1000)} ms`;
    if (it.m === 'sz') return `voce nel ${Math.round(r.p * 100)}% della consonante`;
    return `ritardo della voce (VOT) ${Math.round(r.p * 1000)} ms`;
  }
  function tip(it, j) {
    if (j === 'top') return 'Esatto!';
    if (j === 'quasi') return 'Giusto, ma al limite. Esagera un po’ di più.';
    const want = it.t;
    switch (it.m) {
      case 'eo':
        return want ? (it.f === 'E' ? 'Troppo aperta. Lingua più alta, verso la i: come in «perché».' : 'Troppo aperta. Labbra più arrotondate, verso la u: come in «sóle».')
          : (it.f === 'E' ? 'Troppo chiusa. Abbassa la mandibola, verso la a: come in «bène».' : 'Troppo chiusa. Apri la bocca, verso la a: come in «còsa».');
      case 'dop':
        return want ? 'Troppo lunga. Consonante breve e vocale prima più distesa: «fa-to».' : 'Troppo corta. Tieni la consonante e accorcia la vocale prima: «fat-to».';
      case 'rs':
        return want ? 'Qui non si raddoppia: consonante breve.' : 'Manca il raddoppiamento: si lega e si allunga, come «akkasa».';
      case 'sz':
        if (it.f === 'S') return want ? 'La s è uscita sonora, come in «rosa». Qui va sorda: solo aria, senza voce.' : 'Qui la s è sonora: fai vibrare la voce, come un ronzio.';
        return want ? 'z sorda come in «pizza»: senza voce, solo aria.' : 'z sonora come in «zero»: con la voce.';
      default:
        return 'C’è un soffio dopo la consonante. Rilascia senza aria, quasi come una b, d, g.';
    }
  }

  // ---------- UI-Helfer ----------
  let view = 'home', sess = null, busy = false, flash = null, textId = null, lexOpen = null, textClip = null, textRec = false, ttsOn = false, resetArm = false, calStep = 0, calTmp = {};
  function toast(t) {
    const el = document.createElement('div'); el.className = 'toast'; el.setAttribute('role', 'status'); el.textContent = t;
    document.body.appendChild(el); setTimeout(() => el.remove(), 2600);
  }
  const nav = () => `<nav class="nav">${[['home', I.home, 'Oggi'], ['lessico', I.book, 'Lessico'], ['testi', I.text, 'Testi'], ['progress', I.chart, 'Progressi']].map(([k, ic, l]) => `<button data-act="go" data-to="${k}" class="${view === k ? 'on' : ''}">${ic}${l}</button>`).join('')}</nav>`;
  function meter(it, p) {
    const M = MODS[it.m], t = thr(it.m, it.f), j = judge(it, p);
    const pos = v => Math.max(3, Math.min(97, (v - M.range[0]) / (M.range[1] - M.range[0]) * 100));
    const col = j === 'top' ? 'var(--ok)' : j === 'quasi' ? '#E0A200' : 'var(--red)';
    const tl = it.t ? 0 : pos(t), tw = it.t ? pos(t) : 100 - pos(t);
    return `<div class="meter" role="img" aria-label="Valore ${showVal(it.m, p)}, soglia ${showVal(it.m, t)}"><div class="trk"></div><div class="tgt" style="left:${tl}%;width:${tw}%"></div><div class="thr" style="left:${pos(t)}%"></div><div class="dot" style="left:${pos(p)}%;background:${col}"></div></div><div class="axis"><span>${M.lo}</span><span>${M.hi}</span></div>`;
  }
  const chips = ids => `<div class="chips">${ids.map(id => `<span class="chip bad">${esc(byId[id].w)}</span>`).join('')}</div>`;
  const segBar = (n, i) => n <= 14 ? `<div class="segs" style="flex:1">${Array.from({ length: n }, (_, k) => `<i class="${k <= i ? 'on' : ''}"></i>`).join('')}</div>` : `<div class="bar" style="flex:1"><i style="width:${(i + 1) / n * 100}%"></i></div>`;

  // ---------- Screens ----------
  function render() {
    ({ home: renderHome, progress: renderProgress, calib: renderCalib, run: renderRun, end: renderEnd, lessico: renderLessico, flash: renderFlash, testi: renderTesti, text: renderText })[view]();
  }

  function modCard(m) {
    const M = MODS[m], s = stats(m), ok = available(m);
    const sub = !ok ? 'serve la calibrazione' : s.acc == null ? 'nuovo' : Math.round(s.acc * 100) + '% giuste';
    return `<button class="card" data-act="mod" data-m="${m}" style="text-align:left;display:flex;flex-direction:column;gap:4px"><span class="eyebrow">${esc(M.name)}</span><span style="font-weight:700">${esc(M.long)}</span><span class="mute" style="font-size:14px">${sub}</span></button>`;
  }
  function renderHome() {
    const st = streak(), errs = errorIds().slice(0, 8), w = weakest();
    const word = LESSICO[dayIdx() % LESSICO.length], txt = TESTI[dayIdx() % TESTI.length];
    const due = dueCards().length;
    $app.innerHTML = `<section class="screen">
      <div class="top"><div><div class="mute" style="font-size:13px">${new Date().toLocaleDateString('it-IT', { weekday: 'long', day: 'numeric', month: 'long' })}</div><h1 style="font-size:26px">Accento Zero</h1></div><span class="pill">${I.flame}${st}</span></div>
      <div class="card" style="padding:12px 16px"><div class="row" style="font-size:14px"><b>Livello ${level()}</b><span class="mute">${S.xp} punti</span></div><div class="bar" style="margin-top:6px"><i style="width:${Math.round(levelProg() * 100)}%"></i></div></div>
      <div class="hero"><div class="row"><span class="eyebrow">Allenamento di oggi</span><span style="font-weight:600;font-size:14px">12 esercizi · 5 min</span></div><h1>Focus: ${esc(MODS[w].long)}</h1><span>${errs.length ? 'Con le tue parole difficili: ' + esc(errs.slice(0, 3).map(id => byId[id].w).join(', ')) : 'Un mix di tutti i moduli.'}</span><button class="btn" data-act="mixed">Inizia</button></div>
      ${!DSP.calibOk(S.cal) ? `<div class="card"><h2>Calibra la voce</h2><p class="mute" style="margin:6px 0 12px">Serve per misurare e e o aperte e chiuse. Tre vocali, 20 secondi.</p><button class="btn sec" data-act="calib" style="background:var(--track)">Calibra ora</button></div>`
        : !S.diagDone ? `<div class="card"><h2>Diagnosi e / o</h2><p class="mute" style="margin:6px 0 12px">20 parole per trovare la tua soglia tra chiusa e aperta.</p><button class="btn sec" data-act="diag" style="background:var(--track)">Inizia la diagnosi</button></div>` : ''}
      <h2>Moduli</h2>
      <div class="grid2">${Object.keys(MODS).map(modCard).join('')}</div>
      <div class="card" style="background:var(--blue);color:#fff"><div class="eyebrow" style="color:#E2E6FF">Parola del giorno</div><div class="row" style="align-items:center"><span class="big" style="font-size:26px">${esc(word.w)}</span><button class="icon" data-act="say" data-t="${esc(word.w + '. ' + word.ex)}" aria-label="Ascolta" style="background:#fff;color:var(--blue)">${I.ear}</button></div><div style="font-size:15px;opacity:.92">${esc(word.def)}</div></div>
      <div class="grid2"><button class="card" data-act="opentext" data-id="${txt.id}" style="text-align:left"><span class="eyebrow">Testo del giorno</span><div style="font-weight:700;margin-top:4px">${esc(txt.titolo)}</div><div class="mute" style="font-size:14px">${esc(txt.tema)}</div></button>
      <button class="card" data-act="go" data-to="lessico" style="text-align:left"><span class="eyebrow">Lessico</span><div class="big" style="font-size:30px;margin-top:2px">${due}</div><div class="mute" style="font-size:14px">da ripassare</div></button></div>
      ${errs.length ? `<div class="card"><h2 style="margin-bottom:10px">Da sistemare</h2>${chips(errs)}</div>` : ''}
      ${nav()}</section>`;
  }

  function renderProgress() {
    const blocks = Object.keys(MODS).map(m => {
      const M = MODS[m];
      const lines = Object.keys(M.fams).map(f => {
        const s = stats(m, f);
        if (s.acc == null) return `<div class="li"><span>${esc(M.fams[f])}</span><span class="mute">pochi dati</span></div>`;
        const extra = m === 'ptk' ? `media ${Math.round(s.mean * 1000)} ms (meta < 35)` : s.gap != null ? `soglia ${fmt(thr(m, f))} · distanza ${fmt(s.gap)} · costanza ${s.kons}` : `soglia ${fmt(thr(m, f))}`;
        return `<div class="li" style="flex-wrap:wrap;gap:4px"><span><b>${esc(M.fams[f])}</b> · ${Math.round(s.acc * 100)}%</span><span class="mute" style="font-size:13px">${extra}</span></div>`;
      }).join('');
      const errs = errorIds(m);
      return `<div class="card"><h2>${esc(M.long)}</h2><div class="list">${lines}</div>${errs.length ? `<div style="margin-top:10px">${chips(errs)}</div>` : ''}</div>`;
    }).join('');
    $app.innerHTML = `<section class="screen">
      <h1>Progressi</h1>
      <div class="grid2"><div class="card stat"><div class="eyebrow">Livello</div><div class="big">${level()}</div></div><div class="card stat"><div class="eyebrow">Giorni di fila</div><div class="big">${streak()}</div></div></div>
      ${blocks}
      <div class="card"><h2>Impostazioni</h2><div class="list">
        <div class="li"><span>Mostra trascrizione IPA</span><button class="tag" data-act="ipa" style="min-height:36px;padding:0 12px">${S.showIpa ? 'sì' : 'no'}</button></div>
        <div class="li"><span>Calibra di nuovo la voce</span><button class="tag" data-act="calib" style="min-height:36px;padding:0 12px">avvia</button></div>
        <div class="li"><span>Diagnosi e / o</span><button class="tag" data-act="diag" style="min-height:36px;padding:0 12px">avvia</button></div>
        <div class="li"><span>Copia dati (per Claude)</span><button class="tag" data-act="export" style="min-height:36px;padding:0 12px">copia</button></div>
        <div class="li"><span>Cancella tutti i dati</span><button class="tag no" data-act="reset" style="min-height:36px;padding:0 12px">${resetArm ? 'conferma' : 'cancella'}</button></div>
      </div></div>
      ${nav()}</section>`;
  }

  // Kalibrierung
  const CAL = [['i', 'iii', 'come in «vino», tenuta'], ['a', 'aaa', 'come in «casa», tenuta'], ['u', 'uuu', 'come in «luna», tenuta']];
  function renderCalib(msg) {
    const [, big, sub] = CAL[calStep];
    $app.innerHTML = `<section class="screen">
      <div class="top"><button class="icon" data-act="quit" aria-label="Chiudi">${I.x}</button>${segBar(3, calStep)}<span class="mute" style="font-size:13px">${calStep + 1}/3</span></div>
      <span class="eyebrow">Calibrazione</span><div class="spacer"></div>
      <div class="word">${big}</div><div class="ipa">${sub} · circa 1 secondo</div><div class="spacer"></div>
      ${msg ? `<div class="card" style="text-align:center">${esc(msg)}</div>` : ''}
      <button class="mic" data-act="calrec" aria-label="Registra">${I.mic}</button>
      <div class="mute" style="text-align:center;font-size:14px">Tocca e parla. Si ferma da solo.</div></section>`;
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
      S.cal = calTmp; save(); Rec.release(); toast('Calibrazione fatta.');
      view = 'home'; render();
    } catch (e) { busy = false; micError(e); renderCalib(); }
  }
  function micError(e) { toast(e && e.name === 'NotAllowedError' ? 'Accesso al microfono negato. Abilitalo in Impostazioni › Safari.' : 'Microfono non disponibile.'); }

  // Sessionen
  function pick(m, n, used) {
    const out = [];
    for (const id of shuffle(errorIds(m))) { if (out.length >= Math.ceil(n / 2)) break; if (!used.has(id)) { out.push(id); used.add(id); } }
    const fams = Object.keys(MODS[m].fams); let k = 0, g = 0;
    while (out.length < n && g++ < 200) {
      const f = fams[k % fams.length], tv = Math.floor(k / fams.length) % 2 === 0; k++;
      let c = shuffle(ITEMS.filter(i => i.m === m && i.f === f && (m === 'ptk' || i.t === tv) && !used.has(i.id)));
      if (!c.length) c = shuffle(ITEMS.filter(i => i.m === m && !used.has(i.id)));
      if (!c.length) break;
      out.push(c[0].id); used.add(c[0].id);
    }
    return out;
  }
  function withPair(m, items, used) {
    const cand = shuffle(ITEMS.filter(i => i.m === m && i.pair && !used.has(i.id) && !used.has(i.pair)));
    if (!cand.length) return items;
    const a = cand[0].id, b = cand[0].pair; used.add(a); used.add(b);
    items = items.slice(0, Math.max(0, items.length - 2));
    items.splice(Math.floor(Math.random() * (items.length + 1)), 0, ...shuffle([a, b]));
    return items;
  }
  function moduleItems(m) { const used = new Set(); let it = shuffle(pick(m, 10, used)); if (m !== 'sz' && m !== 'ptk') it = withPair(m, it, used); return it; }
  function mixedItems() {
    const plan = DSP.calibOk(S.cal) ? { eo: 4, dop: 3, rs: 2, sz: 2, ptk: 1 } : { dop: 4, rs: 3, sz: 3, ptk: 2 };
    const w = weakest(); if (plan[w] != null) plan[w]++;
    const used = new Set(); let items = [];
    for (const m of Object.keys(plan)) items = items.concat(pick(m, plan[m], used));
    return shuffle(items).slice(0, 12);
  }
  function startSession(kind, m) {
    const items = kind === 'diag' ? DIAG.map(w => 'eo:' + w) : kind === 'mod' ? moduleItems(m) : mixedItems();
    const title = kind === 'diag' ? 'Diagnosi e / o' : kind === 'mod' ? MODS[m].name : 'Allenamento';
    sess = { kind, title, items, idx: 0, res: [], pts: 0, combo: 0, phase: 'ask', cur: null };
    view = 'run'; render();
  }
  function renderRun() {
    const it = byId[sess.items[sess.idx]], diag = sess.kind === 'diag', c = sess.cur;
    const small = it.w.length > 9 ? ' style="font-size:clamp(40px,12vw,56px)"' : '';
    const say = TTS_OK[it.m] && !diag ? `<button class="btn sec" data-act="say" data-t="${esc(it.w)}" style="min-height:44px;width:auto;align-self:center;padding:0 16px">${I.ear} Ascolta <span class="mute" style="font-weight:500;font-size:13px">(voce sintetica)</span></button>` : '';
    let body = '';
    if (sess.phase === 'ask' || sess.phase === 'rec') {
      body = `<div class="spacer"></div>
        ${it.pair && (sess.items[sess.idx - 1] === it.pair || sess.items[sess.idx + 1] === it.pair) ? `<div style="text-align:center"><span class="tag">coppia minima</span></div>` : ''}
        <div class="word"${small}>${esc(it.w)}</div>
        <div class="ipa">${S.showIpa && !diag ? '[' + esc(it.ipa) + '] · ' : ''}${it.note ? esc(it.note) : (diag ? 'leggi come in dizione' : label(it))}</div>
        ${say}<div class="spacer"></div>
        ${c && c.err ? `<div class="card" style="text-align:center">${c.err === 'silence' ? 'Non ho sentito niente. Avvicina il telefono e riprova.' : 'Non riesco a misurare bene. Parla chiaro e un po’ più lentamente.'}</div>` : ''}
        <button class="mic${sess.phase === 'rec' ? ' rec' : ''}" data-act="rec" aria-label="${sess.phase === 'rec' ? 'Ferma' : 'Registra'}">${sess.phase === 'rec' ? I.stop : I.mic}</button>
        <div class="mute" style="text-align:center;font-size:14px">${sess.phase === 'rec' ? 'Sto ascoltando…' : 'Tocca e pronuncia'}</div>
        ${diag ? '' : '<button class="btn sec" data-act="skip">Salta</button>'}`;
    } else if (sess.phase === 'wait') {
      body = `<div class="spacer"></div><div class="word"${small}>${esc(it.w)}</div><div class="ipa">Analizzo…</div><div class="spacer"></div>`;
    } else {
      const j = judge(it, c.p);
      body = `<div style="text-align:center;margin-top:8px"><div class="word" style="font-size:${it.w.length > 9 ? 36 : 44}px">${esc(it.w)}</div><div class="ipa">[${esc(it.ipa)}] · ${label(it)}</div></div>
        <div class="card"><div class="verdict ${j === 'top' ? 'good' : j === 'quasi' ? 'warn' : 'badc'}">${j === 'top' ? 'Perfetto!' : j === 'quasi' ? 'Quasi.' : 'Non ancora.'}</div>
        ${meter(it, c.p)}<p style="margin:10px 0 0">${tip(it, j)}</p><p class="mute" style="margin:8px 0 0;font-size:12px">${detail(it, c)} · soglia ${showVal(it.m, thr(it.m, it.f))}</p></div>
        ${sess.combo >= 3 ? `<div style="text-align:center;font-weight:700">${I.flame} ${sess.combo} di fila</div>` : ''}
        <div class="spacer"></div>
        <div class="grid2"><button class="btn sec" data-act="play">${I.play} La tua voce</button>${TTS_OK[it.m] ? `<button class="btn sec" data-act="say" data-t="${esc(it.w)}">${I.ear} Modello</button>` : `<button class="btn sec" data-act="again">Riprova</button>`}</div>
        ${TTS_OK[it.m] ? '<button class="btn sec" data-act="again">Riprova</button>' : ''}
        <button class="btn or" data-act="next">${sess.idx + 1 < sess.items.length ? 'Avanti' : 'Fine'}</button>`;
    }
    $app.innerHTML = `<section class="screen">
      <div class="top"><button class="icon" data-act="quit" aria-label="Chiudi">${I.x}</button>${segBar(sess.items.length, sess.idx)}<span class="mute" style="font-size:13px">${sess.idx + 1}/${sess.items.length}</span></div>
      <span class="eyebrow">${esc(sess.title)} · ${esc(MODS[it.m].name)}${diag ? '' : ' · ' + sess.pts + ' punti'}</span>
      ${body}</section>`;
  }
  async function doRec() {
    if (sess.phase === 'rec') { Rec.stop(); return; }
    TTS.stop();
    const it = byId[sess.items[sess.idx]];
    sess.phase = 'rec'; sess.cur = null; render();
    let clip;
    try { clip = await Rec.record(3.5); } catch (e) { micError(e); if (sess) { sess.phase = 'ask'; render(); } return; }
    if (!sess || view !== 'run') return;
    sess.phase = 'wait'; render();
    lastClip = clip;
    const r = await measure(it, clip);
    if (!sess || view !== 'run') return;
    if (r.err) { sess.cur = r; sess.phase = 'ask'; render(); return; }
    sess.cur = r;
    S.hist.push({ id: it.id, m: it.m, f: it.f, t: it.t, p: Math.round(r.p * 1000) / 1000, ts: Date.now() });
    if (S.hist.length > 4000) S.hist = S.hist.slice(-4000);
    if (sess.kind === 'diag') { save(); sess.res.push({ id: it.id }); advance(); return; }
    const j = judge(it, r.p), pts = j === 'top' ? 10 : j === 'quasi' ? 5 : 0;
    sess.res.push({ id: it.id, j }); sess.pts += pts; S.xp += pts;
    sess.combo = j === 'no' ? 0 : sess.combo + 1;
    save(); sess.phase = 'fb'; render();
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
    let inner;
    if (sess.kind === 'diag') {
      const errs = errorIds('eo'), s = stats('eo', 'E'), o = stats('eo', 'O');
      const card = (n, x) => `<div class="card stat"><div class="eyebrow">${n}</div><div class="big">${x.acc == null ? '–' : Math.round(x.acc * 100) + '%'}</div><div class="mute" style="font-size:13px">${x.kons ? 'costanza ' + x.kons : ''}</div></div>`;
      inner = `<h1>Diagnosi fatta</h1><div class="grid2">${card('e · é / è', s)}${card('o · ó / ò', o)}</div>
        <div class="card"><h2 style="margin-bottom:10px">${errs.length ? 'Le tue parole sbagliate' : 'Nessuna parola sbagliata'}</h2>${errs.length ? chips(errs) : '<span class="mute">Ottimo contrasto.</span>'}</div>
        <p class="mute" style="margin:0">La soglia tra chiusa e aperta viene dalla tua voce. Più ti alleni, più diventa precisa.</p>`;
    } else {
      const n = sess.res.length, ok = sess.res.filter(r => r.j !== 'no').length, bad = [...new Set(sess.res.filter(r => r.j === 'no').map(r => r.id))];
      inner = `<h1>${n && ok / n >= 0.8 ? 'Bravissimo!' : 'Fatto!'}</h1>
        <div class="grid2"><div class="card stat"><div class="eyebrow">Punti</div><div class="big">+${sess.pts}</div></div><div class="card stat"><div class="eyebrow">Giuste</div><div class="big">${ok}/${n}</div></div></div>
        <div class="card" style="padding:12px 16px"><div class="row" style="font-size:14px"><b>Livello ${level()}</b><span class="mute">${S.xp} punti</span></div><div class="bar" style="margin-top:6px"><i style="width:${Math.round(levelProg() * 100)}%"></i></div></div>
        ${bad.length ? `<div class="card"><h2 style="margin-bottom:10px">Da ripetere</h2>${chips(bad)}</div>` : ''}`;
    }
    $app.innerHTML = `<section class="screen">${inner}<div class="spacer"></div><button class="btn" data-act="go" data-to="home">Torna a Oggi</button></section>`;
  }

  // ---------- Lessico (Wiederholung mit Intervallen) ----------
  const IVL = [0, 1, 2, 4, 8, 16, 32, 64];
  function dueCards() {
    if (S.newDay !== today()) { S.newDay = today(); S.newCount = 0; }
    const due = LESSICO.filter(l => S.srs[l.id] && S.srs[l.id].due <= today()).map(l => l.id);
    const fresh = LESSICO.filter(l => !S.srs[l.id]).map(l => l.id).slice(0, Math.max(0, 5 - S.newCount));
    return due.concat(fresh);
  }
  function renderLessico() {
    const due = dueCards(), learned = LESSICO.filter(l => S.srs[l.id] && S.srs[l.id].lv >= 4).length, seen = Object.keys(S.srs).length;
    const rows = LESSICO.map(l => {
      const st = S.srs[l.id], tag = !st ? '<span class="tag">nuova</span>' : st.lv >= 4 ? '<span class="tag ok">imparata</span>' : `<span class="tag">liv. ${st.lv}</span>`;
      return `<button class="li" data-act="lexrow" data-id="${l.id}" style="width:100%;text-align:left;flex-wrap:wrap"><span style="font-weight:600">${esc(l.w)}</span>${tag}${lexOpen === l.id ? `<span style="flex-basis:100%;margin-top:6px">${esc(l.def)}<br><i class="mute">${esc(l.ex)}</i></span>` : ''}</button>`;
    }).join('');
    $app.innerHTML = `<section class="screen">
      <h1>Lessico</h1>
      <div class="hero" style="background:var(--ink);color:var(--bg)"><div class="row"><span class="big" style="font-size:24px">${due.length} da ripassare</span></div><span style="opacity:.8">${learned} imparate · ${seen} viste · ${LESSICO.length} in tutto</span><button class="btn or" data-act="flash" ${due.length ? '' : 'disabled'}>Ripassa</button></div>
      <div class="card"><div class="list">${rows}</div></div>
      ${nav()}</section>`;
  }
  function startFlash() { flash = { queue: shuffle(dueCards()), shown: false, done: 0, again: new Set() }; view = 'flash'; render(); }
  function renderFlash() {
    if (!flash.queue.length) {
      $app.innerHTML = `<section class="screen"><h1>Ripasso finito</h1><div class="card stat"><div class="eyebrow">Carte ripassate</div><div class="big">${flash.done}</div></div><div class="spacer"></div><button class="btn" data-act="go" data-to="lessico">Torna al lessico</button></section>`;
      return;
    }
    const l = LEX[flash.queue[0]];
    $app.innerHTML = `<section class="screen">
      <div class="top"><button class="icon" data-act="go" data-to="lessico" aria-label="Chiudi">${I.x}</button><span class="mute" style="font-size:13px">ancora ${flash.queue.length}</span></div>
      <div class="spacer"></div>
      <div class="word" style="font-size:clamp(34px,10vw,48px)">${esc(l.w)}</div>
      <div style="text-align:center"><button class="btn sec" data-act="say" data-t="${esc(l.w)}" style="min-height:44px;width:auto;display:inline-flex;padding:0 16px">${I.ear} Ascolta</button></div>
      ${flash.shown ? `<div class="card"><p style="margin:0 0 8px;font-size:17px">${esc(l.def)}</p><p class="mute" style="margin:0"><i>${esc(l.ex)}</i></p></div>` : ''}
      <div class="spacer"></div>
      ${flash.shown ? `<div class="grid2" style="grid-template-columns:repeat(3,minmax(0,1fr))"><button class="btn sec" data-act="grade" data-g="0">Ancora</button><button class="btn sec" data-act="grade" data-g="1">Difficile</button><button class="btn or" data-act="grade" data-g="2">Facile</button></div>`
        : '<button class="btn" data-act="reveal">Mostra il significato</button>'}
    </section>`;
  }
  function grade(g) {
    const id = flash.queue.shift(), st = S.srs[id];
    if (!st) S.newCount++;
    const lv = st ? st.lv : 0;
    if (g === 0) { S.srs[id] = { lv: 0, due: today() }; if (!flash.again.has(id)) { flash.again.add(id); flash.queue.push(id); } }
    else if (g === 1) { const n = Math.max(1, lv); S.srs[id] = { lv: n, due: addDays(IVL[n]) }; }
    else { const n = Math.min(7, st ? lv + 1 : 2); S.srs[id] = { lv: n, due: addDays(IVL[n]) }; S.xp += 2; }
    flash.done++; flash.shown = false; save(); render();
  }

  // ---------- Testi ----------
  const forms = LESSICO.flatMap(l => [l.w, ...((typeof FORMS !== 'undefined' && FORMS[l.id]) || [])].map(f => ({ f, id: l.id }))).sort((a, b) => b.f.length - a.f.length);
  const reEsc = s => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const lexRe = new RegExp(forms.map(x => reEsc(x.f)).join('|'), 'gi');
  function markup(text) {
    let out = '', last = 0, m;
    lexRe.lastIndex = 0;
    while ((m = lexRe.exec(text))) {
      const hit = forms.find(x => x.f.toLowerCase() === m[0].toLowerCase());
      out += esc(text.slice(last, m.index)) + `<button data-act="lex" data-id="${hit.id}" style="font:inherit;color:inherit;padding:0 2px;border-radius:5px;background:var(--or2);text-decoration:underline dotted;text-underline-offset:3px">${esc(m[0])}</button>`;
      last = m.index + m[0].length;
    }
    return out + esc(text.slice(last));
  }
  function renderTesti() {
    const td = TESTI[dayIdx() % TESTI.length];
    const rows = TESTI.map(t => `<button class="li" data-act="opentext" data-id="${t.id}" style="width:100%;text-align:left"><span><b>${esc(t.titolo)}</b> <span class="mute" style="font-size:13px">· ${esc(t.tema)}</span></span>${S.read.includes(t.id) ? '<span class="tag ok">letto</span>' : ''}</button>`).join('');
    $app.innerHTML = `<section class="screen">
      <h1>Testi</h1>
      <button class="hero" data-act="opentext" data-id="${td.id}" style="text-align:left"><span class="eyebrow">Testo del giorno · ${esc(td.tema)}</span><h1>${esc(td.titolo)}</h1><span>Leggi ad alta voce, registra e riascolta. Tocca le espressioni evidenziate.</span></button>
      <div class="card"><div class="list">${rows}</div></div>
      ${nav()}</section>`;
  }
  function renderText() {
    const t = TESTI.find(x => x.id === textId), l = lexOpen ? LEX[lexOpen] : null;
    $app.innerHTML = `<section class="screen">
      <div class="top"><button class="icon" data-act="go" data-to="testi" aria-label="Indietro">${I.back}</button><span class="eyebrow">${esc(t.tema)}</span><span style="width:44px"></span></div>
      <h1>${esc(t.titolo)}</h1>
      <div class="card" style="font-size:19px;line-height:1.7">${markup(t.testo)}</div>
      ${l ? `<div class="card" style="background:var(--blue);color:#fff"><div class="row" style="align-items:center"><b style="font-size:18px">${esc(l.w)}</b><button class="icon" data-act="lexclose" aria-label="Chiudi" style="background:#fff;color:var(--blue)">${I.x}</button></div><p style="margin:6px 0">${esc(l.def)}</p><p style="margin:0 0 10px;opacity:.85"><i>${esc(l.ex)}</i></p><button class="btn" data-act="lexadd" data-id="${l.id}" style="background:#fff;color:var(--blue)" ${S.srs[l.id] ? 'disabled' : ''}>${S.srs[l.id] ? 'Già nel ripasso' : 'Aggiungi al ripasso'}</button></div>` : ''}
      <div class="spacer"></div>
      <div class="grid2"><button class="btn sec" data-act="ttstext">${I.ear} ${ttsOn ? 'Stop' : 'Ascolta'}</button><button class="btn sec" data-act="playtext" ${textClip ? '' : 'disabled'}>${I.play} Riascoltati</button></div>
      <button class="btn ${textRec ? 'or' : ''}" data-act="rectext">${textRec ? 'Ferma la registrazione' : 'Leggi e registra'}</button>
      <p class="mute" style="margin:0;font-size:13px;text-align:center">La lettura di modello usa la voce sintetica del telefono.</p>
    </section>`;
  }
  async function recText() {
    if (textRec) { Rec.stop(); return; }
    TTS.stop(); ttsOn = false; textRec = true; render();
    try {
      const clip = await Rec.record(120, false);
      textRec = false; Rec.release();
      if (clip.data.length > 4000) {
        textClip = clip;
        if (!S.read.includes(textId)) { S.read.push(textId); S.xp += 5; }
        if (!S.days.includes(today())) S.days.push(today());
        save(); toast('Registrato. Riascoltati e confronta.');
      }
    } catch (e) { textRec = false; micError(e); }
    if (view === 'text') render();
  }

  // ---------- Ereignisse ----------
  $app.addEventListener('click', async e => {
    const b = e.target.closest('[data-act]'); if (!b || b.disabled) return;
    const a = b.dataset.act;
    if (a !== 'reset') resetArm = false;
    switch (a) {
      case 'go': TTS.stop(); ttsOn = false; if (textRec) Rec.stop(); view = b.dataset.to; sess = null; lexOpen = null; render(); break;
      case 'calib': calStep = 0; calTmp = {}; view = 'calib'; render(); break;
      case 'calrec': doCalRec(b); break;
      case 'diag': if (!DSP.calibOk(S.cal)) { toast('Prima la calibrazione.'); return; } startSession('diag'); break;
      case 'mixed': startSession('mixed'); break;
      case 'mod': { const m = b.dataset.m; if (!available(m)) { calStep = 0; calTmp = {}; view = 'calib'; render(); toast('Prima calibra la voce.'); return; } startSession('mod', m); break; }
      case 'rec': doRec(); break;
      case 'skip': case 'next': TTS.stop(); advance(); break;
      case 'again': sess.phase = 'ask'; sess.cur = null; render(); break;
      case 'play': playClip(lastClip); break;
      case 'say': TTS.speak(b.dataset.t); break;
      case 'quit': Rec.stop(); Rec.release(); TTS.stop(); busy = false; sess = null; view = 'home'; render(); break;
      case 'ipa': S.showIpa = !S.showIpa; save(); render(); break;
      case 'flash': startFlash(); break;
      case 'reveal': flash.shown = true; render(); break;
      case 'grade': grade(+b.dataset.g); break;
      case 'lexrow': lexOpen = lexOpen === b.dataset.id ? null : b.dataset.id; render(); break;
      case 'opentext': textId = b.dataset.id; textClip = null; lexOpen = null; view = 'text'; render(); break;
      case 'lex': lexOpen = b.dataset.id; render(); break;
      case 'lexclose': lexOpen = null; render(); break;
      case 'lexadd': if (!S.srs[b.dataset.id]) { S.srs[b.dataset.id] = { lv: 0, due: today() }; save(); toast('Aggiunta al ripasso.'); } render(); break;
      case 'ttstext': if (ttsOn) { TTS.stop(); ttsOn = false; } else { ttsOn = true; TTS.speak(TESTI.find(x => x.id === textId).testo, () => { ttsOn = false; if (view === 'text') render(); }); } render(); break;
      case 'rectext': recText(); break;
      case 'playtext': playClip(textClip); break;
      case 'export': {
        const soglie = {}; for (const m of Object.keys(MODS)) for (const f of Object.keys(MODS[m].fams)) soglie[m + ':' + f] = thr(m, f);
        const txt = JSON.stringify({ cal: S.cal, soglie, misure: S.hist.slice(-300) });
        try { await navigator.clipboard.writeText(txt); toast('Dati copiati.'); } catch (_) { toast('Copia non riuscita.'); }
        break;
      }
      case 'reset':
        if (!resetArm) { resetArm = true; render(); return; }
        resetArm = false;
        S = { cal: null, hist: [], days: [], diagDone: false, showIpa: true, xp: 0, srs: {}, newDay: '', newCount: 0, read: [] };
        save(); toast('Dati cancellati.'); view = 'home'; render(); break;
    }
  });
  document.addEventListener('visibilitychange', () => { if (document.hidden) { Rec.stop(); Rec.release(); TTS.stop(); } });

  if ('serviceWorker' in navigator) window.addEventListener('load', () => navigator.serviceWorker.register('sw.js').catch(() => {}));
  render();
})();
