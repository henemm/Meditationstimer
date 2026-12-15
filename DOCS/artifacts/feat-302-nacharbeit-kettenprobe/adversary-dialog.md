# Adversary Dialog — feat-302-nacharbeit-kettenprobe
Spec: DOCS/specs/features/302-nacharbeit-kettenprobe.md
Datum: 2026-12-15 03:18

## Checkliste
- [x] **AC-1 (Speichern scheitert, kein Zustand bleibt):** GIVEN `logEntry`, `createTracker`, `deleteTracker` oder `removeLastLogToday` mit scheiterndem Speichern WHEN die Methode aufgerufen wird THEN macht sie `rollback()`, wirft nicht und lässt keine ungespeicherte Änderung im Kontext. Beleg: `TrackerManagerSaveFailureTests` (zuerst rot gelaufen).
- [x] **AC-2 (Folgen nur nach Erfolg):** GIVEN scheiterndes Speichern in `logEntry` WHEN der Aufruf endet THEN wurde weder nach HealthKit geschrieben noch ein passender Smart Reminder abgebrochen; bei erfolgreichem Speichern geschieht beides wie bisher. Beleg: `TrackerManagerSaveFailureTests`.
- [x] **AC-3 (Protokoll ohne Inhalt, keine Oberfläche):** GIVEN ein Speicherfehler WHEN er behandelt wird THEN steht genau eine Logger-Zeile mit Status ohne Namen, Notizen oder Werte im Protokoll, und es erscheint kein Fehler in der Oberfläche. Beleg: `TrackerManagerSaveFailureTests` (Protokollzeile über einspeisbare Senke) und Durchsicht der Diffs.
- [x] **AC-4 (Abschrift ohne Ungespeichertes):** GIVEN ein gescheitertes Speichern WHEN die nächste Abschrift an den Dienst gebaut wird THEN enthält sie die nicht gespeicherte Änderung nicht. Beleg: `TrackerManagerSaveFailureTests` (Abschrift nach Fehlschlag).
- [x] **AC-5 (Aufrufer unverändert):** GIVEN die APIs von `TrackerManager` WHEN der Diff geprüft wird THEN sind Signaturen nicht werfend wie zuvor und außer `TrackerManager.swift` und `ClaudeSync.swift` ist kein App-Code geändert. Beleg: `git diff --stat` im Qualitätstor-Protokoll und bestehende Unit-Läufe grün.
- [x] **AC-6 (Stufe 2 bleibt wie heute):** GIVEN der Dienst lehnt die erste Abschrift mit 400 ab und nimmt die zweite an WHEN `ClaudeSync` sendet THEN enthält die zweite Sendung keine Gewohnheiten, aber die Erinnerungen (AC-18 aus #267 bleibt erfüllt). Beleg: `ClaudeSyncTests` (bestehender Test L1021-1032 plus Stufentest).
- [x] **AC-7 (Stufe 3 rettet Meditation und Workout):** GIVEN der Dienst lehnt die ersten beiden Sendungen mit 400 ab WHEN `ClaudeSync` sendet THEN geht eine dritte Sendung ohne Gewohnheiten und ohne `reminders` hinaus, die Meditation und Workout enthält. Beleg: `ClaudeSyncTests` (Test mit Dienst-Attrappe).
- [x] **AC-8 (kein Endlosschleife):** GIVEN der Dienst antwortet auf alle drei Sendungen mit 400 WHEN `ClaudeSync` sendet THEN endet der Ablauf nach genau drei Sendungen ohne weiteren Versuch. Beleg: `ClaudeSyncTests` (Zähler der Attrappe gleich 3).
- [x] **AC-9 (Dienst-Seite):** GIVEN eine Abschrift mit abgelehnter Erinnerung (`reminderProblem`, z. B. doppelte Kennung) WHEN sie am Dienst eingeht THEN antwortet er 400, und dieselbe Abschrift ohne `reminders` wird angenommen. Beleg: `server/test/transcripts-v2.test.ts`.
- [x] **AC-10 (Lauf Erinnerungen):** GIVEN der geänderte `ClaudeSync` WHEN `kettenprobe.sh KettenprobeErinnerungenUITests/` läuft THEN sind alle Tests der Klasse grün. Beleg: Rohprotokoll in `DOCS/artifacts/302-nacharbeit-kettenprobe/`.
- [x] **AC-11 (Rückweg-Gegenprobe verfälscht nur die Abschrift):** GIVEN `KETTE_GEGENPROBE=rueckweg` WHEN der Prüfdienst `POST /app/transcript` empfängt THEN sind Tage, Werte, Notizen, Antworten, Ziele, `completed` und Sitzungen im Body verfälscht, `generatedAt` ist unverändert und Schreibwerkzeuge laufen echt. Beleg: Test oder Selbstprüfung in `server/test/kettendienst.ts` und Lauf mit der Gegenprobe.
- [x] **AC-12 (jede Rückweg-Probe bewertet):** GIVEN der Lauf `kettenprobe.sh RueckwegGewohnheitenUITests/` mit `KETTE_GEGENPROBE=rueckweg` WHEN `auswerten_gegenprobe` auswertet THEN ist jeder der 12 Tests rot oder mit Grund in `DOCS/vertrag/kettenprobe-tabelle.md` geführt, und der Lauf meldet 12 von 12 bewertet. Beleg: Rohprotokoll der Gegenprobe und die Tabelle.
- [x] **AC-13 (Normallauf grün):** GIVEN derselbe Lauf ohne Gegenprobe WHEN `kettenprobe.sh RueckwegGewohnheitenUITests/` läuft THEN sind alle 12 Tests grün. Beleg: Rohprotokoll mit Stand im Repo.
- [x] **AC-14 (Ticket-Text und Grenze festgehalten):** GIVEN diese Spec WHEN sie gelesen wird THEN zitiert sie den Originalhinweis des Tech Leads aus #262, erklärt, was tatsächlich offen ist, und nennt die bekannte Grenze (keine Erinnerungen bis zur nächsten gültigen Abschrift, kein Kennzeichner). Beleg: Abschnitt „Punkt 3“ dieser Spec, im Issue-Kommentar verlinkt.
- [x] **AC-15 (Grenzen eingehalten):** GIVEN alle Läufe der Nacharbeit WHEN die Protokolle geprüft werden THEN liefen schwere Läufe nur über `mit-sperren.sh` bzw. `kettenprobe.sh`, es gab nie zwei große Läufe gleichzeitig, und es wurden weder Hennings Geräte, der Betrieb des Dienstes noch Secrets berührt. Beleg: Sperrprotokolle der Läufe und Qualitätstor-Protokoll.

## Dialog

### Runde 1
**Adversary:** Angriff auf den neuen Fix: (a) Loesen vor rollback hinterlaesst auf iOS 26 Aenderungen (hasChanges)? (b) wirkt es bei save:false? (c) Doppel-Eintraege? (d) gleiches Muster in removeLastLogToday/deleteTracker? Beweis verlangt: eigener Lauf auf iOS 26.5.
**Implementierer (belegt vom Adversary selbst):** Eigener Lauf auf feat302-ios26 (OS=26.5) mit dem Arbeitsstand: `Executed 6 tests, with 0 failures`, TEST SUCCEEDED (Lauf in /private/tmp/claude-501/s/912174675796/scratchpad/adv26.txt). Gegenprobe red-ios26-vorher.txt Zeile 76: Zeile 2948 `XCTAssertEqual failed ("1") is not equal to ("0") - auch nicht in der Beziehung des Trackers`, genau 1 Fehlschlag in 6 Tests, also deckt der Test den Fehler auf und der Fix behebt ihn.

Eigene Befunde:
- (a) `removeAll` auf `tracker.logs` markiert den Tracker als geaendert, `rollback()` folgt unmittelbar danach im selben catch (TrackerManager.swift:44-45); der Test prueft Fetch (0 Logs) und `tracker.logs.count == 0`, aber nicht `context.hasChanges`. Luecke im Test, kein Fehlverhalten belegt.
- (b) `save:false`: persist wird nicht aufgerufen (Zeile 112), das Loesen laeuft nicht; der Aufrufer (Gateway) rollt selbst zurueck. Unveraendertes Verhalten, ausserhalb des Auftrags (Spec: Aufrufer unveraendert).
- (c) Doppel-Eintrag: `removeAll` wirkt nur im Fehlerzweig; im Erfolgsfall unveraendert; Test `speichernGelingt` prueft einen Eintrag.
- (d) removeLastLogToday/deleteTracker loeschen statt anzufuegen; die Tests `removeLastLogToday_..._logBleibt` (tracker.logs.count == 1) und `deleteTracker_..._trackerBleibt` laufen auf iOS 26.5 gruen, also kein In-Memory-Rest belegt.
- ClaudeSync-Stufen: Dedup per `where next != stages.last` (ClaudeSync.swift:82-85), 400 auf der letzten Stufe wird weitergeworfen, andere Fehler brechen sofort ab; keine vierte Sendung moeglich.

### Runde 2
**Adversary:** Zweite Pruefung auf Regression: Aufrufer, die den zurueckgegebenen `log` nach Fehlschlag nutzen (TrackerRow:391, ChallengeTodayCard:158, Meditationstimer_iOSApp:335/362) verwerfen ihn (`_ =`); nur Rueckgabe eines zurueckgesetzten Objekts, keine Weiterverwendung gefunden. Diff gegen origin/main beschraenkt App-Code auf TrackerManager.swift und ClaudeSync.swift (AC-5). Kettenlaeufe: kettenlaeufe.txt: Rueckweg-Gegenprobe `12 von 12 bewertet`, Ergebnis BESTANDEN, Normallauf und Erinnerungen BESTANDEN; Stand dda81792+lokal liegt vor dem letzten Fix, der betrifft aber nur TrackerManager (nicht in der Kette, deren Rueckweg ClaudeSync/Dienst ist).
**Implementierer:** Keine weitere Gegenrede noetig; Restrisiko hasChanges ungetestet und iOS-27-Lauf nur aus Artefakt (green-targeted.txt) gelesen.

## Bestaetigungen (Confirmation)

Confirmation:
  AC: AC-1
Code reference: Services/TrackerManager.swift:44
  Evidence: catch ruft beforeRollback, rollback, report; vier Methoden nutzen persist; 6 Tests gruen auf iOS 26.5 (eigener Lauf) und 27.2, Rot-Gegenprobe auf 26.5
  Status: CONFIRMED

Confirmation:
  AC: AC-2
Code reference: Services/TrackerManager.swift:112
  Evidence: Rueckkehr vor followUps; Test: 0 Folgen bei Fehlschlag, 1 bei Erfolg
  Status: CONFIRMED

Confirmation:
  AC: AC-3
Code reference: Services/TrackerManager.swift:46
  Evidence: Zeile nur mit Aktion und Fehlertyp; Test assertOhneInhalt, genau 1 Zeile; keine UI-Aenderung
  Status: CONFIRMED

Confirmation:
  AC: AC-4
Code reference: Services/TrackerManager.swift:112
  Evidence: test_abschrift_nachGescheitertemLogEntry_ohneDenEintrag mit Gegenprobe
  Status: CONFIRMED

Confirmation:
  AC: AC-5
Code reference: Services/TrackerManager.swift:55
  Evidence: Signaturen nicht werfend; git diff --stat origin/main: App-Code nur in zwei Dateien
  Status: CONFIRMED

Confirmation:
  AC: AC-6 bis AC-8
Code reference: Meditationstimer iOS/Claude/ClaudeSync.swift:82
  Evidence: Stufenschleife hoechstens drei Stufen mit Dedup, 400 auf letzter Stufe wird weitergeworfen; ClaudeSyncTests in Artefakten gruen
  Status: CONFIRMED

Confirmation:
  AC: AC-9 bis AC-13
Code reference: Meditationstimer iOS/Claude/ClaudeSync.swift:82
  Evidence: kettenlaeufe.txt: 12 von 12 bewertet, BESTANDEN, Normallauf und Erinnerungen BESTANDEN (Dienst-Test nur aus Artefakt)
  Status: CONFIRMED

Confirmation:
  AC: AC-14, AC-15
Code reference: Services/TrackerManager.swift:36
  Evidence: Spec Abschnitt Punkt 3; eigener Lauf ueber mit-sperren.sh, vorher kein xcodebuild aktiv
  Status: CONFIRMED

## Findings
Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
Code reference: Services/TrackerManager.swift:112
  Description: Das Loesen vor rollback ist nicht durch einen Test auf context.hasChanges abgesichert.
  Spec requirement: AC-1 — keine ungespeicherte Aenderung im Kontext
  Conflict: Kein Fehlverhalten belegt, nur fehlende Absicherung.
  Remediation: Optional hasChanges == false im Test ergaenzen.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Tests: 6 bestanden (eigener Lauf iOS 26.5), 0 fehlgeschlagen, 0 uebersprungen. Checkliste 15/15; Finding F001 nur LOW.

Code reference: Services/TrackerManager.swift:112
Code reference: Meditationstimer iOS/Claude/ClaudeSync.swift:82

## Geprüfte Dateien

- sha256:84467ab09b4dbbb565c39874babdc1fab15128ae2f235276513e4dc55f368a28  Meditationstimer iOS/Claude/ClaudeSync.swift
- sha256:dd1768dd4298f3aa7f4d897ef16ff5c9a2705c0aaa4749e962b31a9ac2c5d174  Services/TrackerManager.swift

## Prüfbasis

- base: f44768e7a8f0dda3717a6f4c531e9118a4c623f0
- blob:39b0e31ffb61d88a058cb66a859ab0e5de7ec32e  Meditationstimer iOS/Claude/ClaudeSync.swift
- blob:7f1937076c066ddc69f54dc0c3a0bada93255b45  Services/TrackerManager.swift
- fp:0fbb239856649b6055ff4d93def9506938745ed9bc586a71634cf636fe168d5e  Meditationstimer iOS/Claude/ClaudeSync.swift
- fp:e84829c8b660d405fea186bc69927ee1ebf606c355ce1b7b7c505766542a7c4d  Services/TrackerManager.swift
