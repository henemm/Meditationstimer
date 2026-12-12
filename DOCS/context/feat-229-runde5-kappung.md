# Kontext: #229 Runde 5 — Kappung der Erinnerungen (AC-36 bis AC-39) und Poster-Speicher (AC-51)

Workflow `feat-229-runde5-kappung`, Zweig `feat/229-runde5-kappung`, Stand Hauptstand 5839d47 (2026-12-12).
Rundenplan: Memory `project_229-auftrag-tech-lead.md`, Punkt 20 (Runde 5), Punkt 28 (AC-51, #261 ist ausgeliefert).

## Ziel vor Ticket (Bereich, Baustein)

- Bereich: Gewohnheiten/Erinnerungen (Baustein „Erinnerung“ aus S10, #178/#238/#243/#246) sowie Test-Werkzeug (AC-51).
- Die App kann schon: je Erinnerung und Wochentag planen, Leiter bis 52 Wochen, Kappung auf 60 (#246).
- Echter Unterschied dieser Runde: Nachweise schließen (AC-36, AC-38), Doku-Rest (AC-37), ein mögliches
  Zeitrennen zweier Planläufe (AC-39) und Schutz der UI-Läufe vor dem aufgeblähten Poster-Speicher (AC-51).
- Von Claude lieferbar: ja, unverändert; das Lieferformat ändert sich nicht.

## Akzeptanzkriterien (Wortlaut Issue #229)

- AC-36 Vorrangregel: Test belegt „Einmal-Anfrage der Woche 1 liegt vor einer fernen wiederholenden“
  (`SmartReminderEngine.swift:557-569`) oder die Abweichung von „wiederholende vor Leiter-Stufen“ ist in Spec und Vertrag vermerkt.
- AC-37 Spec #243 Z. 129 und 144: „höchstens 60 (Sicherheitsabstand zur Grenze 64)“; „4 Reserve“ nirgends mehr geltend.
- AC-38 Test mit Fake-Center zählt die tatsächlichen `add`-Aufrufe (≤ 60) statt `lastScheduledRequests`.
- AC-39 Zwei schnell aufeinanderfolgende Planläufe mit verschiedener Planung lassen nie mehr als 60 anstehen
  (Fake-Center; falls rot: Läufe serialisieren, `SmartReminderEngine.swift:430-440`).
- AC-51 `run-uitests.sh` und `kettenprobe.sh` prüfen vor jedem Lauf `data/Library/Application Support/PRBPosterExtensionDataStore`
  des Zielgeräts; über 1 GB herunterfahren und `simctl erase`, Zeile im Protokoll; Prüfskript mit Attrappe unter `Tests/release/`;
  Ursache des Anwachsens in einem Satz.

## Betroffene Stellen

- `Meditationstimer iOS/SmartReminderEngine.swift` (611 Z.):
  - `scheduleNotifications()` Z. 402-440: plant synchron, dann `UNUserNotificationCenter.current().getPendingNotificationRequests`
    (asynchron), entfernt veraltete Kennungen, ruft je Anfrage `schedule(_:for:)` → `center.add` (asynchron, Z. 444-459).
    Das Center ist fest verdrahtet, keine Einspeisung → für AC-38/39 nötig: kleine Schnittstelle (getPending, remove, add)
    mit Vorgabe `UNUserNotificationCenter.current()`, Einspeisung per `init` wie `nowProvider`/`contextProvider`.
  - Zeitrennen (AC-39): Lauf 1 und Lauf 2 lesen beide die anstehende Liste, bevor einer `add` aufruft; Lauf 2 entfernt nur, was
    in seiner (alten) Liste stand, Lauf 1 fügt seine 60 hinzu, Lauf 2 seine 60 mit teils anderen Kennungen → bis zu 120 anstehend
    (iOS verwirft über 64 still). Auslöser für schnelle Folgen: `NotificationCenter`-Beobachter (Z. 59), mehrere Aufrufer (Z. 66, 162,
    171, 181, 274, 358).
  - `expandedRequests` Z. 537-555, `cappedRequests` Z. 557-569 (Vorrang: nächste Auslösung ab `now`, bei Gleichstand wiederholend
    vor einmalig, dann Eingabereihenfolge). Folge: Eine Einmal-Anfrage der Woche 1 (heute erledigt, gleicher Wochentag der Folgewoche,
    früher am Tag) kann vor einer wiederholenden Anfrage desselben Wochentags mit späterer Uhrzeit liegen (beide in ~6–7 Tagen).
    Das weicht vom Wortlaut „wiederholende vor Leiter-Stufen“ (#246 AC-1) ab; Spec #246 Z. 93 behauptet „alle wiederholenden vor
    jeder Leiterstufe“, was für Woche-1-Einmal-Anfragen nicht stimmt.
  - `lastScheduledRequests` (Z. 34, 423) ist bisher der Zählpunkt der Tests (AC-38 verlangt Zählung am Center).
- Tests: `LeanHealthTimerTests/ReminderCapTests.swift` (3 Kappungstests, rein), `ReminderLeiterTests.swift` (Leiter, Budget).
- Doku: `DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md` Z. 129 und 144 (noch „mit 4 Reserve höchstens 64“),
  `feature-246-s12d-erinnerung-systemgrenze.md` Z. 26, 93 (Vorrang), `DOCS/vertrag/lieferformat.md` Z. 206 (Kappung, Vorrang).
- AC-51: `Scripts/run-uitests.sh` (218 Z.; Gerät per Name+OS Z. 24-35, `prepare_simulator` Z. 49-70 fährt alle herunter und
  bootet; Notweg Z. 115-128 löscht schon heute per `erase`), `Scripts/kettenprobe.sh` (328 Z.; ruft `run-uitests.sh` je Klasse,
  Ausgabe nach `$ziel/$name-lauf.log` Z. 280, eigenes `simulator_id` Z. 184-187, Video per `simctl io` Z. 217).
  Gemeinsame Bibliothek `Scripts/lib/` (heute `uitest-auswertung.sh`). Vorbild für Prüfskript mit Attrappen:
  `Tests/release/test-229-4-wacklig.sh` (Wegwerf-Kopie, `xcrun`/`xcodebuild` als Attrappen im PATH).

## Messung Poster-Speicher (iMac, 2026-12-12 02:40)

- Gemeinsamer Simulator iPhone 17 Pro iOS 27.2 (3CD83CCF…): 1,5 GB → läge schon über der Schwelle.
- Andere Simulatoren: bis 10,9 GB (Restock-Validate-iMac, Unterordner `61`, 21 779 Dateien).
- Memory `sim-posterboard-absturzschleife`: MacBook 6,7 GB (08.12.) und 7,8 GB (10.12.) nach zwei Tagen; Absturzschleife PosterBoard.

## Risiken und Grenzen

- Eigene UI-Läufe dieser Runde dürfen den gemeinsamen Simulator nicht leeren: mit der neuen Prüfung würde `run-uitests.sh` ihn
  über 1 GB löschen. Für Prüfläufe eigenen Simulator nehmen (Name per Umgebungsvariable überschreibbar machen) und am Ende löschen.
- Rechnerweite Sperren `/tmp/heavy-build.lock`, `/tmp/loose-ends-testlauf.lock` mit Besitzer `feat-229.<pid>`; #267 (w7A) hat Vorrang.
- App-Code-Grenze 250 Zeilen; erwartet: nur `SmartReminderEngine.swift` (Schnittstelle + Serialisierung).
- Nicht anfassen: Dateien laufender Sitzungen #267 (w7A), #241 (w7B).

## Analysis

Stand 2026-12-12, nach drei Suchläufen (Dateien, Specs, Abhängigkeiten) und strategischer Bewertung (Plan/Sonnet).

### Befunde

- `scheduleNotifications()` hat 12 Aufrufer (Views, Engine selbst, Beobachter mit `queue: nil`, also evtl. außerhalb des
  Hauptthreads). Planung synchron, Anwenden (getPending → remove → add) asynchron am fest verdrahteten
  `UNUserNotificationCenter.current()` (Z. 429, 456). Kein Fake-Center vorhanden.
- Zeitrennen (AC-39) ist strukturell möglich: zwei Läufe lesen beide die anstehende Liste, bevor einer `add` ruft → Vereinigung
  beider Planungen (bis 120) steht an, iOS verwirft über 64 still.
- AC-36: Die Vorrangregel (nächste Auslösung, dann wiederholend vor einmalig) lässt eine Einmal-Anfrage der Woche 1 (Folgewoche,
  frühere Uhrzeit) vor einer wiederholenden desselben Wochentags mit späterer Uhrzeit landen. Spec #246 Z. 93 („alle wiederholenden
  vor jeder Leiterstufe“) und #246 AC-1 („wiederholende vor Leiter-Stufen“) stimmen dafür nicht.
- AC-37: Spec #243 Z. 129 und 144 nennen noch „4 Reserve / höchstens 64 mit Reserve“; sonst nirgends geltend.
- AC-51: `run-uitests.sh` Z. 24 und `kettenprobe.sh` Z. 185/268 haben den Gerätenamen fest; nur `uitest-neuer-simulator.sh` kennt
  `UITEST_SIM_NAME`. `kettenprobe.sh` bootet nicht selbst, ruft `run-uitests.sh` je Klasse (Z. 280).
- Ursache des Anwachsens (ein Satz, Beleg Memory sim-posterboard-absturzschleife): Der PosterBoard-Dienst des Simulators legt unter
  `PRBPosterExtensionDataStore` bei jedem Start neue Poster-Beschreibungen ab und räumt sie nie weg, sodass Hunderte Neustarts durch
  UI-Läufe den Ordner in zwei Tagen auf 7,8 GB treiben (nach `erase` 184 MB), bis PosterBoard beim Laden in einer Absturzschleife hängt.

### Varianten AC-39

| Variante | App-Code | Risiko | AC-38 | AC-39 |
|---|---|---|---|---|
| A Protokoll + Serialisierung nur des Anwendens (`running`/`rerunPending` auf Main, Muster `ClaudeSyncTrigger`) | ~70–90 | niedrig | ja | ja, strukturell |
| B wie A, Folgelauf plant komplett neu (asynchron) | ~90–110 | mittel (Tests lesen `lastScheduledRequests` sofort) | ja | ja |
| C Generationsmarke ohne Serialisierung | ~40–50 | mittel (Teilstände, Lücke bleibt) | ja | teilweise |
| D `removeAll` vor `add` | ~20 | hoch (Fenster ohne Erinnerungen, Verdopplung bleibt) | ja | nein |

### Entscheidung (Tech Lead)

1. **Variante A.** Schmale Schnittstelle `ReminderNotificationCenter` (anstehende Kennungen, entfernen, hinzufügen mit Rückmeldung),
   `UNUserNotificationCenter` erfüllt sie, Einspeisung per `init` (Vorgabe `.current()`). Planung bleibt synchron (Test-Vertrag
   `lastScheduledRequests`, `planRunCount` unverändert). Das Anwenden läuft serialisiert auf dem Hauptthread: neuester Plan liegt als
   `latestPlan` bereit; läuft schon ein Anwenden, wird genau ein Folgelauf vorgemerkt, der den dann neuesten Plan nimmt. Ein Lauf endet
   erst, wenn alle `add`-Rückmeldungen da sind (auch bei Fehler). Eigene Funktion `applyPlan`, je Funktion ≤ 50 Zeilen.
2. **AC-36: bestehende Regel bleibt** („nächste Auslösung zuerst, bei Gleichstand wiederholend vor einmalig“). Test belegt den Fall
   „Einmal-Anfrage Woche 1 vor ferner wiederholender“; Abweichung vom Wortlaut in Spec #246 (Z. 26 Anmerkung, Z. 93) und im Vertrag
   (`lieferformat.md` Z. 206) vermerkt. Begründung: nähere Mitteilung ist für den Nutzer wertvoller; kein Verhaltenswechsel.
   Alternative: echte Stufung „alle wiederholenden zuerst“ (kippt, wenn der PO die Wortlaut-Regel ausdrücklich will).
3. **AC-37** reine Doku in Spec #243 Z. 129/144.
4. **AC-38/39** Unit-Tests mit Fake-Center: zählt echte `add`-Aufrufe und den Endbestand; Fake hält die Rückmeldung von
   „anstehende Kennungen“ zurück, ein zweiter Lauf mit anderer Planung kommt dazwischen → nie mehr als 60 anstehend.
5. **AC-51** gemeinsame Funktion `Scripts/lib/poster-speicher.sh`: Größe per `du -sk` des Ordners im Gerät, Schwelle 1 GB
   (`POSTER_GRENZE_KB` überschreibbar), darüber `simctl shutdown` + `simctl erase`, je Lauf eine Protokollzeile (auch „unter Grenze“).
   Aufruf in `run-uitests.sh` vor dem Booten (jeder Lauf), in `kettenprobe.sh` einmal vor der ersten Klasse. `SIMULATOR_NAME` in beiden
   per Umgebung überschreibbar (Vorgabe „iPhone 17 Pro“). Prüfskript `Tests/release/test-229-5-poster.sh` nach Muster
   `test-229-4-wacklig.sh` (Attrappen `xcrun` im PATH, Wegwerf-Geräteordner, groß/klein/fehlend).
6. Eigene UI-/Skriptläufe dieser Runde nur auf eigenem Simulator (`SIMULATOR_NAME=feat229-runde5`), am Ende löschen; gemeinsamen nie.

### Umfang

App-Code: nur `SmartReminderEngine.swift` (~70–90 Zeilen). Tests: neue `ReminderCenterTests.swift` (AC-38/39), Ergänzung
`ReminderCapTests.swift` (AC-36). Skripte: `run-uitests.sh`, `kettenprobe.sh`, neu `Scripts/lib/poster-speicher.sh`,
`Tests/release/test-229-5-poster.sh`. Doku: Spec #243, Spec #246, `lieferformat.md`, `CLAUDE.md` (Abschnitt Simulator/Skripte).
Keine neuen Berechtigungen, keine AppStorage-Schlüssel, kein sichtbarer Text. Von Claude lieferbar: ja, unverändert.

### Reihenfolge

AC-37 Doku → AC-51 Skripte + Prüfskript → AC-38 Schnittstelle + Fake-Tests → AC-39 Serialisierung → AC-36 Test + Vermerk.

### Risiken

- Hängende Rückmeldung des echten Centers ließe `running` stehen → jede Rückmeldung verlässt die Gruppe, auch bei Fehler.
- `erase` nie auf einem Gerät, das nicht über den (überschriebenen) Namen aufgelöst wurde.
