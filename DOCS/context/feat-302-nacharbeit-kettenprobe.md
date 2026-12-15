# Kontext: #302 Nacharbeiten Kettenprobe

Workflow `feat-302-nacharbeit-kettenprobe`, Teil von Epic #160. Herkunft: Gegenprüfung #262 (Tech Lead, „Später:“-Zeile),
Adversary-Befund F002 aus `DOCS/artifacts/s13-kettenprobe-abschluss-262/adversary-dialog.md`, Abschlusskommentar #230.
Wartebedingung (Gerätelauf S14, #241) laut Orchestrator am 13.12. erfüllt.

## Einordnung (Ziel vor Ticket)

- Bereich: Gewohnheiten (Punkt 1) und der Rückweg App → Dienst → Claude (Punkte 2, 3), bereichsübergreifend.
- Baustein: Verlässlichkeit der Kette „Claude liefert → App spielt ab → App meldet zurück“. Keine neue Fähigkeit, keine sichtbare Änderung.
- Von Claude lieferbar: nicht berührt (keine neue Lieferform). Es geht um Ehrlichkeit der Rückmeldung.

## Punkt 1: Speichern scheitert still (F002)

- `Services/TrackerManager.swift:29` `createTracker` (`if save { try? context.save() }`), `:35` `deleteTracker`, `:82` `logEntry`,
  `:192` `removeLastLogToday` schlucken Fehler.
- Aufrufer: `CustomTrackerSheet.swift:400` (Anlegen), `TrackerEditorSheet.swift:496` und `ChallengeTodayCard.swift:320` (Löschen),
  neun Aufrufe von `logEntry`/`removeLastLogToday` in App und Services.
- Claude-Lieferungen gehen nicht über diesen Pfad: `ClaudeTrackerGateway.performReportingFailure` (`Models/ClaudeTrackerGateway.swift:52`)
  ruft `createTracker(..., save: false)`, speichert selbst über einen einspeisbaren `save`-Abschluss, macht bei Fehler `rollback()` und
  meldet `saveFailed` an den Dienst. Das ist das Vorbild (bewährtes Muster im Repo).
- Wirkung des Schluckens: Der Kontext behält die nicht gespeicherte Änderung (eingefügt bzw. gelöscht). Die Abschrift an den Dienst
  (`ClaudeSync` → `trackers()` liest per Fetch aus dem Hauptkontext) meldet dann einen Zustand, der nicht gespeichert ist; nach
  Neustart ist er weg. Kein Protokoll.
- Testbarkeit: `TrackerManager` ist Singleton mit privatem `init`; ein echtes `ModelContext.save()` lässt sich schwer zum Scheitern bringen.
  Vorbild Gateway: Speichern als einspeisbarer Abschluss.

## Punkt 2: Gegenprobe Rückweg fehlt

- Gegenprobe heute (`server/test/kettendienst.ts:110-142`): `KETTE_GEGENPROBE=1` verfälscht jeden Aufruf eines **schreibenden** Werkzeugs
  (Hinweg Claude → Dienst → App). Lesewerkzeuge (`history` u. a.) bleiben unverändert.
- Auswertung `Scripts/kettenprobe.sh:97-147` (`auswerten_gegenprobe`): jede Probe rot oder mit Grund in `DOCS/vertrag/kettenprobe-tabelle.md`;
  Belege mit Zusatz `-gegenprobe`. Sollzahl `RueckwegGewohnheitenUITests` = 12 (`kettenprobe.sh:52`).
- Rückweg-Klasse `LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift` (12 Tests): liefert per Werkzeug, bedient die App,
  vergleicht `history.trackers`/`history.challenges` am Dienst mit der Erwartung.
- Lücke: Verfälschung auf dem Rückweg (Abschrift der App, `POST /app/transcript`, oder Ausgabe von `history`) wird nie geprüft.
  Der Prüfdienst hat bereits einen Vorsatz vor `/app/transcript` (`stoerungVorsatz`, Störschalter 503), dort ließe sich die Abschrift verfälschen.
- Nur Prüfwerkzeug (`server/test/`, `Scripts/`, `DOCS/`), kein App-Code, kein Betrieb.

## Punkt 3: Nachsendung nach 400

- `Meditationstimer iOS/Claude/ClaudeSync.swift:72-86`: Abschrift `first`; bei 400 einmal `bare` (`withoutHabits: true`) nachgesendet.
- `TranscriptBuilder.build` (`Models/TranscriptBuilder.swift:104-106`) setzt `reminders` vor dem Gewohnheiten-Teil; `bare` trägt also
  die Erinnerungen weiter.
- Originalhinweis Tech Lead (#262, Kommentar): „Lehnt der Dienst wegen `reminders` ab, hilft das Nachsenden ohne `trackers` nicht. Soll die
  Schutzregel auch für `reminders` gelten, müsste die Nachsendung beide Felder weglassen.“ „Später: … Nachsendung nach 400 auch ohne `reminders`.“
- Der Ticket-Text („enthält die Nachsendung die Erinnerungen nicht“) gibt das verkürzt wieder; gemeint ist: Eine vom Dienst abgelehnte
  Erinnerung (z. B. `reminderProblem` in `server/src/transcripts.ts:70-83`) blockiert heute die ganze Abschrift, auch Meditation und Workout.
- Bestehende Tests: `ReminderTranscriptTests` (Builder), keine Probe des Ablaufs in `ClaudeSync` bei 400.

## Grenzen

- Schwere Läufe nur über `Scripts/mit-sperren.sh` bzw. `kettenprobe.sh` (nimmt Sperren selbst); parallel laufen #241, #229 und eine weitere Nacharbeit.
- Kein Gerät von Henning, nichts am Betrieb des Dienstes.

## Erste Einschätzung für die Analyse (Vorgängersitzung, 2026-12-14)

- Ein Durchgang reicht voraussichtlich: App-Code geschätzt unter 60 Zeilen (Punkt 1 etwa 30, Punkt 3 etwa 15), Punkt 2 nur Prüfwerkzeug.
- Punkt 1: Muster des Gateways übernehmen (einspeisbares Speichern, bei Fehler `rollback()` und Protokollzeile über `Logger`); so meldet die
  nächste Abschrift nichts Ungespeichertes. Unit-Test mit scheiterndem Speichern zuerst rot.
- Punkt 3: gestufte Nachsendung statt Einzelschritt: nach 400 erst ohne Gewohnheiten (Erinnerungen bleiben drin, wie heute), bei erneutem 400
  zusätzlich ohne `reminders`. Erfüllt beide Lesarten: Erinnerungen kommen an, wenn die Gewohnheiten der Grund waren; Meditation und Workout
  kommen an, wenn eine Erinnerung der Grund war. Test auf App-Seite (ClaudeSync mit Attrappe des Dienstes) und Dienst-Seite (abgelehnte
  Erinnerung → 400, Abschrift ohne `reminders` → angenommen), dazu Lauf `KettenprobeErinnerungenUITests/`.
  In der Spec festhalten, dass der Ticket-Text verkürzt war (Originalhinweis #262 im Abschnitt Punkt 3 oben).
- Punkt 2: eigene Gegenprobe-Art für den Rückweg, z. B. `KETTE_GEGENPROBE=rueckweg`: der Prüfdienst verfälscht die Abschrift der App am Vorsatz vor
  `POST /app/transcript` (Antworten, Notizen, Tage, Werte), Lieferungen bleiben echt; so ist jedes Rot dem Rückweg zuzuordnen. Auswertung
  über das bestehende `auswerten_gegenprobe`, Gründe für grüne Proben in `DOCS/vertrag/kettenprobe-tabelle.md`, Rohprotokoll mit Stand ins Repo.

## Auftragsgrenzen (Orchestrator, gelten für jede Nachfolgerin und jeden Teilagenten)

Bis ausgeliefert (PR, grüne CI, Merge selbst) samt Belegkommentar am Issue. Schwere Läufe nur über `Scripts/mit-sperren.sh`; auf dem iMac immer
nur ein großer Lauf, parallel laufen #241, #229 und eine zweite Nacharbeit (deren Bereiche nicht anfassen). Kein Gerät von Henning, nichts am
Betrieb des Dienstes, keine Secrets. Teilagenten und Nachfolgerinnen nur Opus oder Sonnet. Freigaben mit Hennings Wort nie selbst geben, keinen
Hook umgehen: Stand als Issue-Kommentar („Von Claude lieferbar: …“), dann warten; der Orchestrator holt die Antwort. Produktfragen ebenso als
Kommentar mit Optionen und Empfehlung. Abgebrochene GitHub-Jobs ohne Fehler: neu starten. Issue nach end-to-end schließen, eigenen
Arbeitsbereich mit `herdr workspace close` zeitversetzt schließen.

## Analysis (Sitzung 2026-12-14, nach Prüfung im Code)

Art: Nacharbeit (Fehlerbehebung Punkte 1 und 3, Prüflücke Punkt 2). Ziel vor Ticket: Bereich Gewohnheiten plus Rückweg; keine neue
Fähigkeit, nichts Sichtbares, Von Claude lieferbar: nicht berührt (keine neue Lieferform).

### Befunde (geprüft)

- Punkt 1: vier verschluckte Speicherstellen in `Services/TrackerManager.swift` (L29, L35, L82, L192). Alle Aufrufer (rund 12 Stellen in
  9 Dateien) sind nicht werfend und ignorieren Rückgaben. Nach gescheitertem `logEntry` laufen HealthKit-Schreiben und Abbruch passender
  Smart Reminders trotzdem. Kein Unit-Test stellt ein scheiterndes Speichern am `TrackerManager` nach.
- Punkt 3: `ClaudeSync.swift:74-86` sendet nach 400 genau einmal ohne Gewohnheiten, Erinnerungen bleiben drin. Ursache einer 400 durch
  Erinnerungen: `reminderProblem` (`server/src/transcripts.ts:71-84`: doppelte Kennung, unbekanntes Programm/Atemübung). Abschrift ohne
  `reminders` nimmt der Dienst an und liest sie als „keine Erinnerungen“ (`server/src/read-tools.ts:26`). Kein App-Test für eine von
  Erinnerungen verursachte 400, kein Dienst-Test, der `reminderProblem` trifft.
- Punkt 2: `stoerungVorsatz` (`server/test/kettendienst.ts:194-230`) reicht den Body von `POST /app/transcript` heute nur durch (503-Schalter).
  `RueckwegGewohnheitenUITests` (12) vergleicht die `history`-Ausgabe des Dienstes (Tage, Werte, Notizen, Ziele, `completed`, Sitzungen).
- Ticket-Text zu Punkt 3 verkürzt: Fall „Gewohnheiten verursachen 400“ trägt die Erinnerungen heute schon weiter (AC-18 von #267, Test
  `ClaudeSyncTests` L1021-1032). Offen ist nur „Erinnerung verursacht 400“: dann kommt heute gar nichts an, auch Meditation und Workout nicht.

### Varianten

| Punkt | Variante | App-Dateien / Zeilen | Bewertung |
|---|---|---|---|
| 1 | A: APIs bleiben nicht werfend; einspeisbares Speichern im Singleton, bei Fehler `rollback()` + Logger-Zeile, HealthKit und Reminder-Abbruch nur nach Erfolg | 1 / ~25 | klein, Muster `ClaudeTrackerGateway` |
| 1 | B: APIs werfend, alle Aufrufer ändern | ~12 / ~120+ | sprengt Grenze; Oberfläche hat keinen Fehlerweg, Aufrufer schrieben wieder `try?` |
| 3 | A: gestuft: 400 → ohne Gewohnheiten → 400 → zusätzlich ohne `reminders` | 1 / ~15 | rettet je nach Ursache das Meiste |
| 3 | B: einmal nachsenden, beides weglassen | 1 / ~6 | verschlechtert heutigen Schutz (Erinnerungen fehlen auch, wenn Gewohnheiten schuld waren) |
| 2 | A: `KETTE_GEGENPROBE=rueckweg`: Vorsatz verfälscht Body von `POST /app/transcript` (Tage, Werte, Notizen, Antworten, Ziele, `completed`, Sitzungen; `generatedAt` unverändert), Schreibwerkzeuge echt | 0 | Rot eindeutig dem Rückweg zuzuordnen |
| 2 | B: Ausgabe von `history` verfälschen | 0 | prüft nur das Lesewerkzeug, nicht die Abschrift der App |

### Empfehlung

1A + 3A + 2A in **einem Durchgang**: 2 App-Dateien (`Services/TrackerManager.swift`, `Meditationstimer iOS/Claude/ClaudeSync.swift`),
~40 App-Zeilen; dazu Tests, `server/test/kettendienst.ts`, `Scripts/kettenprobe.sh` (Gegenprobe-Art), `DOCS/vertrag/kettenprobe-tabelle.md`,
Rohprotokoll. Spec-Festlegung zu Punkt 1: kein Fehler in der Oberfläche, nur Protokoll (Status, kein Inhalt) und kein ungespeicherter Zustand
im Kontext, also auch nicht in der nächsten Abschrift.

Alternative, die kippen würde: 1B, falls der PO künftig eine sichtbare Fehlermeldung beim Speichern will (heute gibt es keinen Fehlerweg in
der Oberfläche; Entscheidung „Lieferungen ohne App-Entscheidung“ und Einfachheitsregel PO 13.11.2026 sprechen dagegen). 3B nur, wenn der
Dienst künftig `reminders` getrennt prüfen und den Rest annehmen würde (Teilannahme im Dienst statt Nachsendung in der App).

### Risiken und Folgen

- `rollback()` auf dem geteilten Hauptkontext: alle vier Pfade speichern sofort, ausstehend ist nur die eigene Änderung. Developer liest
  `TrackerRow` (L391, L503), `ChallengeTodayCard` L158 und `AddTrackerSheet` (eigenes `save` nach `createFromPreset`) gegen.
- Nach dritter Stufe sieht Claude bis zur nächsten gültigen Abschrift keine Erinnerungen (Dienst liest Fehlen als leer). Kleiner als der
  heutige Zustand (gar keine neue Abschrift). Ein eigener Kennzeichner wie `shortened` wäre Schemaänderung → nicht in dieser Runde, in der Spec
  als bekannte Grenze vermerken.
- Welche Rückweg-Proben grün bleiben, zeigt erst der Lauf; erwartet: `testAntwortWaehrendStoerungWirdNachgeholt` (prüft 503-Nachholen).
  Grund dann in der Tabelle.
- Nebenwirkungen: keine neuen Berechtigungen, keine AppStorage-Schlüssel, keine Abhängigkeiten, nichts Sichtbares (kein Entwurf nötig).
- Reihenfolge: Spec → rote Tests (Unit Punkt 1 und 3, Dienst-Test `reminderProblem`) → App-Code → Prüfdienst-Gegenprobe → Lauf
  `kettenprobe.sh RueckwegGewohnheitenUITests/` mit `KETTE_GEGENPROBE=rueckweg` und normal, Lauf `KettenprobeErinnerungenUITests/`.
