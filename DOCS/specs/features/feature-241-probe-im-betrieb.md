---
entity_id: feature-241-probe-im-betrieb
type: feature
created: 2026-12-11
updated: 2026-12-11
status: draft
workflow: feat-241-probe-betrieb
issue: 241
epic: 160
step: S14
---

# S14: Probe im echten Betrieb (#241, Epic #160)

Von Claude lieferbar: ja. S14 baut keine neue Fähigkeit und liefert keine neue Art. Es belegt, dass die bestehenden Arten (Meditation, Workout, Karte, Erinnerung, Zurücknehmen) über den echten Weg laufen: Satz des PO, Claude baut den Aufruf, Dienst im Betrieb, App holt ab, spielt ab, meldet zurück.

Grundlage: `DOCS/context/feat-241-probe-betrieb.md`, Abschnitt `## Analysis` (maßgeblich), Issue #241 (AC-1 bis AC-6).

## Approval

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** alle drei (Meditation, Workout, Gewohnheiten) plus Erinnerung. **Baustein:** die ganze Kette vom Satz bis zur Rückmeldung.
- **Was es gibt:** Alles Lieferbare ist gebaut und am lokalen Prüfdienst mit Simulator belegt (S13, Kettenprobe-Klassen).
- **Echter Unterschied:** (1) ein Sprachmodell baut den Aufruf aus Alltagssprache statt eines Skripts, (2) der Dienst im Betrieb mit echter Apple-Anmeldung, (3) Gerätewirkungen, die der Simulator nicht zeigt (Mitteilung zur Uhrzeit, Sperrbildschirm, Ton, Einfrieren der App beim Verlassen). Keine Kosmetik, kein Einzelfall.

## Purpose

Beweisen, dass Claude aus Sätzen in Alltagssprache gültige Lieferungen baut (lokal, ohne Gerät) und dass dieselbe Kette am echten Dienst und auf Hennings iPhone ohne Zutun abläuft (Gerätelauf), mit Protokoll und ohne unkontrollierte Spuren in seinen Daten.

## Scope

Kein App-Code, kein Dienst-Code (`git diff 9528deb HEAD -- server/src` ist leer; der Betrieb läuft auf diesem Stand). Nur neue Dateien (CREATE):

- `DOCS/probe/auftragsliste.md` (AC-1)
- `Scripts/probe-auftraege.sh` plus Hilfsteil unter `server/test/probe/` (AC-2)
- `DOCS/probe/protokoll-vorlage.md` (AC-6)
- `DOCS/probe/geraetelauf.md` (AC-3, AC-4, AC-5, AC-8: Eingangsprüfung, Vorabliste für den PO, Schritte, Rücknahme, Vergleich `overview`)
- `Tests/release/test-241-probe.sh` (Selbsttest der Auftragsliste, Testcode)

## Affected Files

- `DOCS/probe/auftragsliste.md` (CREATE)
- `Scripts/probe-auftraege.sh` (CREATE)
- `server/test/probe/` (CREATE, Hilfsteil: Aufrufbau durch Teilagent, Versand per `/test/tool`, Protokoll)
- `DOCS/probe/protokoll-vorlage.md` und `DOCS/probe/geraetelauf.md` (CREATE)

Dazu als Testcode `Tests/release/test-241-probe.sh` (zählt nicht gegen die Grenze).

## Entscheidungen

- **AC-2 lokal (Variante A).** Ein Testkonto im Betrieb gibt es nicht: `server/src/accounts.ts` `admit()` lässt nur `ALLOWED_APPLE_SUBS` bzw. das erste Konto (Hennings) zu. Der lokale Prüfdienst `server/test/kettendienst.ts` startet den echten Dienst über `start()` aus `src/main.ts`; MCP-Server und `INSTRUCTIONS` sind dieselben (`src/mcp.ts`). Damit ist „gleiche Werkzeugbeschreibung“ belegt.
- **Ohne Modell geht es nicht, weil** das Prüfziel von AC-2 das Modell selbst ist (Claude baut aus Alltagssprache den Aufruf); ein Skript würde nur S13 wiederholen. Alles andere (Versand, Protokoll, Selbsttest der Liste) ist regelbasiert.
- **Modell im Skript:** Claude-Teilagent (Sonnet) je Satz. Er bekommt nur Werkzeugliste, `INSTRUCTIONS`, `forms` und `catalog` aus dem lokalen Dienst und gibt den Aufruf als JSON zurück. Das Skript schickt ihn per `/test/tool` und schreibt gebauten Aufruf, Annahme oder Ablehnung mit Wortlaut ins Protokoll. Nicht deterministisch, darum hält das Protokoll jeden Aufruf fest.
- **Gerätelauf mit Connector (Variante B, kurz):** Claude Code mit `claude mcp add --transport http healthy-habits https://habits.henemm.com/mcp`. Der Betrieb nimmt Clients nur per Client ID Metadata Document von `claude.ai` an (`server/src/oauth-provider.ts`); Claude Codes Dokument `https://claude.ai/oauth/claude-code-client-metadata` besteht die Prüfung. Anmeldung einmal per Sign in with Apple mit Hennings Apple-ID, erst im Gerätelauf. Nur 4 bis 5 Sätze im Betrieb.
- **PO-Entscheidung 11.12.2026 „Reste bleiben stehen“:** Verworfen wurden „Kurz halten, ich räume auf“ (Empfehlung) und „Nichts abspielen“. Folge siehe AC-3.
- **Alternative (kippt, wenn die Claude-Code-Anmeldung am Betrieb scheitert):** Gerätelauf mit Skript-Lieferung statt Connector, Weg wie in S13 mit echtem Konto. AC-2 bleibt lokal belegt, AC-4 entfällt dann für den Teil „Modell baut den Aufruf im Betrieb“ und wird im Protokoll so vermerkt.

## Harte Grenzen

- Gerätelauf nur nach Hennings wörtlichem „jetzt ist ein Test möglich“, genau ein Durchgang.
- Gerätelauf erst nach Meldung des Tech Lead, dass die Eingangsbedingung erfüllt ist: #267 D4 ausgeliefert und gegengeprüft, #262 ausgeliefert, voller Lauf aller Kettenprobe-Klassen auf dem Stand mit D4 grün. Davor ist nur Vorbereitung ohne Gerät erlaubt.
- Bekannte Grenze: #267 D5 (abgebrochener Stufenplan) fehlt; ein beendeter Plan erscheint im Rückblick ohne Vermerk „abgebrochen“. Nicht am Gerät prüfen.
- Datenbank und Umgebung des Betriebs werden nie gelesen. Der Dienst-Stand wird nur über `/health` und das Image-Kennzeichen geprüft.
- Kein Start weiterer Issues. Schwere Läufe nur unter beiden rechnerweiten Sperren `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` (per `mkdir`), nachrangig hinter #267 auf diesem Rechner.
- Budgets: höchstens 6 aktive Claude-Erinnerungen (harte Sperre), Challenge 1 bis 6 Stufen und höchstens 90 Tage, höchstens 2 Gewohnheiten im Aufbau (nur Hinweis).

## Acceptance Criteria

- **AC-1:** `DOCS/probe/auftragsliste.md` enthält je Satz die Lieferart, die erwartete Wirkung in der App und ein Quellpaar aus `Contracts/deliveries/vertrag/` bzw. `Contracts/deliveries/valid/`; alle Pflicht-Lieferarten (Meditation mit Satz und Atem, Workout mit eigener Übung, Karte je Antwortart, Stufenplan, Wochenrhythmus, Erinnerung an drei Inhaltsarten, Ändern, Zurücknehmen) kommen mindestens einmal vor.
- **AC-2:** `Scripts/probe-auftraege.sh` lässt für jeden Satz der Auftragsliste einen Claude-Teilagenten den Werkzeugaufruf aus Werkzeugliste, `INSTRUCTIONS`, `forms` und `catalog` des lokalen Prüfdienstes bauen, schickt ihn per `/test/tool` und schreibt je Satz Aufruf, Annahme oder Ablehnung und Wortlaut in eine Protokolldatei; das Skript nimmt beide rechnerweiten Sperren selbst und löst sie am Ende.
- **AC-3:** Nach dem Gerätelauf stimmt `overview` mit dem Stand davor überein, bis auf genau eine zusätzliche eigene Gewohnheit (`own +1`) aus der zurückgenommenen Gewohnheit von Claude; gespielte Probe-Einheiten dauern 1 bis 2 Minuten, ihre Health-Einträge und der Dienst-Verlauf (`history`, `deliveries`) bleiben ausdrücklich erlaubt, und `DOCS/probe/geraetelauf.md` nennt diese Reste in einer Vorabliste für den PO, bevor er sein Wort gibt.
- **AC-4:** Der Gerätelauf spielt 4 bis 5 Sätze (Meditation, Workout, Karte, Erinnerung, Zurücknehmen) über den Connector am Betrieb durch; die Lieferungen erscheinen auf Hennings iPhone ohne Zutun, je Bereich (Meditation, Workout, Gewohnheiten) wird eine gestartet; belegt sind: eine Mitteilung erscheint zur gesetzten Uhrzeit und öffnet beim Antippen den gemeinten Inhalt, der Sperrbildschirm zeigt während der Meditation Abschnitt und Restzeit, Glocke und Schlussgong sind zu hören. Der Gerätebuild ist vorher gebaut und die Signatur geprüft; Installation und erster Satz folgen in derselben Nachricht nach Hennings Wort.
- **AC-5:** Rückweg: `delivery_status` meldet für jede Lieferung des Gerätelaufs „ist in der App“, und `history` zeigt die gespielten Einheiten (Meditation, Workout) sowie die Antwort auf die Karte; im lokalen Lauf (AC-2) gilt dasselbe für jede angenommene Lieferung, soweit der Prüfdienst ohne App eine Bestätigung kennt, sonst steht „liegt bereit“ mit Begründung im Protokoll.
- **AC-6:** `DOCS/probe/protokoll-vorlage.md` gibt je Satz und je Zusatzprüfung feste Felder vor (Satz, gebauter Aufruf, Ergebnis, Zeitpunkt in Ortszeit mit Zone, Wirkung, Beleg als Bild oder Statusantwort, Befund); lokaler Lauf und Gerätelauf füllen dieselbe Vorlage, und ein Abschlusskommentar in Issue #241 führt je Auftrag Ergebnis und Beleg und nennt offen, was auch hier nicht belegbar war (mindestens #267 D5).
- **AC-7:** `Tests/release/test-241-probe.sh` prüft die Auftragsliste gegen die Pflicht-Lieferarten und gegen die vorhandenen Quellpaare und endet mit Exit-Code ungleich 0, sobald eine Lieferart fehlt oder ein Quellpaar nicht existiert.
- **AC-8:** Der Gerätelauf prüft zusätzlich (a) die Leiter der Erinnerungen nach „erledigt“ (#243), (b) das Verhalten nahe 60 von 64 geplanten Mitteilungen, (c) Gewohnheits-Antwort geben und die App sofort verlassen: `history` zeigt die Antwort innerhalb der Frist; ein erwartetes Budget-Ergebnis (mehr als 6 Claude-Erinnerungen) wird als erwartete Ablehnung, nicht als Fehler geführt.

## Definition of Done

- AC-1, AC-2, AC-6 (Vorlage), AC-7 ohne Gerät belegt: Selbsttest `Tests/release/test-241-probe.sh` erst rot, dann grün; Protokolldatei des lokalen Laufs liegt im Repo; jeder Satz hat Aufruf und Ergebnis.
- `DOCS/probe/geraetelauf.md` vollständig (Eingangsprüfung, Vorabliste der Reste, Schritte, Zusatzprüfungen, Rücknahme, `overview`-Vergleich); Gerätebuild gebaut, Signatur geprüft.
- Meldung „vorbereitet, wartet auf Hennings Wort“ an den Tech Lead (herdr-Pane `wC:p3Q` bzw. Issue-Kommentar).
- Nach Tech-Lead-Meldung der Eingangsbedingung und Hennings wörtlichem „jetzt ist ein Test möglich“: ein Gerätelauf; AC-3, AC-4, AC-5, AC-8 belegt; Abschlusskommentar (AC-6) im Issue.
- Kein App- oder Dienst-Code geändert (`git diff main -- "Meditationstimer iOS" server/src` leer); Kontext, Vertrag und Issues aktuell.

## Test Plan

Belege ohne Gerät (sofort):

- [ ] Selbsttest zuerst rot: `Tests/release/test-241-probe.sh` schlägt ohne Auftragsliste fehl, mit unvollständiger Liste (eine Pflichtart fehlt, Quellpaar verweist ins Leere) ebenfalls, mit vollständiger Liste grün (AC-1, AC-7).
- [ ] Prüfskript lokal: `Scripts/probe-auftraege.sh` läuft unter beiden Sperren gegen den lokalen Prüfdienst; Nachweis ist die Protokolldatei mit allen Sätzen, je Satz Aufruf und Ergebnis (AC-2).
- [ ] Budget-Fall lokal: ein Satz, der die siebte Claude-Erinnerung verlangt, wird abgelehnt und im Protokoll als erwartet geführt (AC-5, Budget).
- [ ] Vorlage und Plan: Prüfung per `grep`, dass `protokoll-vorlage.md` alle Felder und `geraetelauf.md` Eingangsprüfung, Vorabliste, Schritte, Rücknahme und Vergleich enthält (AC-3, AC-6).

Erst im Gerätelauf (nur nach Eingangsbedingung und Hennings Wort, ein Durchgang):

- [ ] Verbindung per Connector und Sign in with Apple (AC-4).
- [ ] 4 bis 5 Sätze im Betrieb, Wirkung am Gerät (AC-4).
- [ ] Leiter nach „erledigt“, Verhalten nahe 60/64, App sofort verlassen und `history` (AC-8).
- [ ] Rücknahme per Paket und Vergleich `overview` vorher/nachher erst bei `waiting == 0` (AC-3).

UI-Test: keine; es gibt keine sichtbare App-Änderung. Unit-Test: keiner, kein App- oder Dienst-Code.

## Expected Behavior

- Input: Sätze der Auftragsliste in Alltagssprache; im Gerätelauf Hennings Freigabe und seine Anmeldung.
- Output: Protokolldatei des lokalen Laufs (alle Sätze mit Aufruf und Ergebnis), ausgefülltes Protokoll des Gerätelaufs, Vergleich `overview` vorher/nachher, Meldung an den Tech Lead (Pane `wC:p3Q`) bzw. Issue-Kommentar.
- Side effects: lokal keine. Im Gerätelauf Lieferungen in Hennings App (alle in einem Paket, per `item_withdraw` zurückgenommen), kurze Health-Einträge, eine verbleibende eigene Gewohnheit, Verlauf im Dienst, widerrufbare Anmeldung von Claude Code.

## Risiken

- Reste in Hennings Daten (Health, Gewohnheit, Verlauf, Antworten und Notizen im Tagebuch): per PO-Entscheidung erlaubt und in der Vorabliste genannt.
- Anmeldung des Connectors am Betrieb scheitert: dann Alternative Skript-Lieferung (siehe Entscheidungen).
- Sprachmodell nicht deterministisch: Protokoll hält jeden Aufruf fest; ein Fehlversuch im Betrieb landet in echten Daten, darum nur 4 bis 5 Sätze und Probelauf lokal zuerst.
- Abschrift der App veraltet vor dem Vergleich: erst vergleichen, wenn `overview` `waiting == 0` meldet.
- Der Dienst kann mit D4/D5 neu ausgerollt werden: vor dem Lauf `/health` und Image-Stand erneut prüfen.
- Budget 6 Erinnerungen und 2 Gewohnheiten im Aufbau: vor der Liste `overview` im Betrieb lesen und zuschneiden.
- Rechnerlast hinter #267: schwere Läufe nur nachrangig und unter beiden Sperren.
- Grenze von Variante A: wie claude.ai die Werkzeuge einblendet und nach Bestätigung fragt, zeigt nur der Gerätelauf.

## Changelog

- 2026-12-11: Initial spec created (Entscheidungen aus Analyse, PO-Entscheidung „Reste bleiben stehen“).
- 2026-12-12: Hinweis zu Scope: `git diff 9528deb HEAD -- server/src` ist inzwischen nicht mehr leer (#274, #275 aus #267); dieser Workflow selbst ändert weder `server/src` noch den App-Ordner (nur `server/test/probe/`). Der Gerätelauf läuft auf dem dann ausgelieferten Stand.
