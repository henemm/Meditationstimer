---
entity_id: feat-229-runde8-nachtrag
type: feature
created: 2026-12-14
updated: 2026-12-14
status: draft
workflow: feat-229-runde8-nachtrag
issue: 229
---

# Mini-Spec: #229 Runde 8 – Nachtrag (vier Nachträge der Gegenprüfung D14)

Von Claude lieferbar: ja. Diese Runde baut keine neue Fähigkeit und ändert keinen App-Code (0 Zeilen); sichtbar ändert sich
nichts. Sie erledigt genau die vier Nachträge der Gegenprüfung des Tech Lead (Kommentar an #229 vom 2026-12-14, 17:33 UTC,
„BESTANDEN MIT NACHTRÄGEN“); #229 bleibt bis zur Erledigung offen.

Ziel vor Ticket: Runde 8 (PR #314, main `9e526695`) lieferte `DOCS/abschluss/229-gesamtabschluss.md`,
`Tests/release/test-229-8-abschluss.sh` und Protokolle unter `DOCS/artifacts/feat-229-runde8-gesamtabschluss/`. Es fehlt,
dass die Endprotokolle den Endstand ehrlich tragen, das Qualitätstor grün endet, die Meditations-UI nach #308/#311
(Startgong in `AtemView.swift`) neu belegt ist und keine Tabellenzeile sich selbst widerspricht.

## Problem

1. **Endprotokolle:** `test-run-output.txt` beginnt mit „Command line invocation:“ statt der Stand-Zeile (Commit 28605a00
   überschrieb sie; `qa_gate.py` schreibt die Datei roh), zeigt 1421 statt der genannten 1422 Tests; `build-for-testing.txt`
   fehlt (nur `zwischen/`). `bash Tests/release/test-229-8-abschluss.sh` ist am Hauptstand rot (254 Prüfungen, Fehler
   „AC-14c: test-run-output.txt Zeile 1 mit Stand“).
2. **Qualitätstor:** `qa-gate-console.txt` (Stand e1be1d27) endet mit „CHECKLIST FAILED“ (14 Checklisten-Punkte offen, Exit 1),
   obwohl die Unit-Suite grün war; das Dokument erwähnt es nicht.
3. **Meditations-UI nach #311:** Nur `AtemSectionsUITests` (13/13) und `KetteMeditationKlangUITests` (9/9) liefen am Endstand
   neu; `AtemKreisUITests`, `AtemLieferungUITests`, `KetteMeditationAblaufUITests`, `MeditationLieferungUITests`,
   `MeditationSatzUITests`, `MeditationSperrbildschirmUITests`, alle `LiveActivity*UITests` und `KettenprobeMeditationUITests`
   stammen von davor.
4. **Doppelstand:** AC-25, AC-37, AC-44 und Erinnerung/D14 tragen „erfüllt“ und zugleich „Beleg fehlt“ (Zeilen 41, 53, 60, 137).

## Lösung

- **Zu 1:** Endprotokolle am Endstand neu erzeugen; die Stand-Zeile (Commit, Zeit, sauberer Arbeitsbaum) wird erst nach dem
  Lauf des Qualitätstors vorangestellt. Testzahl im Dokument = Zahl im Protokoll. `build-for-testing.txt` liegt mit
  Stand-Zeile im Ordner, oder das Dokument nennt den Grund des Entfalls und das Prüfskript verlangt es dann nicht.
- **Zu 2:** Ursache der 14 offenen Punkte in der Checkliste des Qualitätstors (`qa_gate.py`, Plugin agent-os-openspec)
  ermitteln, Tor am Endstand erneut fahren, bis die Konsole ohne „CHECKLIST FAILED“ mit Exit 0 endet; das Dokument nennt den
  alten Fehlschlag, die Ursache und den neuen Lauf.
- **Zu 3:** Alle Meditations-UI-Klassen, die nach #311 nicht liefen (Liste oben plus jede weitere Klasse, die per grep auf
  Atem-/Meditations-Kennungen `AtemView` öffnet), einzeln am Endstand mit `UITEST_NO_RETRY=1` über `Scripts/mit-sperren.sh`
  auf Simulator `feat229-nachtrag`; Protokolle `ui-<Klasse>-endstand.txt` mit Stand-Zeile. `KettenprobeMeditationUITests`
  über `Scripts/kettenprobe.sh KettenprobeMeditationUITests/`. Verworfen: statisch belegen, dass #311 die Klassen nicht
  berührt (schwächer als ein Lauf).
- **Zu 4:** Je Zeile entweder Einzelbeleg nachreichen (Test plus Protokoll, Code-Zeile oder Kommentar-Link) und „Beleg fehlt“
  entfernen, oder Stand `nicht belegt: <Grund>`; Kurzfazit und Zählung („50 von 51“) passen dazu.

## Acceptance Criteria

- **AC-1:** Jedes Endprotokoll unter `DOCS/artifacts/feat-229-runde8-gesamtabschluss/`, auch `test-run-output.txt`, trägt in
  Zeile 1 die Stand-Zeile eines sauberen Arbeitsbaums; `Tests/release/test-229-8-abschluss.sh` ist am Endstand grün.
- **AC-2:** Die Testzahl im Dokument stimmt mit „Executed N tests“ in `test-run-output.txt` überein; `build-for-testing.txt`
  liegt mit Stand-Zeile vor oder das Dokument begründet den Entfall und das Prüfskript verlangt die Datei nicht.
- **AC-3:** `qa-gate-console.txt` enthält kein „CHECKLIST FAILED“ und endet mit Exit 0; das Prüfskript scheitert sonst. Das
  Dokument nennt den früheren Fehlschlag (Stand e1be1d27, 14 Punkte), seine Ursache und den neuen Lauf.
- **AC-4:** Für jede Meditations-UI-Klasse aus Problem 3 und jede weitere AtemView-öffnende Klasse liegt ein Protokoll
  `ui-<Klasse>-endstand.txt` mit Stand-Zeile, ohne Wiederholung, am Stand nach #311; das Prüfskript scheitert, wenn eines fehlt.
- **AC-5:** Abschnitt 5 und die D-Zeilen Meditation im Dokument verweisen auf diese Protokolle; jede rote Klasse hat Ursache
  und Verbleib (Testschuld mit grünem Neulauf der ganzen Klasse, oder Issue mit Nummer).
- **AC-6:** Keine Tabellenzeile des Dokuments trägt „erfüllt“ und „Beleg fehlt“ zugleich; das Prüfskript scheitert sonst und
  kennt den Stand `nicht belegt: <Grund>`. Die Zählung im Kurzfazit stimmt mit den Zeilenständen überein.
- **AC-7:** Rot zuerst, Gegenprobe je Lücke: Die neuen Prüfungen (Checkliste, Doppelstand, Endstand-Protokolle) sind am
  heutigen Hauptstand rot und nach Einarbeitung grün; je eine entfernte Angabe macht das Skript wieder rot.
- **AC-8:** Nachtrags-Kommentar an #229 nennt je Nachtrag Erledigung und Beleg und bittet den Tech Lead um erneute
  Gegenprüfung; PR „Teil von #229“; #229 bleibt offen; Simulator `feat229-nachtrag` ist am Ende gelöscht.

## Scope

- Tests: `Tests/release/test-229-8-abschluss.sh`; ggf. Testschuld in UI-Testdateien (nur bei roter Klasse).
- Doku: `DOCS/abschluss/229-gesamtabschluss.md`; neue Endstand-Dateien unter
  `DOCS/artifacts/feat-229-runde8-gesamtabschluss/`.
- App-Code: keiner (0 Zeilen).

## Test Plan

- Rot zuerst: Prüfskript um Checkliste, Doppelstand und Endstand-Protokolle erweitern; am Hauptstand `9e526695` rot.
- Grün: Protokolle neu erzeugen, Qualitätstor erneut fahren, Meditations-UI-Klassen einzeln, Dokument bereinigen, Skript grün.
- Gegenproben: je Lücke (Stand-Zeile, „CHECKLIST FAILED“, Doppelstand, fehlendes Klassenprotokoll) → Skript rot.

## Definition of Done

- AC-1 bis AC-8 erfüllt, Prüfskript und Qualitätstor grün (Exit 0), Adversary VERIFIED, `/60-validate` PASS.
- Nachtrags-Kommentar gepostet, Tech Lead zur Gegenprüfung gebeten, #229 offen, Simulator `feat229-nachtrag` gelöscht.

## Grenzen

Kein Start von #230 oder anderen Issues; Hennings Geräte tabu; schwere Läufe nur über `Scripts/mit-sperren.sh` (bzw.
`Scripts/kettenprobe.sh`, das die Sperren selbst nimmt); kein Force-Push; kein langer Lauf über Mitternacht; Schließen von
#229 nur auf Bescheid des Tech Lead.
