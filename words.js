// Accento Zero – Wortschatz für das e/o-Training (Dizione)
// v: e = é chiusa, E = è aperta, o = ó chiusa, O = ò aperta
'use strict';
const WORDS = [
  // é chiusa
  { w: 'séra', v: 'e', ipa: 'ˈseːra' },
  { w: 'véla', v: 'e', ipa: 'ˈveːla' },
  { w: 'méla', v: 'e', ipa: 'ˈmeːla' },
  { w: 'néro', v: 'e', ipa: 'ˈneːro' },
  { w: 'vérde', v: 'e', ipa: 'ˈverde' },
  { w: 'péra', v: 'e', ipa: 'ˈpeːra' },
  { w: 'péso', v: 'e', ipa: 'ˈpeːso' },
  { w: 'téla', v: 'e', ipa: 'ˈteːla' },
  { w: 'réte', v: 'e', ipa: 'ˈreːte' },
  { w: 'séte', v: 'e', ipa: 'ˈseːte' },
  { w: 'pésca', v: 'e', ipa: 'ˈpeska', note: 'il pescare', pair: 'pèsca' },
  { w: 'vénti', v: 'e', ipa: 'ˈventi', note: 'il numero 20', pair: 'vènti' },
  // è aperta
  { w: 'bène', v: 'E', ipa: 'ˈbɛːne' },
  { w: 'fèsta', v: 'E', ipa: 'ˈfɛsta' },
  { w: 'sètte', v: 'E', ipa: 'ˈsɛtte' },
  { w: 'vènto', v: 'E', ipa: 'ˈvɛnto' },
  { w: 'tèrra', v: 'E', ipa: 'ˈtɛrra' },
  { w: 'bèllo', v: 'E', ipa: 'ˈbɛllo' },
  { w: 'fèrro', v: 'E', ipa: 'ˈfɛrro' },
  { w: 'sèdia', v: 'E', ipa: 'ˈsɛːdja' },
  { w: 'èrba', v: 'E', ipa: 'ˈɛrba' },
  { w: 'mèdico', v: 'E', ipa: 'ˈmɛːdiko' },
  { w: 'pèsca', v: 'E', ipa: 'ˈpɛska', note: 'il frutto', pair: 'pésca' },
  { w: 'vènti', v: 'E', ipa: 'ˈvɛnti', note: 'i venti che soffiano', pair: 'vénti' },
  // ó chiusa
  { w: 'sóle', v: 'o', ipa: 'ˈsoːle' },
  { w: 'vóce', v: 'o', ipa: 'ˈvoːtʃe' },
  { w: 'tórre', v: 'o', ipa: 'ˈtorre' },
  { w: 'córsa', v: 'o', ipa: 'ˈkorsa' },
  { w: 'fórno', v: 'o', ipa: 'ˈforno' },
  { w: 'pónte', v: 'o', ipa: 'ˈponte' },
  { w: 'sórdo', v: 'o', ipa: 'ˈsordo' },
  { w: 'lóro', v: 'o', ipa: 'ˈloːro' },
  { w: 'dópo', v: 'o', ipa: 'ˈdoːpo' },
  { w: 'códa', v: 'o', ipa: 'ˈkoːda' },
  { w: 'bótte', v: 'o', ipa: 'ˈbotte', note: 'il barile', pair: 'bòtte' },
  // ò aperta
  { w: 'còsa', v: 'O', ipa: 'ˈkɔːsa' },
  { w: 'pòrta', v: 'O', ipa: 'ˈpɔrta' },
  { w: 'nòtte', v: 'O', ipa: 'ˈnɔtte' },
  { w: 'ròsa', v: 'O', ipa: 'ˈrɔːza' },
  { w: 'òro', v: 'O', ipa: 'ˈɔːro' },
  { w: 'bòsco', v: 'O', ipa: 'ˈbɔsko' },
  { w: 'mòrte', v: 'O', ipa: 'ˈmɔrte' },
  { w: 'còrpo', v: 'O', ipa: 'ˈkɔrpo' },
  { w: 'pòsto', v: 'O', ipa: 'ˈpɔsto' },
  { w: 'fòrte', v: 'O', ipa: 'ˈfɔrte' },
  { w: 'bòtte', v: 'O', ipa: 'ˈbɔtte', note: 'i colpi', pair: 'bótte' }
];
// Diagnose: je 5 Wörter pro Klasse, gemischt
const DIAG = ['bène', 'séra', 'còsa', 'sóle', 'fèsta', 'néro', 'pòrta', 'vóce', 'sètte', 'véla',
  'nòtte', 'tórre', 'vènto', 'vérde', 'ròsa', 'córsa', 'tèrra', 'méla', 'òro', 'fórno'];
const famOf = v => (v === 'e' || v === 'E') ? 'E' : 'O';
const isClosed = v => v === 'e' || v === 'o';
