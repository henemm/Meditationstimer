# Protokollvorlage der Probe im echten Betrieb (#241, S14)

Spec: `DOCS/specs/features/feature-241-probe-im-betrieb.md` (AC-6). Der lokale Lauf (`Scripts/probe-auftraege.sh`) und der
Gerätelauf (`DOCS/probe/geraetelauf.md`) füllen dieselbe Vorlage: ein Block je Satz der Auftragsliste und ein Block je
Zusatzprüfung (AC-8, Rückweg AC-5, Vergleich `overview` AC-3). Kein Feld bleibt leer; was nicht belegbar ist, steht als
„nicht belegbar“ mit Grund im Befund.

## Kopf des Protokolls

- Lauf: lokal (Prüfdienst `server/test/kettendienst.ts`) oder Gerätelauf (Betrieb `https://habits.henemm.com`)
- Dienst-Stand: Image-Kennzeichen und Antwort von `/health` (nur im Gerätelauf; Datenbank und Umgebung des Betriebs werden nie gelesen)
- Modell: Teilagent (lokal) bzw. Claude Code mit Connector (Gerätelauf)
- Beginn und Ende: Ortszeit mit Zone

## Block je Satz

### Satz <Nr>: <Lieferart>

- **Satz:** wörtlich aus `DOCS/probe/auftragsliste.md`
- **Gebauter Aufruf:** Werkzeugname und Argumente als JSON, wie vom Modell gebaut (bei mehreren Aufrufen alle, in Reihenfolge)
- **Ergebnis:** angenommen (mit `deliveryId`) oder abgelehnt, jeweils mit Wortlaut der Antwort des Dienstes
- **Zeitpunkt:** Ortszeit mit Zone, z. B. 2026-12-11 21:40:05 MEZ (Europe/Berlin)
- **Wirkung:** was in der App geschah (Gerätelauf) bzw. Stand laut `delivery_status` („ist in der App“ oder „liegt bereit“ mit Begründung, lokal ohne App)
- **Beleg:** Bild (Dateipfad des Bildschirmfotos) oder Statusantwort (`delivery_status`, `history`) im Wortlaut
- **Befund:** erwartet / Abweichung mit Beschreibung; eine erwartete Ablehnung (Budget) ist kein Fehler

## Block je Zusatzprüfung

### Zusatzprüfung <Kennbuchstabe>: <Name>

- **Satz:** Auslöser der Prüfung (Satz oder Handlung, z. B. „Antwort geben und App sofort verlassen“)
- **Gebauter Aufruf:** gelesene Werkzeuge mit Argumenten (z. B. `history`, `overview`), sonst „keiner“
- **Ergebnis:** Antwort des Dienstes im Wortlaut (gekürzt auf das Belegende)
- **Zeitpunkt:** Ortszeit mit Zone
- **Wirkung:** beobachtete Wirkung am Gerät oder im Dienst
- **Beleg:** Bild oder Statusantwort
- **Befund:** erwartet / Abweichung / nicht belegbar mit Grund

## Block Health am Gerät

(nur Gerätelauf; Grenze 4 der Gegenprüfung #267 D4, siehe `DOCS/probe/geraetelauf.md`)

- **Satz:** „Health am Gerät“ (Berechtigung und echte Gerätedaten)
- **Gebauter Aufruf:** `history` (Zeitraum heute), sonst keiner
- **Ergebnis:** Berechtigungsstatus vorher (nur gelesen, nichts geändert); bei ohnehin verweigerter Berechtigung: gemeldet wird „unbekannt“ oder 0
- **Zeitpunkt:** Ortszeit mit Zone
- **Wirkung:** Probe-Einheiten (1 bis 2 Minuten) neben den echten Daten: Dauer, Art, Zeitpunkt korrekt, keine Doppelungen
- **Beleg:** Bild der Health-Sicht bzw. Statusantwort `history`
- **Befund:** erwartet / Abweichung / nicht belegbar (z. B. Berechtigung erteilt, Verhalten bei Verweigerung darum nicht beobachtbar)

## Bekannte Grenzen (keine Fehler)

Aus der Gegenprüfung #267 D4 (Kommentare an #241 und #267). Trifft ein Punkt zu, steht im Befund „bekannte Grenze“ mit Nummer:

1. Beendeter Stufenplan ohne Vermerk „abgebrochen“ (kommt mit #267 D5): erwartet.
2. Einheiten von der Uhr und „Challenge beenden“ melden erst beim nächsten Anstoß: im Feld Wirkung Zeitpunkt der Handlung und Zeitpunkt, ab dem `history` sie zeigt (gemessene Wartezeit).
3. Nachholen nach Netzfehler erst beim nächsten Anstoß oder Öffnen der App (nur Unit-geprüft): bis dahin fehlt der Eintrag erwartet.
4. Health bisher nur im Simulator belegt: eigener Block „Health am Gerät“.

## Abschluss

- Je Auftrag eine Zeile: Nr, Ergebnis, Beleg (Grundlage des Abschlusskommentars in Issue #241).
- Offen und nicht belegbar, mindestens: #267 D5 (abgebrochener Stufenplan erscheint im Rückblick ohne Vermerk „abgebrochen“; ausgenommen, nicht am Gerät geprüft); Nachholen nach Netzfehler nur Unit-geprüft (erst beim nächsten Anstoß oder Öffnen der App).
