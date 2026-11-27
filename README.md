# Accento Zero

Aussprachetraining für Italienisch auf nahezu professionellem Niveau, nach Dizione.

## Module
- **e / o** offen und geschlossen (é/è, ó/ò), Messung über Formanten
- **Doppie** (fato/fatto), Messung der Konsonantendauer im Verhältnis zum Vokal
- **Raddoppiamento sintattico** (a casa / la casa)
- **s und z** stimmlos/stimmhaft (casa/rosa, pizza/mezzo), Messung der Stimmhaftigkeit
- **p t k ohne Behauchung**, Messung der Voice Onset Time (Ziel < 35 ms)
- **Lessico**: 40 Ausdrücke mit Wiederholung in Intervallen
- **Testi**: 12 Kurztexte zu Alltagsthemen, Vorlesen mit Aufnahme, Modell per Sprachausgabe
- Gemischtes Tagestraining, Punkte, Level, Serie

Läuft als Web-App (PWA) im iPhone-Safari: öffnen, **Teilen › Zum Home-Bildschirm**.

## Ablauf
1. **Kalibrierung:** i, a, u gehalten, damit die Messung auf die eigene Stimme passt.
2. **Diagnose:** 20 Wörter, die Grenze zwischen offen und geschlossen wird aus der eigenen Stimme bestimmt.
3. **Training:** gemischt oder pro Modul, Fehlwörter und Minimalpaare zuerst, mit Sofort-Feedback.

## Technik
- Aufnahme per Web Audio, Analyse komplett auf dem Gerät (keine Server, keine Daten nach außen)
- Formanten F1/F2 per LPC, Öffnungsgrad als Projektion auf die Achse i→a bzw. u→a (Bark)
- Grenze pro Nutzer: beste Trennung über die letzten 80 Messungen
- Daten in `localStorage`, offline dank Service Worker

Dateien: `index.html`, `app.js` (UI), `dsp.js` (Signalverarbeitung), `words.js` (e/o-Wörter), `content.js` (weitere Module, Lessico, Texte), `sw.js`, `manifest.webmanifest`.
