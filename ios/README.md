# Accento Zero – iOS-App

Native iPhone-App (SwiftUI, iOS 17+). Gleiche Module wie die Web-App, aber mit nativer Audio-Steuerung
(Aufnahme und Wiedergabe über den Lautsprecher, auch im Lautlos-Modus) und italienischer Frauenstimme.

## Auf dem iPhone installieren
1. Repository auf den Mac laden (GitHub Desktop oder `git clone`).
2. `ios/AccentoZero.swiftpm` doppelklicken – öffnet sich in Xcode (15 oder neuer).
3. iPhone per Kabel verbinden, oben als Ziel auswählen.
4. Projekt „Accento Zero“ › *Signing & Capabilities* › *Team*: eigene Apple-ID wählen.
5. ▶︎ Run. Beim ersten Mal auf dem iPhone: *Einstellungen › Allgemein › VPN & Geräteverwaltung* › Entwickler vertrauen.

Ohne bezahltes Entwicklerkonto läuft die App 7 Tage, danach erneut mit ▶︎ installieren.

## Stimme
Die App nimmt automatisch die beste installierte italienische Frauenstimme. Für die natürlichste Stimme:
*Einstellungen › Bedienungshilfen › „Read & Speak“ (bis iOS 18: Gesprochene Inhalte) › Stimmen › Italienisch › Federica (Premium)* laden.

## Daten aus der Web-App übernehmen
Web-App: *Progressi › Copia dati*. iOS-App: *Progressi › Importa dati dalla web app* › einfügen.

## Aufbau
- `DSP.swift` – Signalverarbeitung (reines Swift; Tests in `ios/DSPTests`)
- `Audio.swift` – Aufnahme, Wiedergabe, Sprachausgabe
- `Store.swift` – Zustand, Auswertung, Percorso, Lessico
- `Content.swift`, `Model.swift` – Inhalte und Module
- Views: `HomeView`, `PathView`, `PracticeView`, `CalibrationView`, `LexiconView`, `TextsView`, `StatsView`
