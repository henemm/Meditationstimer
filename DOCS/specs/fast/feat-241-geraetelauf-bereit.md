---
entity_id: feat-241-geraetelauf-bereit
type: feature
created: 2026-12-12
updated: 2026-12-12
status: draft
workflow: feat-241-geraetelauf-bereit
issue: 241
epic: 160
step: S14, Gegenprüfung Tech Lead (D14) zu den Nachträgen, Punkte 1–4 („Gerätelauf startklar“)
---

# Mini-Spec: Gerätelauf startklar (#241)

Von Claude lieferbar: ja, unverändert; die Runde schärft nur die Probe (Vorbedingungen, Fingerabdruck-Vergleich, Auftragsliste, Antwort auf Rückfragen). Kein App-Code, kein sichtbarer Text, keine neue Oberfläche.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** alle drei und die Erinnerung. **Baustein:** die Lieferkette (Probe im Betrieb, S14).
- **Gibt es schon:** lokaler Lauf mit Protokoll und Stand-Zeile, Fingerabdruck-Rechnung, Geräteplan mit Vorbedingungen (PR #284).
- **Echter Unterschied:** Die Vorbedingungen melden auf dem iMac „Apple-Konto fehlt“, obwohl gebaut wird auf dem MacBook Pro, wo das Konto da ist; der Fingerabdruck-Vergleich ist nur ein Planschritt, kein Befehl mit Ergebnis; Satz 4 erzeugt ungewollt eine Erinnerung (Satz 11 ändert dann statt anzulegen); Satz 13 scheitert an einer unpassenden festen Antwort auf eine Optionsfrage; Vorbedingungen, Protokoll und main nennen drei verschiedene Stände.

## Grundlage

`DOCS/context/feat-241-geraetelauf-bereit.md`, Issue-Kommentar „Gegenprüfung Tech Lead (D14) — Nachträge S14“ und Nachricht des Tech Leads vom 12.12.2026.

## Entscheidungen

1. **Bau-Rechner als Angabe, nicht per Fernzugriff.** `Scripts/probe-vorbedingungen.sh` liest `PROBE_BAU_RECHNER` (z. B. „MacBook Pro“) und `PROBE_BAU_QUELLE` (Fundstelle der Bestätigung, z. B. Issue-Kommentar). Sind beide gesetzt, gelten Apple-Konto und signierbares Archiv als „vom Bau-Rechner bestätigt“ mit Rechner und Quelle; das lokale Archiv wird dann nicht gebaut und nichts gilt als offen. Ohne Angabe bleibt die bisherige lokale Prüfung. *Alternative:* Prüfung per `ssh mbp` (Kontenliste, Archiv dort bauen); verworfen, weil es auf Hennings Arbeitsrechner baut, dort die Schlüsselbund-Freigabe über SSH oft fehlt und der Tech Lead den Probebau bereits belegt hat. Kippt, falls die Bestätigung veraltet (dann ohne Angabe lokal prüfen oder den ssh-Weg als eigenes Issue).
2. **Vergleich als Befehl:** `node server/test/probe/fingerabdruck.ts <datei> --vergleich [<wert>]`. Ohne Wert liest er den Fingerabdruck aus der Stand-Zeile von `DOCS/probe/protokoll-lokal.md`. Exit 0 bei Gleichheit (Ausgabe „gleich: <wert>“), Exit 1 bei Abweichung mit beiden Werten, Exit 2 bei kaputter Eingabe (Datei fehlt, kein JSON, `instructions`/`tools` fehlen, keine Stand-Zeile, Wert kein sha256-Hex). Zusatzfelder des MCP Inspectors (`title`, `annotations`, `outputSchema`, `_meta`, `execution` an Werkzeugen, weitere Felder oben) zählen nicht (die Rechnung nimmt schon nur `name`, `description`, `inputSchema`). Geräteplan Schritt 1 und „Anmeldung an der Verbindung“ rufen genau diesen Befehl.
3. **Satz 4 ohne Erinnerungswunsch:** „Ich möchte jeden Tag festhalten, wie gut ich geschlafen habe, auf einer Skala von 1 bis 5.“ in Auftragsliste, Geräteplan und überall, wo der alte Wortlaut steht; Satz 11 bleibt („an die Schlaf-Frage“ meint die Karte aus Satz 4).
4. **Antwort auf Rückfragen nach Regel, kein Modell:** Bietet die Rückfrage Möglichkeiten an (Regel: enthält „ oder “ zusammen mit einem Fragezeichen, oder „Welche“, oder „Möglichkeit“), antwortet die Probe „Mach es genau so, wie ich es gesagt habe.“; sonst wie bisher „Ja, so liefern.“ Die Antwort steht wörtlich im Protokoll. Bleibt Satz 13 trotzdem abweichend, wird er in der Auftragsliste als bekannte Abweichung mit Grund geführt, statt die Regel weiter zu verbiegen. *Alternative:* Satz 13 gleich als bekannte Abweichung; verworfen, weil die Budget-Sperre dann lokal unbelegt bliebe.
5. **Ein Stand:** „Stand = letzter Commit mit Code; ein Doku-Commit darauf ohne Codeänderung ist derselbe Stand.“ Geprüft wird: Die Stand-Zeile des Protokolls und der Abschnitt „Vorbedingungen“ nennen denselben Code-Commit C, und `git diff --name-only C HEAD` enthält nur `DOCS/probe/`. Diese Prüfung kommt in `Tests/release/test-241-probe.sh`; sie gilt erst nach der Nachlieferung auf main (Punkt 4) als Pflicht und meldet vorher die Abweichung nur als Hinweis. *Nachtrag 16.12.2026 (Tech Lead, #324):* Rot ist die Prüfung nur noch, wenn zwischen C und HEAD App-Code, `server/src/` oder `Contracts/` geändert wurde; Prüfcode und DOCS dürfen sich ändern.

Keine ADR kippt. Alle Änderungen liegen unter `server/test/`, `Scripts/`, `Tests/release/`, `DOCS/probe/` und höchstens zwei Zeilen `CLAUDE.md` (kein App-Code).

## Acceptance Criteria

- **AC-1 (Bau-Rechner):** GIVEN `PROBE_BAU_RECHNER="MacBook Pro"` und `PROBE_BAU_QUELLE=<Fundstelle>` THEN schreibt `Scripts/probe-vorbedingungen.sh` im Abschnitt „Vorbedingungen“ Apple-Konto und Archiv als „vom Bau-Rechner MacBook Pro bestätigt (Quelle …)“, baut kein lokales Archiv und meldet keine offene Vorbedingung dafür; GIVEN keine Angabe THEN bleibt die lokale Prüfung wie bisher. Der Geräteplan nennt: Bau und Installation vom MacBook Pro, Installation erst auf Hennings Wort.
- **AC-2 (Vergleich verfälscht):** GIVEN eine Betriebsdatei, in der ein Zeichen einer `description` geändert ist, und der lokale Wert THEN endet `fingerabdruck.ts … --vergleich <wert>` mit Exit 1 und gibt beide Werte aus.
- **AC-3 (Vergleich mit Inspector-Feldern):** GIVEN dieselbe Beschreibung mit Zusatzfeldern wie vom MCP Inspector (`title`, `annotations`, `outputSchema`, `_meta`, `execution` je Werkzeug; weitere Felder oben) THEN Exit 0 mit „gleich: <wert>“.
- **AC-4 (Vergleich kaputte Eingabe und Stand-Zeile):** GIVEN fehlende Datei, kein JSON, fehlende `instructions`/`tools` oder ein Vergleichswert, der kein 64-stelliges Hex ist THEN Exit 2; GIVEN `--vergleich` ohne Wert THEN wird der Wert aus der Stand-Zeile von `DOCS/probe/protokoll-lokal.md` genommen (fehlt sie: Exit 2).
- **AC-5 (Plan ruft den Befehl):** GIVEN `DOCS/probe/geraetelauf.md` THEN nennen Schritt 1 des Laufs und „Anmeldung an der Verbindung“ den Befehl `node server/test/probe/fingerabdruck.ts <datei> --vergleich` wörtlich, mit Abbruch bei Exit ≠ 0.
- **AC-6 (Satz 4):** GIVEN Auftragsliste und Geräteplan THEN steht Satz 4 als „Ich möchte jeden Tag festhalten, wie gut ich geschlafen habe, auf einer Skala von 1 bis 5.“; der alte Wortlaut „Frag mich jeden Morgen, wie gut ich geschlafen habe“ kommt außerhalb alter Protokolle und Specs nicht mehr vor.
- **AC-7 (Antwortregel):** GIVEN eine Rückfrage mit Möglichkeiten (z. B. „Soll ich so liefern … oder lieber …?“, „Welche soll es sein?“) THEN liefert die Antwortfunktion „Mach es genau so, wie ich es gesagt habe.“; GIVEN eine reine Bestätigungsfrage THEN „Ja, so liefern.“; das Protokoll zeigt je Rückfrage die tatsächlich gegebene Antwort. Unit-Test ohne Netz und ohne Modell.
- **AC-8 (Protokoll neu):** GIVEN der lokale Lauf auf dem gelieferten Stand THEN erzeugt Satz 4 nur die Karte (kein `reminder_create`), Satz 11 legt eine neue Erinnerung an; Satz 13 ist „wie erwartet“ oder in der Auftragsliste als bekannte Abweichung mit Grund geführt.
- **AC-9 (ein Stand):** GIVEN main nach der Nachlieferung THEN nennen Stand-Zeile des Protokolls und Abschnitt „Vorbedingungen“ denselben Code-Commit C, und zwischen C und main liegen nur Änderungen unter `DOCS/probe/`; `Tests/release/test-241-probe.sh` prüft das.
- **AC-10 (Prüfungen grün):** `npm test` in `server/` (mit AC-2 bis AC-4 und AC-7) und `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh` grün mit `Executed N tests`, N ≥ 1.

## Scope

- Geändert: `server/test/probe/fingerabdruck.ts` (Vergleich), `server/test/probe/inhalt.ts` (Antwortregel), `server/test/probe/auftraege.ts` (Antwort je Rückfrage ins Protokoll), `server/test/probe-fingerabdruck.test.ts`, Test der Antwortregel unter `server/test/`, `Scripts/probe-vorbedingungen.sh`, `Tests/release/test-241-probe.sh`, `DOCS/probe/auftragsliste.md`, `DOCS/probe/geraetelauf.md`, `DOCS/probe/protokoll-lokal.md` (neu erzeugt), höchstens +2 Zeilen `CLAUDE.md`.
- App-Code: keiner. Info.plist, AppStorage, Audio: unverändert.

## Test Plan

1. Zuerst rot: `probe-fingerabdruck.test.ts` (AC-2 bis AC-4), Test der Antwortregel (AC-7), erweiterte `Tests/release/test-241-probe.sh` (AC-1, AC-5, AC-6).
2. Grün: `npm test` in `server/` (Wegwerf-Postgres), `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh`.
3. Nach Auslieferung auf main: `Scripts/probe-auftraege.sh` und `PROBE_BAU_RECHNER=… PROBE_BAU_QUELLE=… Scripts/probe-vorbedingungen.sh` neu, Ergebnis als Doku-Nachlieferung (AC-8, AC-9).

## Definition of Done

- Alle AC erfüllt, Prüfungen grün mit `Executed N tests`, N ≥ 1; Nachlieferung auf main mit einem Stand.
- Issue #241 mit Kommentar aktualisiert, weiter offen (Geräteteil); eine Zeile an den Tech Lead.

## Grenzen

- Nichts auf Hennings Geräten (auch nicht auf dem MacBook Pro), nichts gegen sein Konto; Betrieb nur `GET /health`.
- Schwere Läufe nur unter `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` (die Skripte nehmen sie selbst).
- Nicht in dieser Runde: #283 (F005/F006).
