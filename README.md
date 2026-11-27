# Accento Zero

Aussprachetraining für Italienisch auf nahezu professionellem Niveau. Version 1 trainiert offenes und geschlossenes **e/o** nach Dizione (é/è, ó/ò).

Läuft als Web-App (PWA) im iPhone-Safari: öffnen, **Teilen › Zum Home-Bildschirm**.

## Ablauf
1. **Kalibrierung:** i, a, u gehalten, damit die Messung auf die eigene Stimme passt.
2. **Diagnose:** 20 Wörter, die Grenze zwischen offen und geschlossen wird aus der eigenen Stimme bestimmt.
3. **Training:** 12 Wörter pro Session, Fehlwörter und Minimalpaare zuerst, mit Sofort-Feedback.

## Technik
- Aufnahme per Web Audio, Analyse komplett auf dem Gerät (keine Server, keine Daten nach außen)
- Formanten F1/F2 per LPC, Öffnungsgrad als Projektion auf die Achse i→a bzw. u→a (Bark)
- Grenze pro Nutzer: beste Trennung über die letzten 80 Messungen
- Daten in `localStorage`, offline dank Service Worker

Dateien: `index.html`, `app.js` (UI), `dsp.js` (Signalverarbeitung), `words.js` (Wortschatz), `sw.js`, `manifest.webmanifest`.
