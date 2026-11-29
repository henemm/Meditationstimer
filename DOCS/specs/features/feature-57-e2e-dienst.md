---
entity_id: feature-57-e2e-dienst
type: feature
created: 2026-11-29
updated: 2026-11-29
status: draft
workflow: e2e-57-claude-dienst
issue: 57
epic: 44
parent: claude-verbindung-app
---

# #57 Abschluss: Ende-zu-Ende mit dem echten Dienst im Simulator

## Approval

- [ ] Approved

## Purpose

Letzter offener Punkt von #57 („Fertig, wenn … Ende-zu-Ende mit dem echten Dienst im Simulator“): Die Kette Claude-Konnektor, Dienst `https://habits.henemm.com`, App im Simulator (Debug-Bau), Rückmeldung an den Dienst wird einmal echt durchlaufen und belegt. Alle Teile (Schnitte 1 bis 5a) sind gemergt; es entsteht kein App-Code, nur ein Nachweis.

## Source

- Kontext und Analyse (maßgeblich): `DOCS/context/e2e-57-claude-dienst.md`, Abschnitt „Analysis“
- Elternspec: `openspec/specs/features/claude-verbindung-app.md` (Verhalten 2 bis 4), `openspec/specs/features/claude-annahme.md` (Regel 5: Rücknahme)
- Dienst: `openspec/specs/integrations/claude-dienst.md` (`delivery_status`, `item_withdraw`), `DOCS/specs/features/feature-57-s4-abgleich.md`, `feature-57-s5-einstellungen.md`

## Affected Files

Keine App-Dateien, kein Test-Code, keine Änderung an Dienst, Schema, Entitlements, Katalog.

Neu nur der Beleg:
- `DOCS/artifacts/e2e-57-claude-dienst/` (Screenshots je Schritt, dunkel genügt)
- Kommentar am Issue #57 (Schritte, Ergebnisse, Uhrzeiten mit Zeitzone, Screenshot-Pfade)

## Scope

**Estimated Changes:** 0 App-Dateien, 0 LoC App-Code, 0 LoC Test-Code. Neu nur Beleg-Screenshots und ein Issue-Kommentar.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| Dienst `https://habits.henemm.com` (#56, henemm-infra) | Upstream | läuft (`/health` 200) |
| Konnektor „Healthy Habits“ in Claude | Upstream | eingerichtet, `overview` antwortet (2026-11-29) |
| Hennings Apple-ID im Simulator | Vorbedingung | fehlt, gibt Henning einmal ein |
| #57 Schnitte 1–5a (gemergt) | Upstream | vorhanden |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine (reiner Nachweis, keine Architektur berührt).

## Vorbedingungen und Rollen

- Claude: Debug-Bau für `iPhone 17 Pro` (iOS 27.2) bauen und installieren, **ohne** Startargument `enable-testing` (sonst Stand-in und stummer Abgleich) starten. Das geschieht vor dem Ruf an Henning; erst dann wird er gerufen.
- Henning (einmalig, im Simulator): Apple-ID in den Simulator-Einstellungen anmelden, dieselbe wie beim Konnektor (andere ID = andere `sub` = anderes Konto, ggf. von `ALLOWED_APPLE_SUBS` abgewiesen); danach in der App Einstellungen, „Claude-Verbindung“, „Mit Apple anmelden“. Zugangsdaten und Zwei-Faktor gibt nur er ein.
- Wortlaut der Testlieferung (eine Übung, Name klar als Test, z. B. mit Präfix „TEST E2E“) lässt Claude vor dem Liefern von Henning bestätigen (Konnektor-Regel 3). Der Konnektor liefert nur das Bestätigte.
- Keine Aktion auf Hennings Geräten (iPhone, iPad, Watch, Mac als Zielgerät). Nur Simulator und eigene Rechner-Ressourcen.
- Vorher auf dem Server prüfbar (nur Namen, kein Inhalt): Bundle-ID `henemm.Meditationstimer-iOS` steht in `APPLE_CLIENT_IDS`.

## Expected Behavior

Der Abgleich läuft beim Start und bei jedem Wechsel in den Vordergrund; Lieferungen erscheinen ohne Zutun in der App.

## Acceptance Criteria

Der echte Durchlauf, Schritt für Schritt. Jeder Schritt ist erst bestanden, wenn der genannte Beleg vorliegt.

- **AC-1 Anmeldung.** Given Debug-Bau ohne `enable-testing`, Henning ist im Simulator mit seiner Apple-ID angemeldet, When „Mit Apple anmelden“ in „Claude-Verbindung“, Then zeigt die Seite „Angemeldet mit Apple“ (`claudeSettings.status`) und der Link in den Einstellungen „Angemeldet“; kein Hinweis „nicht zugelassen“ oder „später erneut“. Beleg: Screenshot der Seite.
- **AC-2 Erster Abgleich.** Given AC-1, When die App per Home-Geste in den Hintergrund und wieder in den Vordergrund geholt wird (simctl), Then ist „Letzter Abgleich“ (`claudeSettings.lastSync`) gesetzt (nicht „Noch nicht“), und `overview` des Konnektors meldet nicht mehr `no_transcript`. Beleg: Screenshot der Seite, `overview`-Ausgabe (nur die Meldungsfelder, keine Inhalte).
- **AC-3 Lieferung.** Given AC-2 und von Henning bestätigter Wortlaut, When Claude über den Konnektor die Testübung mit `exercise_define` liefert und die App erneut in den Vordergrund kommt, Then erscheint die Übung in der App (Übungsliste, sichtbar mit dem Testnamen), und `delivery_status` meldet für diese Lieferung `accepted`. Zwischenstand vor dem Wechsel: `waiting`, in der Sprache der Grundregel 4 „liegt bereit“, nicht „ist in der App“. Beleg: Screenshot der Übung in der App, `delivery_status`-Ausgabe.
- **AC-4 Rückzug.** Given AC-3, When Claude die Testlieferung mit `item_withdraw` (`itemId` der Testübung, `why` nennt den Test) zurückzieht, Then entsteht eine Rücknahme-Lieferung (`waiting`, da der Baustein schon in der App ist; Dienstspec Abschnitt Umsetzung B2a-5), und beim nächsten Vordergrund-Wechsel entfernt die App die Übung aus der Liste „wie ein von Henning gelöschter Baustein, ohne Papierkorb“ (Elternspec `claude-annahme.md` Regel 5, Lieferformat 3.4). `delivery_status` zeigt die Rücknahme als `accepted`; nach dem folgenden Abgleich steht der Baustein in der Abschrift nicht mehr als aktiv (Dienst nach außen `withdrawn`). Beleg: Screenshot der Liste ohne die Testübung, `delivery_status`-Ausgabe. Hat Henning die Testübung vorher selbst geändert, lehnt die App die Rücknahme mit `CHANGED_ON_IPHONE` ab („das iPhone gewinnt“); das ist dann kein Fehler, die Übung wird stattdessen von Henning wie jede andere gelöscht, und der Befund steht im Kommentar. Im Normalfall ändert niemand die Übung.
- **AC-5 Regression.** Given unveränderter Code, Then bleibt die bestehende Unit-Suite grün (`Executed N tests`, N ≥ 1, Aufruf aus dem Projektordner mit `xcodebuild test ... -only-testing:LeanHealthTimerTests`). Die UI-Suite ist nicht erneut zu fahren, weil kein Code und keine Testdatei geändert wird (Aufwand angemessen; Hinweis im Beleg). Beleg: Protokollzeile `Executed N tests`.

Side effects: Es entstehen echte Daten in Hennings Konto (Abschrift, eine Testlieferung samt Rücknahme). Die Testübung ist klar als Test benannt und wird in AC-4 zurückgezogen; der Konnektor löscht nie (Grundregel 6), die Lieferhistorie bleibt im Dienst.

### Bekannte Eigenheit (nur dokumentieren, nicht ändern)

Das Anmelden löst keinen Abgleich aus. Der erste Abgleich läuft erst beim nächsten Vordergrund-Wechsel oder Neustart (Auslöser: `.task` und `scenePhase == .active` im App-Struct, Schnitt 4). Das deckt sich mit „Lieferungen erscheinen beim nächsten Öffnen“ und ist kein Defekt. Der Durchlauf (AC-2, AC-3, AC-4) holt den Vordergrund-Wechsel deshalb jedes Mal ausdrücklich nach; der Bericht erwähnt es einmal.

## Risiken und Rückfall

- **Sign in with Apple im Simulator unzuverlässig** (hängt oder Fehler 1000; Apple-Foren developer.apple.com/forums/thread/676571 und /837902). Rückfall in dieser Reihenfolge:
  1. Neustart des Simulators, Apple-ID erneut anmelden, erneut versuchen.
  2. **Rückfall B (iPhone):** nur wenn Henning wörtlich „jetzt ist ein Test möglich“ schreibt; vorher per `AskUserQuestion` sagen, was auf dem Gerät läuft und wie lange. Ohne sein Wort keine Aktion auf dem Gerät. B weicht von „im Simulator“ ab; die Abnahme von #57 braucht dann seine ausdrückliche Zustimmung zur geänderten Definition.
  3. **Rückfall C (Teil-E2E ohne Apple):** Abholen, Melden und Abschrift mit einer per Server-Werkzeug ausgestellten Sitzung. **C erfüllt die Definition of Done von #57 nicht voll**, weil genau die Anmeldung (der riskanteste Teil) umgangen wird; C ist nur ein Teilnachweis, #57 bliebe offen und der Befund steht im Kommentar.
- Falsche Apple-ID: zweites Konto; kann von `ALLOWED_APPLE_SUBS` mit 401 „nicht zugelassen“ abgewiesen werden. Dann die richtige ID verwenden, kein Eingriff am Dienst von hier aus.
- `aud`-Abweichung (Bundle-ID nicht in `APPLE_CLIENT_IDS`): 401 bei der Anmeldung; wird vor dem Ruf an Henning am Server geprüft.
- Start mit `enable-testing`: Abgleich stumm, Stand-in statt Apple; der Lauf wäre wertlos. Startargumente werden im Beleg genannt.
- Dienst nicht erreichbar (503): Lauf auf später verschieben, kein Eingriff in App oder Dienst.

## Tests

Keine neuen automatisierten Tests. Der Nachweis ist der echte Durchlauf gegen den echten Dienst; jede Attrappe oder Stand-in würde genau die Kette verdecken, die hier bewiesen werden soll (Lehre #136: ein Aufbau, der sich den Ausgangszustand selbst herstellt, prüft nur den halben Weg). Die Teile sind durch die Tests der Schnitte 1 bis 5a abgedeckt und werden in AC-5 nur als unverändert grün bestätigt.

## Test Plan

- [ ] Durchlauf AC-1 bis AC-4 im Simulator mit Screenshots unter `DOCS/artifacts/e2e-57-claude-dienst/`
- [ ] Konnektor-Belege: `overview` vor und nach dem ersten Abgleich, `delivery_status` nach Lieferung und nach Rücknahme (gefiltert, ohne Rohdaten)
- [ ] Unit-Suite grün, Protokollzeile `Executed N tests` (AC-5)
- [ ] Kommentar am Issue #57 mit Ergebnis je AC; danach #57 schließen (nur bei vollem Ablauf A; bei Rückfall C bleibt es offen)

## Definition of Done

- [ ] AC-1 bis AC-5 nachgewiesen (Ablauf A im Simulator)
- [ ] Testübung zurückgezogen und aus der App verschwunden (AC-4)
- [ ] Screenshots im Repo, Kommentar am Issue #57
- [ ] Kein App-Code, kein Testcode geändert
- [ ] Änderungen am Gerät von Henning: keine

## Changelog

- 2026-11-29: Initial spec created
