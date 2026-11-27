// Accento Zero – Signalverarbeitung (Formanten per LPC, Öffnungsgrad e/o)
'use strict';
const DSP = (() => {
  const FS = 11025, N = 276, H = 110, ORD = 12;

  function lpc(x) {
    const n = x.length, y = new Float64Array(n);
    for (let i = 0; i < n; i++) y[i] = (x[i] - (i ? 0.97 * x[i - 1] : 0)) * (0.54 - 0.46 * Math.cos(2 * Math.PI * i / (n - 1)));
    const r = new Float64Array(ORD + 1);
    for (let k = 0; k <= ORD; k++) { let s = 0; for (let i = k; i < n; i++) s += y[i] * y[i - k]; r[k] = s; }
    if (r[0] <= 0) return null;
    r[0] *= 1.0001;
    const a = new Float64Array(ORD + 1); a[0] = 1; let e = r[0];
    for (let i = 1; i <= ORD; i++) {
      let k = -r[i]; for (let j = 1; j < i; j++) k -= a[j] * r[i - j]; k /= e;
      const b = a.slice(); for (let j = 1; j < i; j++) a[j] = b[j] + k * b[i - j];
      a[i] = k; e *= 1 - k * k; if (e <= 0) return null;
    }
    return a;
  }

  function roots(a) {
    const n = a.length - 1, re = [], im = [];
    for (let k = 0; k < n; k++) { const g = 0.4 + k * 2 * Math.PI / n; re.push(0.9 * Math.cos(g)); im.push(0.9 * Math.sin(g)); }
    for (let it = 0; it < 120; it++) {
      let mv = 0;
      for (let k = 0; k < n; k++) {
        let pr = 1, pi = 0;
        for (let j = 1; j <= n; j++) { const t = pr * re[k] - pi * im[k]; pi = pr * im[k] + pi * re[k]; pr = t + a[j]; }
        let dr = 1, di = 0;
        for (let j = 0; j < n; j++) { if (j === k) continue; const xr = re[k] - re[j], xi = im[k] - im[j]; const t = dr * xr - di * xi; di = dr * xi + di * xr; dr = t; }
        const d = dr * dr + di * di || 1e-12, qr = (pr * dr + pi * di) / d, qi = (pi * dr - pr * di) / d;
        re[k] -= qr; im[k] -= qi; mv = Math.max(mv, Math.abs(qr) + Math.abs(qi));
      }
      if (mv < 1e-9) break;
    }
    return re.map((r, k) => [r, im[k]]);
  }

  function formants(x) {
    const a = lpc(x); if (!a) return null;
    const f = [];
    for (const [r, i] of roots(a)) {
      if (i <= 0) continue;
      const fr = Math.atan2(i, r) * FS / (2 * Math.PI), bw = -Math.log(Math.hypot(r, i)) * FS / Math.PI;
      if (fr > 180 && fr < FS / 2 - 300 && bw < 450) f.push(fr);
    }
    f.sort((p, q) => p - q);
    if (f.length < 2 || f[0] > 1050) return null;
    return [f[0], f[1]];
  }

  const med = v => { const s = [...v].sort((p, q) => p - q); return s[Math.floor(s.length / 2)]; };
  const quant = (v, p) => { const s = [...v].sort((a, b) => a - b); return s[Math.min(s.length - 1, Math.floor(p * s.length))]; };

  // Stabile Vokalabschnitte (runs) in einem Clip finden
  function analyse(x) {
    const nf = Math.floor((x.length - N) / H);
    if (nf < 10) return { runs: [], voiced: false };
    const rms = new Float64Array(nf), zc = new Float64Array(nf);
    for (let f = 0; f < nf; f++) {
      let s = 0, z = 0; const o = f * H;
      for (let i = 0; i < N; i++) { s += x[o + i] ** 2; if (i && (x[o + i] >= 0) !== (x[o + i - 1] >= 0)) z++; }
      rms[f] = Math.sqrt(s / N); zc[f] = z / N;
    }
    const db = Array.from(rms, v => 20 * Math.log10(v + 1e-9));
    const fl = quant(db, 0.1), pk = quant(db, 0.98);
    const voiced = pk - fl > 15;
    const thr = Math.pow(10, (fl + Math.max(8, 0.3 * (pk - fl))) / 20);
    const fr = [];
    for (let f = 0; f < nf; f++) {
      if (zc[f] > 0.22 || rms[f] < thr) { fr.push(null); continue; }
      const v = formants(x.subarray(f * H, f * H + N));
      fr.push(v ? [v[0], v[1], rms[f]] : null);
    }
    const runs = []; let cur = [];
    const close = () => {
      if (cur.length >= 3) {
        const c = cur.slice(Math.floor(cur.length * 0.2), Math.ceil(cur.length * 0.8));
        runs.push({ f1: med(c.map(v => v[0])), f2: med(c.map(v => v[1])), e: cur.reduce((s, v) => s + v[2], 0), n: cur.length });
      }
      cur = [];
    };
    for (const v of fr) {
      if (v && cur.length && Math.abs(v[0] - cur[cur.length - 1][0]) < 90 && Math.abs(v[1] - cur[cur.length - 1][1]) < 220) cur.push(v);
      else { close(); if (v) cur = [v]; }
    }
    close();
    return { runs, voiced };
  }

  // Eichvokal: lautester stabiler Abschnitt
  function calibVowel(x) {
    const { runs } = analyse(x);
    if (!runs.length) return null;
    const top = runs.reduce((p, r) => (r.e > p.e ? r : p));
    return { f1: top.f1, f2: top.f2 };
  }

  function calibOk(c) {
    return c && c.i && c.a && c.u && c.a.f1 > c.i.f1 * 1.2 && c.a.f1 > c.u.f1 * 1.2 && c.i.f2 > c.a.f2 && c.a.f2 > c.u.f2;
  }

  const bark = f => 26.81 * f / (1960 + f) - 0.53;

  // Öffnungsgrad 0 = wie i/u, 1 = wie a
  function openness(x, fam, cal) {
    const { runs, voiced } = analyse(x);
    if (!voiced) return { err: 'silence' };
    const { i, a, u } = cal, E = fam === 'E';
    // Abschnitte, die praktisch ein a sind (z. B. Endsilbe in véla), ausschließen
    const notA = r => Math.hypot(bark(r.f1) - bark(a.f1), bark(r.f2) - bark(a.f2)) > 1.2;
    const ok = E ? runs.filter(r => r.f2 > 0.95 * a.f2 && r.f1 > 0.85 * i.f1 && notA(r))
                 : runs.filter(r => r.f2 < 0.95 * a.f2 && r.f1 > 0.85 * u.f1 && notA(r));
    // Alle Übungswörter sind auf der ersten Silbe betont: ersten kräftigen passenden Vokal nehmen
    const maxMean = Math.max(0, ...runs.map(r => r.e / r.n));
    const strong = ok.filter(r => r.e / r.n >= 0.5 * maxMean);
    const pick = strong[0] || ok.reduce((b, r) => (!b || r.e > b.e ? r : b), null);
    if (!pick) return { err: 'novowel' };
    const P = E ? i : u;
    const ax = bark(a.f1) - bark(P.f1), ay = bark(a.f2) - bark(P.f2);
    const vx = bark(pick.f1) - bark(P.f1), vy = bark(pick.f2) - bark(P.f2);
    return { p: (vx * ax + vy * ay) / (ax * ax + ay * ay), f1: pick.f1, f2: pick.f2 };
  }

  // Auf 11025 Hz umrechnen
  async function resample(data, rate) {
    const len = Math.ceil(data.length * FS / rate);
    const off = new OfflineAudioContext(1, Math.max(1, len), FS);
    const buf = off.createBuffer(1, data.length, rate);
    buf.copyToChannel(data, 0);
    const src = off.createBufferSource(); src.buffer = buf; src.connect(off.destination); src.start();
    return (await off.startRendering()).getChannelData(0);
  }

  // Beste Trennung: Mitte der längsten Lücke mit maximaler Trefferzahl
  function bestSplit(list) {
    let best = -1, runs = [], cur = null;
    for (let i = 5; i <= 90; i++) {
      const t = i / 100, acc = list.filter(r => (r.p < t) === r.closed).length;
      if (acc > best) { best = acc; runs = []; cur = null; }
      if (acc === best) { if (cur && cur.e === i - 1) cur.e = i; else { cur = { s: i, e: i }; runs.push(cur); } }
    }
    const r = runs.reduce((a, b) => (b.e - b.s > a.e - a.s ? b : a));
    return { acc: best / list.length, t: (r.s + r.e) / 200 };
  }

  return { analyse, calibVowel, calibOk, openness, resample, bestSplit, med };
})();
