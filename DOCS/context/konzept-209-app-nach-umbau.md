# Context: konzept-209-app-nach-umbau (#209, Epic #160)

## Request Summary
Konzeptrunde ohne App-Code (PO 2026-12-05: „Mir fehlt komplett dein Gesamtkonzept.“, „Ich möchte nicht einfach aus dem Fluss
weitermachen.“). Drei Schritte, nach jedem HALT und PO-Freigabe (als Kommentar in #209):
1. Verständnis: Ziel in drei Sätzen, Herleitung, Gegenprüfung, Annahmen/Fragen, prüfbare Kriterien.
2. Rückschau: Soll-Ist je gebautem Schritt mit Beleg (Code, Test, Simulator), Urteil je Schritt, Gesamturteil.
3. Plan: Seite „Die App nach dem Umbau“ (je Bildschirm heute/künftig, hell/dunkel), Zusammenhang der Grundformen,
   offene Schritte nach „Ziel vor Ticket“, Alternative(n) inkl. „aufhören“, Empfehlung.

Ablage: `DOCS/artifacts/konzept-160-app-nach-umbau/` (committen, pushen), Bilder in #209 und #160 (feste Commit-Adresse).
Grenzen: kein App-Code, keine Änderung an Epic-#160-Issues vor Freigabe des Plans, keine Gerätetests.
Der vollständige Auftrag steht als Kommentar in #209 (2026-12-05) und in der ersten Nachricht der Sitzung.

## Gelesene Quellen (vollständig, 2026-12-05)
ADR 0001 samt Präzisierung · Epic #160 · #161–#187, #202 mit Kommentaren · #159 mit PO-Auswahl ·
`DOCS/context/spike-159-formenkatalog.md` · Entwurfsseite Formenkatalog (Text; liegt nur im Worktree `gentle-sparking-aho`,
`DOCS/artifacts/` ist ignoriert) · `DOCS/konzept-claude-verbindung.md` · #44 · #209 · vier Memory-Notizen · Projekt-CLAUDE.md.

## Stand des Epics (Ist, aus den Issues)
| Schritt | Issue | Stand |
|---|---|---|
| G1 Ablauf-Modell + Brücke | #161 | gebaut (PR #189), unsichtbar |
| G2 Atem-Abschnitte | #162 | gebaut (PR #190), Editor bis 5 Abschnitte |
| G3 Halten bis Tippen | #163 | gebaut (#192) |
| G4 Atmender Kreis | #164 | gebaut (PR #194), Wahl je Übung |
| G5 Wiederholungen + „Fertig“ | #165 | gebaut (#198); Claude-Lieferung abgegrenzt → #193 |
| G6 Seitenwechsel | #166 | gebaut (PR #200); Lieferformat und Watch ausgenommen |
| G7 Intervallglocken | #167 | gebaut (PR #199); nur offene Meditation |
| G8 Einstiegstext | #168 | gebaut (PR #203); ein Satz, nur offene Meditation |
| G9 Sperrbildschirm Workout | #169 | gebaut (PR #206) |
| G9b Sperrbildschirm jeder Ablauf | #202 | offen |
| G10 Frage mit Notiz | #170 | gebaut (#205); App liest `kind: question`, Dienst liefert es noch nicht (→ #183) |
| G11 Aufgabe | #171 | geschlossen „abgedeckt“ (nicht gebaut) |
| G12 Ziel auf Tageskarte | #172 | geschlossen „in #176 aufgegangen“ |
| G13 Check-in | #173 | offen; Entwurf PO-entschieden 2026-12-05 (Variante B verallgemeinert: eine Tageskarte, Antwortart Skala) |
| G14 Vorlagen Stimmung/Dankbarkeit | #174 | geschlossen (Innenumbau ohne Nutzen) |
| G15 Stufen nacheinander | #175 | offen; Vorarbeit auf Branch `feat/63-4-heute-karte` |
| G16 Ziel aus Quelle | #176 | geschlossen „zusammengelegt in #172“ |
| G17 Wochenrhythmus | #177 | offen |
| G18 Erinnerung auf jede Form | #178 | offen |
| G19 Dienst: Format v2 + Abgleich | #179 | gebaut (PR #197), nur Rahmen |
| G20–G27 Claude-Seite | #180–#187 | alle offen |

## Befunde für die Analyse
1. **Widerspruch #172/#176:** Beide sind geschlossen und verweisen aufeinander (#176 um 11:25 UTC „in #172“, #172 um 12:29 UTC
   „in #176“; die Epic-Tabelle sagt „in #176 aufgegangen“). Die Fähigkeit „Ziel, das sich aus einer Quelle füllt“ hat kein offenes
   Issue mehr; #183/#185 verweisen noch auf #172. In Schritt 3 klären; vorher nichts ändern.
2. **Der Auftrag nennt G11 und G16 als gebaut.** Laut Issues wurden beide nicht gebaut. Die Rückschau umfasst real G1–G10 und G19.
3. **Claude kann von den neuen Fähigkeiten noch nichts liefern:** Ablauf-Lieferungen hängen an #181 (Dienst) und #180 (App),
   Frage-Tage an #183; #179 ist nur der Rahmen. Die App-Schritte sind bisher nur über die Oberfläche erreichbar.
4. **Glocken (#167) und Einstiegstext (#168) sind Einstellungen der einen offenen Meditation,** kein befüllbarer Inhalt: Es gibt
   keine gespeicherten Meditationen (Konzept §3). In Schritt 2 am Code prüfen.
5. **Zielherkunft:** #159 (PO 2026-12-02: „flexibel befüllbar … und dann erst MCP“), Memory 2026-12-01 („Denke generisch“),
   2026-12-05 („ein System … offen für zukünftige Ideen“), #44 (Claude trägt ein), Epic #160 Ziel, ADR („kein App-Update“).
   Ein konkreter Alltagsmangel ist in keiner Quelle belegt → PO-Frage in Schritt 1.

## Dependencies / Dependents
Dienst-Repo (Werkzeuge, Lieferformat v2), `Contracts/`, Konzept §6/§10 (abgelöst). #207 TestFlight läuft in einer
Nachbarsitzung und wird nicht angefasst. Vom Ergebnis abhängig: alle offenen Issues des Epics.

## Risks
- Rückschau ohne Beleg wäre wertlos → je Schritt Code-Stelle, Test oder Simulatorbild.
- Mockups müssen Unverändertes exakt wie die App zeigen (Memory `feedback_entwurf-originalgetreu`).
- Kontextgröße: Schritt 2 und Schritt 3 je in frischer Sitzung; der Stand liegt hier und in #209.

## Schritt 1 (Verständnis)
Wortlaut und PO-Antworten stehen als Kommentar in #209.
