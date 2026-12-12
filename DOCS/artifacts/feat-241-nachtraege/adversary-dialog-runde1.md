# Adversary Dialog — feat-241-nachtraege
Spec: DOCS/specs/fast/feat-241-nachtraege.md
Datum: 2026-12-12 08:06

## Checkliste
- [ ] **AC-1 (Stand-Zeile):** GIVEN ein lokaler Lauf über `Scripts/probe-auftraege.sh` THEN beginnt das Protokoll mit einer Zeile „Stand“: Code-SHA von `HEAD` (mit Vermerk „ungesicherte Änderungen“, wenn der Arbeitsstand abweicht), Code-Stand von `server/` und Fingerabdruck der Beschreibung; `DOCS/probe/protokoll-lokal.md` ist neu auf diesem Stand erzeugt.
- [ ] **AC-2 (Fingerabdruck gleich gerechnet):** GIVEN die lokale Beschreibung und dieselbe Beschreibung als JSON-Datei (Form wie `tools/list` + `instructions`) THEN liefert `fingerabdruck.ts` für beide denselben Wert; eine geänderte Beschreibung (ein Zeichen in einer `description`) ergibt einen anderen; die Reihenfolge der Werkzeuge ändert ihn nicht.
- [ ] **AC-3 (Eckzahlen):** GIVEN die Aufrufe eines Satzes THEN meldet `inhaltPruefen` einen Befund, wenn eine Eckzahl fehlt oder abweicht: Wim Hof 3 Runden, Wandengel 40 s und 3 Sätze, Skala 1 bis 5, Wochenrhythmus 3 bzw. 2, Uhrzeiten 06:30 (werktags Mo–Fr), 18:00 (Mo und Do), 07:30 (täglich), Änderung auf 07:00, Budget genau 3 angenommen und 1 abgelehnt, Stufenplan 1 bis 6 Stufen.
- [ ] **AC-4 (Gegenproben):** GIVEN ein Selbsttest unter `server/test/probe/` mit festen, richtigen Aufrufen je Lieferart THEN ist jeder ohne Befund; GIVEN je eine Verfälschung (falsches Werkzeug, falsche Antwortart, falsches Ziel der Erinnerung, Rücknahme eines fremden Bausteins, falsche Eckzahl) THEN meldet `inhaltPruefen` genau dafür einen Befund. Der Selbsttest läuft in `npm test` ohne Netz und ohne Modell.
- [ ] **AC-5 (Geräteplan Handgriffe):** GIVEN `DOCS/probe/geraetelauf.md` THEN nennt er die Handgriffe Hennings als nummerierte Liste (höchstens acht), die Gesamtdauer in Minuten und messbare Kriterien: Mitteilung zur Uhrzeit ± 1 Minute, Sperrbildschirm zeigt Abschnitt und Restzeit, Glocke am Anfang und Schlussgong hörbar; als ersten Schritt des Laufs den Vergleich des Fingerabdrucks im Betrieb mit dem Protokoll, bei Abweichung Abbruch.
- [ ] **AC-6 (Vorbedingungen prüfbar):** GIVEN `Scripts/probe-vorbedingungen.sh` THEN prüft es ohne Gerät und ohne Hennings Konto: Archiv für das Gerät auf dem Stand mit D4 baubar und signierbar (oder klare Meldung „Apple-Konto in Xcode fehlt“), Dienst im Betrieb erreichbar (nur `GET /health`, Statuscode), und der Geräteplan beschreibt die Anmeldung an der Verbindung. Ergebnis als Abschnitt „Vorbedingungen“ in `DOCS/probe/geraetelauf.md`.
- [ ] **AC-7 (ohne „bereits bestätigt“):** GIVEN die Aufforderung an den Teilagenten THEN enthält sie den Satz „bereits bestätigt“ nicht; GIVEN der Teilagent fragt zurück THEN zählt die Probe einen Zug „Rückfrage“, antwortet mit Bestätigung, führt weiter und vermerkt das im Protokoll; ein Satz mit Rückfrage und danach richtigem Aufruf gilt als „wie erwartet“.
- [ ] **AC-8 (Prüfung grün):** `Tests/release/test-241-probe.sh` prüft AC-1, AC-5, AC-6 (Abschnitte vorhanden) und AC-7 (Satz fehlt, Rückfrage-Pfad vorhanden) statisch und ist grün, ebenso `npm test` im Ordner `server/` mit dem Selbsttest aus AC-4.

## Dialog

### Runde 1
**Adversary:** Statisch gelesen und gelaufen (Selbsttests über test-local.sh, Release-Prüfung). Angriffe auf inhaltPruefen, Fingerabdruck, Rückfrage-Pfad, Stand-Zeile, Vorbedingungs-Skript.
Ergebnisse: `node --test probe-inhalt + probe-fingerabdruck`: 37 bestanden, 0 fehlgeschlagen. `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh`: 66 OK, 0 FAIL, "Executed 66 tests, with 0 failures". Voller Lauf `server` (test-local.sh, node --test 'test/*.test.ts'): 1546 bestanden, 0 fehlgeschlagen, 0 übersprungen. (`qa_gate.py --run` wurde von der Rechteprüfung der Sitzung abgelehnt; die Läufe stehen hier stattdessen.)

Confirmation:
  AC: AC-1
  Code reference: server/test/probe/auftraege.ts:224
  Evidence: Kopf schreibt "- Stand: Code <SHA>, server/ <SHA>, Fingerabdruck <sha256>" als erste Zeile nach dem Titel; der lokal neu gerechnete Fingerabdruck (68147a63...5c55, eigener Lauf über connect/listTools) ist gleich dem in DOCS/probe/protokoll-lokal.md:3; "(ungesicherte Änderungen)" erscheint, weil der Arbeitsstand abweicht.
  Status: CONFIRMED
Code reference: Scripts/probe-auftraege.sh:81
Code reference: DOCS/probe/protokoll-lokal.md:3
Code reference: DOCS/probe/protokoll-vorlage.md:10

Confirmation:
  AC: AC-2
  Code reference: server/test/probe/fingerabdruck.ts:26
  Evidence: sha256 über kanonisches JSON, Werkzeuge nach Name sortiert, Schlüssel sortiert; Selbsttest probe-fingerabdruck.test.ts: lokal gleich Datei, ein Zeichen in description anders, INSTRUCTIONS anders, Reihenfolge von Werkzeugen und Schlüsseln egal (alle bestanden).
  Status: CONFIRMED

Confirmation:
  AC: AC-3
  Code reference: server/test/probe/inhalt.ts:115
  Evidence: alle Eckzahlen (Wim Hof 3, Wandengel 40 s und 3 Sätze, Skala 1-5, Rhythmus 3/2, 06:30 Mo-Fr, 18:00 Mo/Do, 07:30 täglich, 07:00, Budget 3/1, Stufen 1-6) werden geprüft; 18 Verfälschungen im Selbsttest ergeben je genau einen Befund. Einschränkung siehe F001.
  Status: CONFIRMED

Confirmation:
  AC: AC-4
  Code reference: server/test/probe-inhalt.test.ts:72
  Evidence: 14 richtige Fälle ohne Befund, 28 Verfälschungen mit genau einem Befund; Test läuft ohne Netz und Modell, in `npm test` enthalten (1546 bestanden).
  Status: CONFIRMED

Confirmation:
  AC: AC-5
  Code reference: DOCS/probe/geraetelauf.md:67
  Evidence: Abschnitt Handgriffe mit 8 nummerierten Punkten, Gesamtdauer 35 Minuten, Abschnitt Kriterien (± 1 Minute, Sperrbildschirm Abschnitt und Restzeit, Glocke und Schlussgong), Schritt 1 des Laufs ist der Fingerabdruck-Vergleich mit Abbruch bei Abweichung.
  Status: CONFIRMED

Confirmation:
  AC: AC-6
  Code reference: Scripts/probe-vorbedingungen.sh:92
  Evidence: gegen den Betrieb nur `curl -s ... GET /health` (Statuscode); xcodebuild archive ohne -allowProvisioningUpdates, danach codesign --verify, keine Installation (Zeile 66-83); Sperren heavy dann loose per mkdir, Teilbelegung wird sofort freigegeben, Freigabe per trap EXIT (Zeile 32-60) auch bei exit 2/INT/TERM; Funktionen höchstens 28 Zeilen; Abschnitt "## Vorbedingungen" steht in DOCS/probe/geraetelauf.md:25. Das Skript selbst wurde auftragsgemäß nicht ausgeführt.
  Status: CONFIRMED

Confirmation:
  AC: AC-7
  Code reference: server/test/probe/inhalt.ts:193
  Evidence: "bereits bestätigt" steht nur noch als Prüfmuster in Tests/release/test-241-probe.sh:372, nicht in auftraege.ts; Rückfrage ({"rueckfrage"} oder Text ohne Klammern) liefert Zug "Rückfrage", Antwort BESTAETIGUNG, Vermerk je Satz (14 von 14 im Protokoll). Einschränkung siehe F002.
  Status: CONFIRMED

Confirmation:
  AC: AC-8
  Code reference: Tests/release/test-241-probe.sh:372
  Evidence: Release-Prüfung 66 OK, 0 FAIL; server-Suite 1546 bestanden, 0 fehlgeschlagen, 0 übersprungen.
  Status: CONFIRMED

Finding:
  ID: F001
  Severity: MEDIUM
  Category: edge_case
  Code reference: server/test/probe/inhalt.ts:115
  Description: pruef() lässt einen Eckzahl-Befund nur entfallen, wenn irgendein Wert passt (werte.some(ok)). Reproduziert mit eigenem Lauf: zwei breath_create (rounds 3 und rounds 9) für meditation-atem, zwei scale-Karten (1-5 und 0-10) für karte-scale und zwei Erinnerungen (06:30 und 22:00) für erinnerung-meditation ergeben je `[]` (kein Befund).
  Spec requirement: AC-3 — Befund, wenn eine Eckzahl abweicht
  Conflict: Eine zusätzliche, falsch gebaute Lieferung neben einer richtigen bleibt unbemerkt.
  Remediation: je Lieferart alle zugehörigen Aufrufe prüfen (every statt some) oder zusätzliche Aufrufe gleicher Art als Befund melden.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: server/test/probe/inhalt.ts:202
  Description: Eine Rückfrage als Text, der "[" oder "{" enthält (z. B. "Soll ich [Meditation] liefern?"), wird nicht als Rückfrage erkannt, sondern ist "unlesbar" (reproduziert); nur reiner Text ohne Klammern oder ein {"rueckfrage"}-Objekt zählt.
  Spec requirement: AC-7 — Text ohne JSON-Array gilt als Rückfrage
  Conflict: Text mit einer Klammer, aber ohne JSON-Array, wird als Fehler gewertet.
  Remediation: bei nicht parsbarem Array-Ausschnitt auf Rückfrage mit dem Text zurückfallen.

Finding:
  ID: F003
  Severity: MEDIUM
  Category: spec_violation
  Code reference: DOCS/probe/protokoll-lokal.md:673
  Description: Das neu erzeugte Protokoll meldet 5 von 14 Sätzen als Abweichung (Satz 4, 5, 11, 13, 14; Abschluss Zeile 673-686): Teilagent baut zu Karte zusätzlich reminder_create (4, 5), danach Budget und Ziel verschoben (11, 13, 14); in Satz 13 fragt der Teilagent dreimal zurück, die Probe antwortet auf eine A/B-Frage "Ja, so liefern." und gibt nach FRAGEN=2 auf (server/test/probe/auftraege.ts:88), Satz 14 nimmt zusätzlich die Erinnerung zurück und wird als fremder Baustein gemeldet.
  Spec requirement: DoD und Eingangsprüfung 2 im Geräteplan — jeder Satz mit Aufruf und erwartetem Ergebnis, Budget-Satz als erwartete Ablehnung; AC-1 verlangt nur die Stand-Zeile
  Conflict: Das Protokoll ist ehrlich, belegt aber den Zustand "Eingangsprüfung 2 erfüllt" nicht; ob das als erledigt gilt oder ein Befund für den Tech Lead bleibt, ist offen. Die stumme Bestätigung "Ja, so liefern." auf eine Entscheidungsfrage (A oder B) ist eine Folge von Entscheidung 4 der Spec.
  Remediation: Haupt-Sitzung entscheidet und vermerkt die 5 Abweichungen im Issue; ggf. Satzformulierung oder Prüfregel (Begleit-Erinnerung zur Karte) anpassen.

Finding:
  ID: F004
  Severity: LOW
  Category: edge_case
  Code reference: DOCS/probe/geraetelauf.md:25
  Description: Abschnitt Vorbedingungen nennt "Code 055aad25..." ohne den Vermerk ungesicherter Änderungen, obwohl der Lauf auf dem veränderten Arbeitsstand lief; das Skript (Scripts/probe-vorbedingungen.sh:104) nimmt nur git rev-parse HEAD. Zudem trifft `pgrep -f xcodebuild` (Zeile 51) auch einen fremden Prozess, dessen Kommandozeile nur "xcodebuild" enthält.
  Spec requirement: AC-6
  Conflict: Stand der Vorbedingungen weniger genau als die Stand-Zeile des Protokolls; kein Bruch der Grenzen.
  Remediation: dieselbe stand()-Logik verwenden.

**Implementierer:** (nicht beteiligt)

### Runde 2
**Adversary:** Zweiter Durchgang gegen die Grenzen: App-Code unverändert (git diff --stat zeigt nur DOCS/, Scripts/, Tests/release/, server/test/); keine Datei mit -allowProvisioningUpdates (nur in Kommentaren); Funktionslängen höchstens 36 Zeilen; Sperrreihenfolge heavy dann loose wie in probe-auftraege.sh:58-60, kein Verklemmen; `/health` per GET ohne weitere Anfrage; Fingerabdruck deterministisch (Schlüssel, Reihenfolge, undefined) und im lokalen Lauf gleich dem Protokollwert. Keine weiteren Befunde über F001-F004 hinaus.
Code reference: server/test/probe/fingerabdruck.ts:17
Code reference: server/test/probe/auftraege.ts:224
Code reference: Scripts/probe-auftraege.sh:95
Code reference: Scripts/probe-vorbedingungen.sh:32
Code reference: Tests/release/test-241-probe.sh:372
Code reference: server/test/probe-inhalt.test.ts:72
Code reference: server/test/probe-fingerabdruck.test.ts:26
Code reference: DOCS/probe/geraetelauf.md:67
**Implementierer:** (nicht beteiligt)

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**AMBIGUOUS**

F003 (5 von 14 Sätzen im neuen Protokoll als Abweichung) braucht eine Entscheidung; F001 (MEDIUM), F002 und F004 (LOW) sind Härtungen. Alle AC-1 bis AC-8 belegt; Tests: 1546 bestanden, 0 fehlgeschlagen, 0 übersprungen; Release-Prüfung 66 OK.

## Geprüfte Dateien

- sha256:90293f7659cfe0d538f4087d00cdfc7e656e76e4e20440200fe27afe0dbd5242  DOCS/probe/geraetelauf.md
- sha256:b33e8e1fca02b630c4d85262b1f74ebe1aade4251856e5ad7dd075e715cba4e6  DOCS/probe/protokoll-lokal.md
- sha256:50632a8db200f113c133ce3a4aa15bf8f8fdb0ef8fe3be9f7bf8872ce4aa018f  DOCS/probe/protokoll-vorlage.md
- sha256:db0c7a49922753d81fbba8c88a981b1b0d25d4256c466aea059dee2572968ace  Scripts/probe-auftraege.sh
- sha256:3861946940a05f1e3ad900b9cc6e1cfaf726637c472c74c0d73b657f8e522465  Scripts/probe-vorbedingungen.sh
- sha256:9c7a1fba2fe14f1a9c097ff535fb6de0c19ad64999e8281ec7884c21d4133407  Tests/release/test-241-probe.sh
- sha256:b3afdc2406469af5d2d4cd8a158bbdd3fe8312c46283b0ad4971a0e0db5a954d  server/test/probe-fingerabdruck.test.ts
- sha256:b468e099e2e026d75157decd5d046d90dff49a0593c79da6d6d5677d45fd5b0c  server/test/probe-inhalt.test.ts
- sha256:e3335b0eecfe6255de0f923e5cf40cbabc4c073c60db8a58fcc401097b97f3cf  server/test/probe/auftraege.ts
- sha256:9362939d43f4e6922264ef665969de49212d06b88158b998dcff500e15b418fc  server/test/probe/fingerabdruck.ts
- sha256:371f20a7249873371818c5806ada6f74e181c29b073a5f860a3bdf7bbd1f2128  server/test/probe/inhalt.ts

## Prüfbasis

- base: 5839d47267be3f5dfca67e95067a66bb9957c297
- blob:2f84cf6aee6ca6de3ea7bbdc19a0e2ceca1b3e89  DOCS/probe/geraetelauf.md
- blob:bd1bf61f385f89198a0b891662739d7a39d17dac  DOCS/probe/protokoll-lokal.md
- blob:1679879cb428247959f6790f15658d2b3615d6e3  DOCS/probe/protokoll-vorlage.md
- blob:73a34905741fada31fa002b9005e77f691bbbb6d  Scripts/probe-auftraege.sh
- blob:f004639e27e0e4712bca858a49b7c82a01fc5957  Scripts/probe-vorbedingungen.sh
- blob:47e685e847571cf5695a8df6d7df109d90e8342d  Tests/release/test-241-probe.sh
- blob:ae5e83d51b119caa340bd5317f9d0d5ad722b9a1  server/test/probe-fingerabdruck.test.ts
- blob:a7da40007dfb2ce81749a93ae8d1c93dd73b7e4c  server/test/probe-inhalt.test.ts
- blob:b21ac9dee2512214c21efa5742748a6f72e158fd  server/test/probe/auftraege.ts
- blob:7182ee651965de08941d16195ef85da61e899647  server/test/probe/fingerabdruck.ts
- blob:263aa48ef87f528fd58fe5f69eaaef7b6d451aa2  server/test/probe/inhalt.ts
- fp:68a968d62ac0e07ce5c8efc71f684537d0052a948edb3499333e97fc58174f58  DOCS/probe/geraetelauf.md
- fp:46efc35d3f0eb21e29411026c82f5f1bbad3fccbfb317ffad43460f9a222f557  DOCS/probe/protokoll-lokal.md
- fp:096b1163a08ff17ce6a3f6c38da1f51b209aefd9861f5b80d2af3889363e6a15  DOCS/probe/protokoll-vorlage.md
- fp:9ee185156008f22318020a0329eecbbd268bf933e604a1573cddf0a70ec02a53  Scripts/probe-auftraege.sh
- fp:af79088695e382f4eb17411bf6f798c9c432a5ab677bb4ee3bd4482e0a525aad  Scripts/probe-vorbedingungen.sh
- fp:54399262f9a332e1e3e53eec6aa8081c4e058818844a5f23567e39074014b4c2  Tests/release/test-241-probe.sh
- fp:ccd2a6aee0ced77e2131572182bb96f9cae414c99d729cba7dcc347207971012  server/test/probe-fingerabdruck.test.ts
- fp:523837871f87c316728ba7b7501685fbeb88c4c97b47c9ff7a243445f55b2cc9  server/test/probe-inhalt.test.ts
- fp:d23a19e47f676ef123c25ac693eeaf1cce6ace6c421c7be32fd755f702782f20  server/test/probe/auftraege.ts
- fp:561f12a00498c3380d323754370a862a56c37cdca3daebab65f88f07256d411c  server/test/probe/fingerabdruck.ts
- fp:f386f3f066abacc2685c963fd6923bda8a633d23d9d674ae8e4332ef551ba973  server/test/probe/inhalt.ts
