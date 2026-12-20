# Context: feat-341-seitenwechsel (#341)

## Auftrag
Tiefe Analyse des Seitenwechsels in Workouts (klassisch und von Claude geliefert) samt Klang; Entwurf und Empfehlung an den PO vor jedem Bau. Bereich: Workout, Baustein: Schritt mit `bothSides` (ADR 0002). Die Fähigkeit gibt es in App und Lieferformat schon.

## Betroffene Stellen
| Stelle | Bedeutung |
|---|---|
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1336` | `countdown-transition` (6,63 s) ab 3 s vor Ende jeder Seite, ragt rund 3,6 s in die 5 s Wechselzeit |
| `WorkoutProgramsView.swift:1395` (`beginSide`) | Wechselzeit: nur Ansage, nur bei „Übungsnamen ansagen“; kein Auftakt vor der linken Seite |
| `WorkoutProgramsView.swift:1441` | Auftakt (2,0 s) endet genau zum Start der nächsten Übung, nur nach einer Pause; `asyncAfter` ohne `schedule`, bei Pause nicht abgebrochen |
| `WorkoutProgramsView.swift:1199` (`switchCenter`) | Anzeige der Wechselzeit |
| `Meditationstimer iOS/Tabs/WorkoutTab.swift:902` | Core Circuit: „Seitliche Planke links/rechts“ als zwei Übungen mit 15 s Pause |
| `Meditationstimer iOS/Services/ExerciseDatabase.swift` | 8 einseitige Übungen nur als Paare links/rechts (16 Einträge), keine seitenlose Fassung |
| `Meditationstimer iOS/Models/ClaudeApply.swift:205` | übernimmt `bothSides` aus der Lieferung |
| `server/src/mcp.ts:77`, `:174`, `server/src/forms.ts` | Beschreibung nennt `bothSides` nur als optional, ohne zu sagen, wann es gehört |
| `Contracts/validator/src/index.ts:119` | Prüfung, `SWITCH_SECONDS` |
| `DOCS/vertrag/lieferformat.md:22`, `:105`, `:113-117`; `DOCS/vertrag/wirkungstabelle.md:53`, `:63` | Vertrag und Wirkungsnachweis |

## Frühere Entscheidungen
- #166 (`DOCS/specs/features/feature-166-seitenwechsel.md`): rechts, 5 s Wechselzeit, links; Wechsel ohne Wechselzeit vom PO verworfen; kein Countdown-Ton in der Wechselzeit (AC-10); Core Circuit bleibt. Zum Auftakt vor der linken Seite gibt es dort keine Aussage.
- #340: Meditation bekommt `glocke.caf`, `takt.caf` entfällt. Im Workout kommt `takt` nicht vor, daher keine Überschneidung.

## Tests im Bestand
`WorkoutSidesTests`, `KetteWorkoutTests`, `WirkungRunde7WorkoutTests`, `WorkoutSidesUITests`, `KetteWorkoutUITests`. Klang wird nicht geprüft; ein Klangprotokoll gibt es nur in der Meditation.

## Gegenprobe: was Claude heute liefert
Zehn Modell-Läufe (5 Sätze × 2) gegen den lokalen Prüfdienst mit dem echten Übungskatalog. Alle zehn Lieferungen angenommen (sonnet, 20.12.2026).

| Satz | Seiten in der Lieferung |
|---|---|
| Rumpf mit seitlicher Planke (2 Läufe) | zwei Einzelübungen links/rechts, Pause 10 s |
| Dehnen nach dem Laufen (2) | vier Paare als Einzelübungen, Pause 5 s zwischen den Seiten |
| Bulgarische Split-Kniebeugen, 10 je Bein (2) | zwei Einzelübungen rechts/links, Pause 15 s |
| Neue Übung „Einbeinige Brücke“, je Seite (2) | `bothSides: true`, richtig |
| Beine und Po allgemein (2) | Quadrizeps-Dehnung als Einzelübungen, Pause 0 bzw. 5 s; einmal Beinpendel mit `bothSides: true` |

Folgerung: Claude vergisst keine Seite. Sobald der Katalog Paare führt, nutzt es sie statt `bothSides`; ohne Paar setzt es `bothSides` meist selbst. Ursache ist der Katalog, nicht das Format oder die App. Folge für den Nutzer: keine Anzeige „Seite wechseln“; bei Pause 5 s überlagern sich der lange Ton (ragt 3,6 s hinein) und der Auftakt (ab 3 s); bei Pause 0 gibt es gar keine Wechselzeit und keinen Auftakt.

## Risiken
- `beginSide` gilt für Schalter und Lieferung zugleich, Klangänderungen wirken auf beide.
- Ein geplanter Auftakt muss bei Pause und Abbruch entfallen.
- Katalogänderungen berühren Abschrift, Beispieldateien und mitgelieferte Programme.
- „Inzaun“ ist im Projekt nicht auffindbar.

## Analysis

**Art:** Fehler (Lieferung nutzt vorhandene Fähigkeit nicht, Klang falsch gesetzt). **Ziel vor Ticket:** Bereich Workout, Baustein Schritt mit `bothSides`; App, Format und Anzeige können es, es fehlen Katalog und Klang. **Von Claude lieferbar:** ja.

**Ursachen**
1. Der Katalog (`Contracts/catalog/builtin-exercises.json`) führt 8 einseitige Übungen nur als Paare; der Dienst erklärt `bothSides` nicht. Beleg: Gegenprobe oben.
2. `countdown-transition` startet 3 s vor Seitenende. Gemessen: Pieptöne bei 0, 0,6 und 1,4 s, langer Ton ab etwa 2,2 s, hörbar bis etwa 5 s, also rund 2 s in der Wechselzeit (Datei 6,63 s, Ende still).
3. Vor der linken Seite gibt es keinen Auftakt (`beginSide`).

| Weg | Wirkung | Nachteil |
|---|---|---|
| A: Katalog seitenlos für Claude, `bothSides` erklärt, Klang gerichtet (Empfehlung) | neue Lieferungen richtig | schon gelieferte Workouts bleiben, bis Claude sie neu liefert |
| B: App fügt benachbarte Paare zusammen, Klang gerichtet | auch Bestand | ändert Core Circuit, kippt die Entscheidung aus #166 |
| C: nur Klang | kleinster Eingriff | Workouts von Claude haben weiter meist keinen Seitenwechsel |

**Klang:** Ton blendet am Seitenende aus; `auftakt` (2,0 s) endet genau zum Start der linken Seite, abbrechbar über `schedule`. #166 AC-10 (kein Countdown-Ton in der Wechselzeit) bleibt gewahrt.
**Alte Kennungen** der Paare bleiben gültig (Bestand, Core Circuit, Abschrift).
**Risiko:** mittel (App und Dienst). **Entwurf:** `DOCS/artifacts/feat-341-seitenwechsel/entwurf.html`.

### Entscheidung PO (20.12.2026)
Weg A. Klang: „Dreimal kurz einmal lang ist definitiv falsch (= Ende)“; `countdown-transition` entfällt am Ende der ersten Seite ganz (nicht nur gekürzt) und bleibt am Ende der zweiten. Der Wechselklang ist noch vorzuschlagen; der Klangteil von `entwurf.html` ist überholt.
**Wechselklang (PO 20.12.2026):** Variante 1, `kurz` genau am Ende der ersten Seite, dann `auftakt`, der zum Start der zweiten Seite endet. `kurz` ist noch kein `WorkoutCue` (`WorkoutSoundPlayer.swift:19`). Klangteil von `entwurf.html` ist wieder aktuell.
Für die Spec zu klären: Bei Wiederholungen mit „Fertig“ gilt dieselbe Klangfolge (heute dort gar kein Ton); Verhalten bei Pause in der Wechselzeit (Auftakt verwerfen und nach Fortsetzen passend neu planen).
