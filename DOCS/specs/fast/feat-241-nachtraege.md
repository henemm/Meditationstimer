---
entity_id: feat-241-nachtraege
type: feature
created: 2026-12-12
updated: 2026-12-12
status: draft
workflow: feat-241-nachtraege
issue: 241
epic: 160
step: S14, Nachträge 1–6 der Gegenprüfung des Tech Leads (D14)
---

# Mini-Spec: Probe im Betrieb, Nachträge 1–6 (#241)

Von Claude lieferbar: ja, unverändert; die Nachträge schärfen nur die Probe (Protokoll, Prüfungen, Geräteplan). Kein App-Code, kein sichtbarer Text, keine neue Oberfläche.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** alle drei und die Erinnerung. **Baustein:** die Lieferkette (Probe im Betrieb, S14).
- **Gibt es schon:** lokaler Lauf der 14 Sätze mit Protokoll (PR #278), Geräteplan `DOCS/probe/geraetelauf.md`.
- **Echter Unterschied:** Das Protokoll sagt nicht, auf welchem Stand es lief; ob der Dienst im Betrieb dieselbe Beschreibung zeigt, ist ungeprüft; die Inhaltsprüfung erkennt falsche Zahlen nicht und ist selbst ungetestet; der Geräteplan nennt keine messbaren Kriterien; die Aufforderung an den Teilagenten nimmt die Rückfrage vorweg.

## Grundlage

`DOCS/context/feat-241-nachtraege.md`, Issue-Kommentar „Gegenprüfung Tech Lead (D14)“ vom 12.12.2026.

## Entscheidungen

1. **Dienst-Version = Code-Stand von `server/`** (`git log -1 --format=%H -- server/`) plus Fingerabdruck der Beschreibung (Nachtrag 2). `server/package.json` hat keine Version, `/health` meldet nur „läuft“; der Fingerabdruck ist der eigentliche Vergleich mit dem Betrieb. *Alternative:* Version in `/health` einbauen; verworfen, weil das den Dienst im Betrieb ändert (eigenes Issue nötig) und der Fingerabdruck genauer ist.
2. **Fingerabdruck** = sha256 über kanonisches JSON (Schlüssel sortiert) aus `{instructions, werkzeuge: [{name, description, inputSchema}] nach Name sortiert}`. Ein eigenes kleines Modul `server/test/probe/fingerabdruck.ts` rechnet ihn aus der lokalen Beschreibung und aus einer eingelesenen JSON-Datei (Betrieb, nach der Anmeldung im Gerätelauf gelesen); dieselbe Funktion für beide.
3. **`inhaltPruefen` und Eckzahlen** wandern in ein eigenes Modul `server/test/probe/inhalt.ts` (exportiert), damit ein Selbsttest es mit festen Aufrufen füttern kann; `auftraege.ts` importiert es.
4. **Rückfrage:** Die Aufforderung sagt nicht mehr „bereits bestätigt“. Antwortet der Teilagent statt mit Aufrufen mit einer Rückfrage (Text ohne JSON-Array, oder `{"rueckfrage": "…"}`), gilt das als Zug „Rückfrage“; die Probe antwortet „Ja, so liefern.“ und führt weiter. Das Protokoll vermerkt je Satz, ob gefragt wurde. Ob die INSTRUCTIONS das Nachfragen verlangen, steht im Protokollkopf (Fundstelle oder „nicht verlangt“).
5. **Signierbarkeit** prüft das Skript `Scripts/probe-vorbedingungen.sh` ohne Gerät: Apple-Konto in Xcode vorhanden und Archiv für das Gerät mit D4 baubar (nur Build/Archiv, keine Installation). Fehlt das Konto, meldet es die offene Vorbedingung, statt zu scheitern.

Keine ADR kippt. Alle Änderungen liegen unter `server/test/probe/`, `Scripts/`, `Tests/release/` und `DOCS/probe/` (kein App-Code).

## Acceptance Criteria

- **AC-1 (Stand-Zeile):** GIVEN ein lokaler Lauf über `Scripts/probe-auftraege.sh` THEN beginnt das Protokoll mit einer Zeile „Stand“: Code-SHA von `HEAD` (mit Vermerk „ungesicherte Änderungen“, wenn der Arbeitsstand abweicht), Code-Stand von `server/` und Fingerabdruck der Beschreibung; `DOCS/probe/protokoll-lokal.md` ist neu auf diesem Stand erzeugt.
- **AC-2 (Fingerabdruck gleich gerechnet):** GIVEN die lokale Beschreibung und dieselbe Beschreibung als JSON-Datei (Form wie `tools/list` + `instructions`) THEN liefert `fingerabdruck.ts` für beide denselben Wert; eine geänderte Beschreibung (ein Zeichen in einer `description`) ergibt einen anderen; die Reihenfolge der Werkzeuge ändert ihn nicht.
- **AC-3 (Eckzahlen):** GIVEN die Aufrufe eines Satzes THEN meldet `inhaltPruefen` einen Befund, wenn eine Eckzahl fehlt oder abweicht: Wim Hof 3 Runden, Wandengel 40 s und 3 Sätze, Skala 1 bis 5, Wochenrhythmus 3 bzw. 2, Uhrzeiten 06:30 (werktags Mo–Fr), 18:00 (Mo und Do), 07:30 (täglich), Änderung auf 07:00, Budget genau 3 angenommen und 1 abgelehnt, Stufenplan 1 bis 6 Stufen.
- **AC-4 (Gegenproben):** GIVEN ein Selbsttest unter `server/test/probe/` mit festen, richtigen Aufrufen je Lieferart THEN ist jeder ohne Befund; GIVEN je eine Verfälschung (falsches Werkzeug, falsche Antwortart, falsches Ziel der Erinnerung, Rücknahme eines fremden Bausteins, falsche Eckzahl) THEN meldet `inhaltPruefen` genau dafür einen Befund. Der Selbsttest läuft in `npm test` ohne Netz und ohne Modell.
- **AC-5 (Geräteplan Handgriffe):** GIVEN `DOCS/probe/geraetelauf.md` THEN nennt er die Handgriffe Hennings als nummerierte Liste (höchstens acht), die Gesamtdauer in Minuten und messbare Kriterien: Mitteilung zur Uhrzeit ± 1 Minute, Sperrbildschirm zeigt Abschnitt und Restzeit, Glocke am Anfang und Schlussgong hörbar; als ersten Schritt des Laufs den Vergleich des Fingerabdrucks im Betrieb mit dem Protokoll, bei Abweichung Abbruch.
- **AC-6 (Vorbedingungen prüfbar):** GIVEN `Scripts/probe-vorbedingungen.sh` THEN prüft es ohne Gerät und ohne Hennings Konto: Archiv für das Gerät auf dem Stand mit D4 baubar und signierbar (oder klare Meldung „Apple-Konto in Xcode fehlt“), Dienst im Betrieb erreichbar (nur `GET /health`, Statuscode), und der Geräteplan beschreibt die Anmeldung an der Verbindung. Ergebnis als Abschnitt „Vorbedingungen“ in `DOCS/probe/geraetelauf.md`.
- **AC-7 (ohne „bereits bestätigt“):** GIVEN die Aufforderung an den Teilagenten THEN enthält sie den Satz „bereits bestätigt“ nicht; GIVEN der Teilagent fragt zurück THEN zählt die Probe einen Zug „Rückfrage“, antwortet mit Bestätigung, führt weiter und vermerkt das im Protokoll; ein Satz mit Rückfrage und danach richtigem Aufruf gilt als „wie erwartet“.
- **AC-8 (Prüfung grün):** `Tests/release/test-241-probe.sh` prüft AC-1, AC-5, AC-6 (Abschnitte vorhanden) und AC-7 (Satz fehlt, Rückfrage-Pfad vorhanden) statisch und ist grün, ebenso `npm test` im Ordner `server/` mit dem Selbsttest aus AC-4.

## Scope

- Neu: `server/test/probe/fingerabdruck.ts`, `server/test/probe/inhalt.ts`, Selbsttest `server/test/probe/inhalt.test.ts` (Name nach Muster der vorhandenen Tests), `Scripts/probe-vorbedingungen.sh`.
- Geändert: `server/test/probe/auftraege.ts` (Stand-Zeile, Rückfrage-Zug, Import aus `inhalt.ts`), `Scripts/probe-auftraege.sh` (Stand per Umgebung), `Tests/release/test-241-probe.sh`, `DOCS/probe/geraetelauf.md`, `DOCS/probe/protokoll-lokal.md` (neu erzeugt), `DOCS/probe/protokoll-vorlage.md` (Stand-Zeile, Rückfrage).
- App-Code: keiner. Info.plist, AppStorage, Audio: unverändert.

## Test Plan

1. Zuerst rot: Selbsttest (AC-2, AC-3, AC-4) und erweiterte `Tests/release/test-241-probe.sh` (AC-1, AC-5, AC-6, AC-7) schlagen auf dem heutigen Stand fehl.
2. Grün: `npm test` in `server/` (Wegwerf-Postgres wie gewohnt), `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh`.
3. Lokaler Lauf `Scripts/probe-auftraege.sh` unter beiden Sperren erzeugt das neue Protokoll; Stand-Zeile und Rückfrage-Vermerke darin sichtbar.
4. `Scripts/probe-vorbedingungen.sh` unter beiden Sperren; Ergebnis im Geräteplan.

## Definition of Done

- Alle AC erfüllt, Selbsttest und Release-Prüfung grün mit `Executed N tests`, N ≥ 1.
- Neues lokales Protokoll auf dem gelieferten Stand im Repo; Geräteplan mit Handgriffen, Kriterien und Vorbedingungen.
- Ausgeliefert (auf main), Issue #241 mit Kommentar zu den Nachträgen aktualisiert und weiter offen (Geräteteil); Zeile an den Tech Lead gesendet.

## Grenzen

- Nichts auf Hennings Geräten, nichts gegen sein Konto, Datenbank und Umgebung des Dienstes im Betrieb nie lesen (nur `GET /health`).
- Schwere Läufe (Archiv, lokaler Probe-Lauf) nur unter `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock`, hinter #267 D5.
- Später, nicht jetzt: dreifacher Lauf mit Quote, Rückweg-/Health-Auftrag lokal, F007–F010, Schritte nach D5.
