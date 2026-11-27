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
    const runs = []; let cur = [], cs = 0;
    const close = end => {
      if (cur.length >= 3) {
        const c = cur.slice(Math.floor(cur.length * 0.2), Math.ceil(cur.length * 0.8));
        runs.push({ f1: med(c.map(v => v[0])), f2: med(c.map(v => v[1])), e: cur.reduce((s, v) => s + v[2], 0), n: cur.length, s: cs, end });
      }
      cur = [];
    };
    fr.forEach((v, f) => {
      if (v && cur.length && Math.abs(v[0] - cur[cur.length - 1][0]) < 90 && Math.abs(v[1] - cur[cur.length - 1][1]) < 220) cur.push(v);
      else { close(f); if (v) { cur = [v]; cs = f; } }
    });
    close(fr.length);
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
    // Alle Übungswörter sind auf der ersten Silbe betont: im vorderen Teil des Wortes den längsten
    // kräftigen passenden Vokal nehmen (kurze Übergänge wie ein r oder l am Anfang fallen so weg)
    const maxMean = Math.max(0, ...runs.map(r => r.e / r.n));
    const w0 = Math.min(...runs.map(r => r.s)), w1 = Math.max(...runs.map(r => r.end));
    const strong = ok.filter(r => r.e / r.n >= 0.5 * maxMean && r.s < w0 + 0.6 * (w1 - w0));
    const pool = strong.length ? strong : ok;
    // Unter den ausreichend langen Abschnitten den ersten kräftigen nehmen: der betonte Vokal ist
    // lauter als l, r, m, n, die ebenfalls stimmhaft sind und stabile Formanten haben können
    const longEnough = pool.filter(r => r.n >= 6), base = longEnough.length ? longEnough : pool;
    const top = Math.max(...base.map(r => r.e / r.n));
    const pick = base.find(r => r.e / r.n >= 0.55 * top);
    if (!pick) return { err: 'novowel' };
    const P = E ? i : u;
    const ax = bark(a.f1) - bark(P.f1), ay = bark(a.f2) - bark(P.f2);
    const vx = bark(pick.f1) - bark(P.f1), vy = bark(pick.f2) - bark(P.f2);
    return { p: (vx * ax + vy * ay) / (ax * ax + ay * ay), f1: pick.f1, f2: pick.f2, t0: pick.s * H / FS, t1: (pick.end * H + N) / FS };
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


  // ---------- Dauer, Stimmhaftigkeit, Aspiration ----------
  function frameFeat(x) {
    const nf = Math.floor((x.length - N) / H);
    if (nf < 10) return null;
    const rms = new Float64Array(nf), zc = new Float64Array(nf);
    for (let f = 0; f < nf; f++) {
      let s = 0, z = 0; const o = f * H;
      for (let i = 0; i < N; i++) { s += x[o + i] ** 2; if (i && (x[o + i] >= 0) !== (x[o + i - 1] >= 0)) z++; }
      rms[f] = Math.sqrt(s / N); zc[f] = z / N;
    }
    const db = Array.from(rms, v => 20 * Math.log10(v + 1e-9));
    return { nf, rms, zc, db, fl: quant(db, 0.1), pk: quant(db, 0.98) };
  }
  // Vokalinseln: laute, stimmhafte Abschnitte (Frames à 10 ms)
  function vowelIslands(F) {
    const thr = F.pk - 9, out = []; let st = -1;
    for (let f = 0; f <= F.nf; f++) {
      const on = f < F.nf && F.db[f] > thr && F.zc[f] < 0.2;
      if (on && st < 0) st = f;
      if (!on && st >= 0) { out.push([st, f]); st = -1; }
    }
    const m = [];
    for (const s of out) { if (m.length && s[0] - m[m.length - 1][1] <= 2) m[m.length - 1][1] = s[1]; else m.push(s); }
    return m.filter(s => s[1] - s[0] >= 3);
  }
  // Periodizität eines Abschnitts (0..1)
  function periodicity(x, o, n) {
    const y = new Float64Array(n);
    for (let i = 0; i < n; i++) { let s = 0; for (let k = 0; k < 6; k++) s += x[o + i + k] || 0; y[i] = s / 6; }
    let best = 0;
    for (let L = 37; L <= Math.min(147, n - 40); L++) {
      let a = 0, b = 0, c = 0;
      for (let i = 0; i + L < n; i++) { a += y[i] * y[i + L]; b += y[i] * y[i]; c += y[i + L] * y[i + L]; }
      const r = a / Math.sqrt(b * c + 1e-12); if (r > best) best = r;
    }
    return best;
  }
  // Doppie / Raddoppiamento: Anteil der Konsonantendauer an Vokal + Konsonant
  function gemination(x) {
    const F = frameFeat(x);
    if (!F || F.pk - F.fl < 15) return { err: 'silence' };
    const isl = vowelIslands(F);
    if (isl.length < 2) return { err: 'novowel' };
    const [v1, v2] = isl, C = v2[0] - v1[1], V = v1[1] - v1[0];
    if (C < 2) return { err: 'novowel' };
    return { p: C / (C + V), c: C * H / FS, v: V * H / FS };
  }
  // s/z: Anteil stimmhafter Frames im Konsonanten zwischen erstem und zweitem Vokal
  function voicing(x) {
    const F = frameFeat(x);
    if (!F || F.pk - F.fl < 15) return { err: 'silence' };
    const isl = vowelIslands(F);
    if (isl.length < 2) return { err: 'novowel' };
    let a = isl[0][1], b = isl[1][0];
    if (b - a < 2) return { err: 'novowel' };
    if (b - a > 4) { a++; b--; }
    let v = 0;
    for (let f = a; f < b; f++) if (F.db[f] > F.fl + 3 && periodicity(x, f * H, N) > 0.45) v++;
    return { p: v / (b - a), c: (b - a) * H / FS };
  }
  // p t k: Voice Onset Time (Sekunden) am Wortanfang
  function vot(x) {
    const F = frameFeat(x);
    if (!F || F.pk - F.fl < 15) return { err: 'silence' };
    const on = F.db.findIndex(d => d > F.fl + 0.5 * (F.pk - F.fl));
    if (on < 0) return { err: 'novowel' };
    const noise = Math.pow(10, F.fl / 20), peak = Math.pow(10, F.pk / 20);
    const s0 = Math.max(0, (on - 12) * H), s1 = Math.min(x.length - 1, (on + 4) * H);
    let burst = -1;
    for (let s = s0; s < s1; s++) if (Math.abs(x[s]) > Math.max(8 * noise, 0.05 * peak)) { burst = s; break; }
    if (burst < 0) return { err: 'novowel' };
    const W = 220, step = 27;
    for (let s = burst; s + W < x.length && s < burst + 0.2 * FS; s += step) {
      let e = 0, z = 0; for (let i = 0; i < W; i++) { e += x[s + i] ** 2; if (i && (x[s + i] >= 0) !== (x[s + i - 1] >= 0)) z++; }
      if (Math.sqrt(e / W) > 0.15 * peak && z / W < 0.2 && periodicity(x, s, W) > 0.7) return { p: (s - burst) / FS };
    }
    return { err: 'novowel' };
  }

  return { analyse, calibVowel, calibOk, openness, resample, bestSplit, med, gemination, voicing, vot };
})();
