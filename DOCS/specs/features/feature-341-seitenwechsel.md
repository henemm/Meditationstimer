---
entity_id: feature-341-seitenwechsel
type: feature
created: 2026-12-20
updated: 2026-12-20
status: draft
version: "1.0"
workflow: feat-341-seitenwechsel
issue: 341
epic: 326
tags: [workout, seitenwechsel, klang, katalog, dienst]
affected_files:
  - Meditationstimer iOS/Services/ExerciseDatabase.swift
  - Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
  - Meditationstimer iOS/WorkoutSoundPlayer.swift
  - Meditationstimer iOS/Localizable.xcstrings
  - Contracts/catalog/builtin-exercises.json
  - server/src/read-tools.ts
  - server/src/forms.ts
  - server/src/mcp.ts
---

# Seitenwechsel in Workouts: einseitige Übungen mit zwei Seiten, richtiger Klang (#341)

**Von Claude lieferbar: ja.** Das Lieferformat bleibt unverändert (`bothSides` gibt es seit #193). Neu sind acht Übungen ohne Seite im Namen, die Claude dafür verwenden kann.

## Approval

- [ ] Approved

## Purpose

Einseitige Übungen laufen in neuen Workouts von Claude als eine Übung mit zwei Seiten: rechts, 5 s „Seite wechseln“, links. Beim Wechsel klingt nicht mehr das Ende-Signal „dreimal kurz, einmal lang“, sondern ein kurzer Ton und danach das Startsignal für die zweite Seite.

## Source

- Kontext und Analyse (verbindlich, Weg A): `DOCS/context/feat-341-seitenwechsel.md`
- Entscheidungen des PO vom 20.12.2026 (Kommentare an #341): Weg A; Klang Variante 1 (`kurz`, dann `auftakt`); `countdown-transition` entfällt nach der ersten Seite und bleibt nach der zweiten; schon gelieferte Workouts bleiben, bis Claude sie neu liefert; Core Circuit bleibt.
- Grundlage: `DOCS/specs/features/feature-166-seitenwechsel.md` (Ablauf, Anzeige, AC-10: kein Countdown-Ton in der Wechselzeit).

## Ziel vor Ticket

- **Bereich:** Workout. **Baustein:** Schritt mit `bothSides` (ADR 0002).
- **Was die App schon kann:** Ablauf, Anzeige, Ansage und Lieferweg für zwei Seiten.
- **Echter Unterschied:** Der Katalog führt acht einseitige Übungen nur als Paare „… links“/„… rechts“, deshalb nutzt Claude `bothSides` dort nicht (Gegenprobe in der Analyse). Dazu ist der Klang am Wechsel falsch.

## Scope

### Affected Files

App-Code (Grenze 250 Zeilen, geschätzt 130; `.xcstrings` zählt nicht):

| Datei | Change Type | Zweck | Zeilen |
|---|---|---|---|
| `Meditationstimer iOS/Services/ExerciseDatabase.swift` | MODIFY | acht seitenlose Übungen anhängen, englische Namen zuordnen | ca. 75 |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | MODIFY | Klang am Wechsel, Pause und Fortsetzen, Klangprotokoll für Tests | ca. 50 |
| `Meditationstimer iOS/WorkoutSoundPlayer.swift` | MODIFY | `WorkoutCue.kurz`, in `prepare()` laden (Datei `kurz.caf` liegt vor, 1,5 s) | ca. 3 |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | Namen und Anleitungen DE/EN (Tabelle unten) | zählt nicht |

Dienst und Vertrag (zählen nicht zur Grenze, werden voll geprüft):

| Datei | Change Type | Zweck |
|---|---|---|
| `Contracts/catalog/builtin-exercises.json` | MODIFY | dieselben acht Einträge angehängt (75 Einträge), `catalogVersion` 3 |
| `server/src/read-tools.ts` | MODIFY | `catalogDoc` blendet Paare aus, sobald die seitenlose Fassung in derselben Liste steht |
| `server/src/forms.ts`, `server/src/mcp.ts` | MODIFY | erklären, wann `bothSides` gehört |
| `Contracts/deliveries/vertrag/zusatz-s1-seitenwechsel.json` | CREATE | Lieferprobe |
| `Contracts/transcript/app-generated/*.json` | MODIFY | Goldendateien mit den acht neuen Übungen |
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/wirkungstabelle.md`, `openspec/specs/features/workouts.md` | MODIFY | Vertrag und Doku fortschreiben |

Tests: `WorkoutSidesTests`, `KetteWorkoutTests`, `ExerciseCatalogTests`, `WorkoutPhaseMigrationTests`, `WorkoutSpracheTests`, `ClaudeUebungsauswahlTests`, `TranscriptBuilderTests` (feste Zahl 67 wird 75), `WorkoutSidesUITests`, `KetteWorkoutUITests`, `server/test/mcp-read.test.ts`, `server/test/kette-workout.test.ts`.

### Nicht dabei

- Core Circuit, schon gelieferte Workouts, Wechselzeit (bleibt 5 s), Klänge vor und nach normalen Pausen, Meditation (#340).
- Automatisches Zusammenfügen von Paaren in der App (Weg B, verworfen).
- Bekannt, hier nicht geändert: Der beim Eintritt in eine normale Pause geplante Auftakt wird beim Anhalten nicht verworfen.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| #166 Seitenwechsel | Basis, in main | `SidePart`, `SideSequence`, `SideStepTiming` |
| #193 Lieferformat `bothSides` | Basis, in main | unverändert |
| #48 Übungskatalog | Basis, in main | Kennungen nie ändern, nur anhängen |
| Abschrift der App | Bestand | enthält alle eingebauten Übungen; daran erkennt der Dienst, was die App kennt |

## Implementation Details

### 1. Acht seitenlose Übungen

Angehängt in dieser Reihenfolge, in App und Vertragsdatei gleich. Die 16 alten Kennungen bleiben unverändert und gültig.

| Kennung | Name DE | Name EN | Kategorie |
|---|---|---|---|
| `builtin.seitliche-planke` | Seitliche Planke | Side Plank | core |
| `builtin.einbeiniges-kreuzheben` | Einbeiniges Kreuzheben | Single-Leg Deadlift | legs |
| `builtin.bulgarische-split-kniebeugen` | Bulgarische Split-Kniebeugen | Bulgarian Split Squats | legs |
| `builtin.quadrizeps-dehnung` | Quadrizeps-Dehnung | Quad Stretch | stretching |
| `builtin.hamstring-dehnung` | Hamstring-Dehnung | Hamstring Stretch | stretching |
| `builtin.hueftbeuger-dehnung` | Hüftbeuger-Dehnung | Hip Flexor Stretch | stretching |
| `builtin.waden-dehnung` | Waden-Dehnung | Calf Stretch | stretching |
| `builtin.schulter-dehnung` | Schulter-Dehnung | Shoulder Stretch | stretching |

**Wirkung:** wortgleich mit der heutigen Fassung „… links“. Ausnahme Schulter-Dehnung: „Dehnt die hintere Schulter und den oberen Rücken. Ideal gegen verspannte Schultern nach langem Sitzen.“ / “Stretches the back of the shoulder and the upper back. Great for tense shoulders after long periods of sitting.”

**Anleitung** (die vorhandenen Texte, ohne festgelegte Seite):

| Übung | DE | EN |
|---|---|---|
| Seitliche Planke | 1) Lege dich auf die Seite, stütze dich auf den unteren Unterarm 2) Hebe die Hüfte, bis der Körper eine gerade Linie bildet 3) Stapel die Füße übereinander oder stelle den oberen Fuß vor den unteren 4) Halte die Position. Der obere Arm kann auf der Hüfte ruhen oder nach oben gestreckt werden. | 1) Lie on your side, support on the lower forearm 2) Raise hips until body forms straight line 3) Stack feet or place top foot in front 4) Hold position. Upper arm can rest on hip or extend upward. |
| Einbeiniges Kreuzheben | 1) Stehe auf einem Bein, das andere leicht gebeugt nach hinten 2) Beuge dich in der Hüfte nach vorne, strecke das hintere Bein aus 3) Senke den Oberkörper, bis er parallel zum Boden ist (oder so weit wie möglich) 4) Kehre kontrolliert zurück. Halte den Rücken gerade und Core angespannt. | 1) Stand on one leg, the other slightly bent behind 2) Hinge at hip forward, extend the back leg 3) Lower upper body until parallel to floor (or as far as possible) 4) Return controlled. Keep back straight and core engaged. |
| Bulgarische Split-Kniebeugen | 1) Stelle einen Fuß auf eine erhöhte Fläche hinter dir (Bank, Stuhl) 2) Stehe auf dem vorderen Bein 3) Senke dich in eine tiefe Kniebeuge 4) Drücke dich über die vordere Ferse nach oben. Das vordere Knie bleibt über dem Fußgelenk. Oberkörper bleibt aufrecht. | 1) Place one foot on elevated surface behind you (bench, chair) 2) Stand on the front leg 3) Lower into deep squat 4) Push up through the front heel. Front knee stays over ankle. Upper body stays upright. |
| Quadrizeps-Dehnung | 1) Stehe auf einem Bein 2) Greife den anderen Fuß hinter dem Körper 3) Ziehe die Ferse zum Gesäß 4) Halte die Position 22-45 Sekunden. Knie zeigen nach unten, nicht nach vorne. Hüfte bleibt gerade, nicht nach vorne kippen. Optional: An einer Wand abstützen. | 1) Stand on one leg 2) Grab the other foot behind body 3) Pull heel toward glutes 4) Hold 22-45 seconds. Knee points down, not forward. Hips stay straight, don't tilt forward. Optional: support against wall. |
| Hamstring-Dehnung | 1) Stehe aufrecht 2) Stelle einen Fuß nach vorne auf die Ferse, Zehen zeigen nach oben 3) Beuge dich in der Hüfte nach vorne, Rücken gerade 4) Halte die Position. Spüre die Dehnung in der Beinrückseite. Nicht in den Rücken gehen. Alternative: Im Sitzen mit gestrecktem Bein. | 1) Stand upright 2) Place one foot forward on heel, toes pointing up 3) Hinge forward at hip, back straight 4) Hold position. Feel stretch in back of leg. Don't round back. Alternative: seated with extended leg. |
| Hüftbeuger-Dehnung | 1) Gehe in einen Ausfallschritt 2) Senke das hintere Knie zum Boden (auf Matte oder Handtuch) 3) Schiebe die Hüfte nach vorne, bis du eine Dehnung in der Hüfte des hinteren Beins spürst 4) Halte die Position. Oberkörper bleibt aufrecht. Optional: Arme nach oben strecken für intensivere Dehnung. | 1) Step into lunge 2) Lower the back knee to floor (on mat or towel) 3) Push hips forward until you feel stretch in the hip of the back leg 4) Hold position. Upper body stays upright. Optional: extend arms overhead for deeper stretch. |
| Waden-Dehnung | 1) Stelle dich vor eine Wand 2) Bringe ein Bein nach vorne (gebeugt) 3) Strecke das andere Bein nach hinten, Ferse am Boden 4) Lehne dich zur Wand und spüre die Dehnung in der hinteren Wade. Ferse bleibt am Boden. Für Soleus (tiefer): Hinteres Knie leicht beugen. | 1) Stand facing a wall 2) Bring one leg forward (bent) 3) Extend the other leg back, heel on floor 4) Lean toward wall and feel stretch in the back calf. Heel stays on floor. For soleus (deeper): slightly bend back knee. |
| Schulter-Dehnung | 1) Stehe oder sitze aufrecht und führe einen Arm quer vor die Brust 2) Ziehe ihn mit der anderen Hand sanft am Oberarm näher heran 3) Halte die Schulter tief, weg vom Ohr 4) Halte 20 bis 30 Sekunden und atme ruhig weiter. | 1) Stand or sit tall and bring one arm across your chest 2) Gently pull it closer with your other hand on the upper arm 3) Keep the shoulder low, away from your ear 4) Hold for 20 to 30 seconds and keep breathing calmly. |

**Sichtbare Folge:** Die acht Namen stehen auch in der Übungsauswahl der App, zusätzlich zu den Paaren. Ohne das stünde beim Bearbeiten eines gelieferten Workouts „Eigene Übung…“ statt des Namens.

### 2. Klang am Seitenwechsel

Gilt für den Schalter „Beide Seiten“ und für Lieferungen, nach Zeit und nach Wiederholungen („Fertig“).

| Zeitpunkt | Klang |
|---|---|
| letzte 3 s der ersten Seite | keiner (heute `countdown-transition`) |
| Ende der ersten Seite | `kurz` |
| Wechselzeit, ab 5 s minus Länge von `auftakt` (rund 3 s) | `auftakt`, endet genau zum Beginn der zweiten Seite |
| Ende der zweiten Seite | wie heute: `countdown-transition` ab 3 s vor Ende, bei Wiederholungen nichts |

- `SideStepTiming.countdownBeepDue` meldet für `.right` nichts, wenn die Übung zwei Seiten hat. Einseitige Übungen bleiben unverändert.
- `beginSide(.switching)` spielt `kurz` und plant `auftakt` über das vorhandene `schedule`, damit Anhalten, Beenden und Verlassen ihn verwerfen.
- Reine Rechenhilfe für die Planung: Restzeit der Wechselzeit minus Länge des Auftakts; ist die Restzeit kürzer als der Auftakt, wird nichts geplant.
- **Anhalten in der Wechselzeit:** Klänge stoppen. Beim Fortsetzen wird `auftakt` mit der Restzeit neu geplant. Hatte er schon begonnen, spielt er nicht noch einmal. `kurz` wird nie wiederholt.
- Die Ansage „Seite wechseln“ (nur bei „Übungsnamen ansagen“) bleibt unverändert.

### 3. Dienst

- **Katalogliste (`catalog`):** Steht zu einem Paar `builtin.X-links`/`builtin.X-rechts` auch `builtin.X` in derselben Liste, entfallen die beiden Einträge des Paares. Eigene und gelieferte Übungen sind nie betroffen.
- **Ältere App:** Ihre Abschrift enthält die seitenlosen Einträge nicht, also sieht Claude dort weiter die Paare, und jede Lieferung bleibt annehmbar. App und Dienst können damit in beliebiger Reihenfolge ausgeliefert werden. Ohne jede Abschrift gilt der Katalog des Dienstes mit den seitenlosen Einträgen.
- **`show` und Zählung in `overview`:** unverändert, alte Kennungen werden weiter gefunden.
- **Prüfung:** Lieferungen mit alten Kennungen bleiben gültig.
- **Erklärung** im Bauplan (`forms`, Programm) und in der Schrittbeschreibung, sinngemäß: „Einseitige Übungen (eine Körperseite nach der anderen) als einen Schritt mit bothSides: true liefern, nie als zwei Schritte links und rechts; workSeconds und reps gelten je Seite, den Wechsel von 5 s macht die App selbst.“

### 4. Klangprotokoll für Tests

Prüf-Element `workout.training.sounds` (nur mit `enable-testing`, über `.probeOnly()` und `.testProbe(_:)`), Wert: gespielte Klänge in Reihenfolge, je `<klang>@<seite>`, durch Komma getrennt (z. B. `kurz@switching,auftakt@switching,countdown-transition@left`).

## Expected Behavior

- **Input:** Claude liefert ein Programm mit `exerciseId: "builtin.seitliche-planke"`, `workSeconds: 10`, `bothSides: true`.
- **Output:** Die App zeigt „Seitliche Planke“ als eine Übung: rechts 10 s, „Seite wechseln“ 5 s, links 10 s; am Ende der rechten Seite ein kurzer Ton, das Startsignal endet zum Beginn der linken.
- **Side effects:** Übungsauswahl und Abschrift führen acht Übungen mehr. Keine neuen Berechtigungen, keine neuen gespeicherten Einstellungen, keine neuen Audiodateien.

## Acceptance Criteria

- **AC-1:** Given die Lieferprobe `zusatz-s1-seitenwechsel.json` mit seitenlosen Übungen und `bothSides: true` (nach Zeit und nach Wiederholungen) / When die App sie ohne Zutun annimmt und abspielt / Then läuft jede Übung als rechts, 5 s „Seite wechseln“, links unter ihrem Namen ohne Seite. Das ist der erste rote Test.
- **AC-2:** Given eine Zeitübung mit zwei Seiten / When die erste Seite abläuft / Then spielt `countdown-transition` dort gar nicht, und genau am Ende spielt einmal `kurz`.
- **AC-3:** Given die Wechselzeit von 5 s ohne Anhalten / When sie läuft / Then spielt genau einmal `auftakt`, geplant auf 5 s minus seine Länge, sodass er zum Beginn der zweiten Seite endet.
- **AC-4:** Given eine Zeitübung mit zwei Seiten / When die zweite Seite noch 3 s hat / Then spielt `countdown-transition` genau einmal wie bisher.
- **AC-5:** Given eine Übung nach Wiederholungen mit zwei Seiten / When auf der ersten Seite „Fertig“ getippt wird / Then folgen `kurz` und `auftakt` wie bei einer Zeitübung, und `countdown-transition` spielt nie.
- **AC-6:** Given die Wechselzeit vor Beginn des Auftakts / When angehalten und später fortgesetzt wird / Then spielt während des Anhaltens nichts, und `auftakt` spielt danach genau einmal passend zur Restzeit.
- **AC-7:** Given die Restzeit der Wechselzeit ist kürzer als der Auftakt / When fortgesetzt wird / Then wird kein weiterer Auftakt geplant, und `kurz` wird nicht wiederholt.
- **AC-8:** Given die Wechselzeit läuft / When das Training beendet oder verlassen wird / Then spielt der geplante Auftakt nicht mehr.
- **AC-9:** Given eine einseitige Übung und Core Circuit / When sie ablaufen / Then sind Schritte, Dauer und Klänge unverändert, `kurz` kommt nicht vor.
- **AC-10:** Given App-Datenbank und `builtin-exercises.json` / When beide verglichen werden / Then haben beide 75 Einträge in gleicher Reihenfolge mit gleicher Kennung, gleichem Namen und gleicher Kategorie, und die ersten 67 sind unverändert.
- **AC-11:** Given die acht neuen Übungen / When Name, Wirkung und Anleitung auf Deutsch und Englisch angezeigt werden / Then entsprechen sie wörtlich den Tabellen dieser Spec.
- **AC-12:** Given eine Abschrift mit den seitenlosen Übungen / When Claude die Übungen auflistet oder sucht / Then erscheinen die acht seitenlosen Einträge und keiner der 16 Paar-Einträge.
- **AC-13:** Given eine Abschrift einer älteren App ohne seitenlose Übungen / When Claude die Übungen auflistet / Then erscheinen alle 16 Paar-Einträge und keine seitenlose Übung.
- **AC-14:** Given ein Programm mit alten Kennungen „… links“/„… rechts“ / When es geliefert, aktualisiert oder mit `show` gelesen wird / Then wird es angenommen und gefunden wie bisher.
- **AC-15:** Given Bauplan und Werkzeugbeschreibung für Programme / When Claude sie liest / Then steht dort, dass einseitige Übungen ein Schritt mit `bothSides: true` sind, dass Dauer und Anzahl je Seite gelten und dass die App den Wechsel selbst macht.
- **AC-16:** Given die fünf Sätze der Gegenprobe aus der Analyse, je zwei Läufe gegen den Prüfdienst / When das Modell sie beantwortet / Then nutzen alle angenommenen Lieferungen für einseitige Übungen `bothSides: true` und keine enthält eine Kennung auf `-links` oder `-rechts`. Protokoll in `DOCS/probe/protokoll-seitenwechsel.md`.
- **AC-17:** Given ein geliefertes Workout mit seitenloser Übung / When es in der App bearbeitet wird / Then zeigt die Übungsauswahl den Namen der Übung und nicht „Eigene Übung…“.

## Test Plan

### Automated Tests (TDD RED)

- [ ] AC-1: `KetteWorkoutTests` und `KetteWorkoutUITests`, eingespeist per `uitest-claude-apply`; heute rot, weil die App die Kennung ablehnt
- [ ] AC-2, AC-4, AC-9: `WorkoutSidesTests` (`countdownBeepDue` je Seite; der bisherige Test `testSideStepKeepsCountdownBeep` verlangt den Ton auch rechts und wird nach dieser Spec geändert)
- [ ] AC-3, AC-6, AC-7: `WorkoutSidesTests` (Planungshilfe: 5 s, Restzeiten über, gleich und unter der Länge des Auftakts)
- [ ] AC-2 bis AC-6, AC-8, AC-9: `WorkoutSidesUITests` über `workout.training.sounds`
- [ ] AC-10, AC-11: `ExerciseCatalogTests`, `WorkoutSpracheTests`
- [ ] AC-12 bis AC-15: `server/test/mcp-read.test.ts`, `server/test/kette-workout.test.ts`
- [ ] AC-16: Modell-Läufe gegen den Prüfdienst
- [ ] AC-17: `WorkoutPhaseMigrationTests` (Auswahl enthält die Kennung)

Alle Simulatorläufe ohne Ton und unter den rechnerweiten Sperren. Kein Test auf Geräten des PO.

## Definition of Done

- [ ] Alle Kriterien AC-1 bis AC-17 belegt, jeder Test vorher rot gesehen
- [ ] Unit-Suite, betroffene UI-Tests, Dienst- und Vertragstests grün (`Executed N tests`, N ≥ 1)
- [ ] Ablauf im Simulator als Nutzer durchgespielt: Lieferprobe starten, Wechsel ansehen, anhalten, fortsetzen
- [ ] Vertrag, Wirkungstabelle und `openspec/specs/features/workouts.md` fortgeschrieben
- [ ] Dienst ausgerollt, #341 mit Ergebnis kommentiert

## Alternativen (verworfen)

- **Weg B, App fügt Paare zusammen:** wirkt auch auf den Bestand, ändert aber Core Circuit und kippt die Entscheidung aus #166.
- **Weg C, nur Klang:** Workouts von Claude hätten weiter meist keinen Seitenwechsel.
- **Seitenlose Namen nur im Dienst übersetzen:** Die App zeigte „Seitliche Planke links“ zusammen mit „Rechte Seite“.
- **Glocke oder nur Startsignal als Wechselklang:** vom PO verworfen.

## Known Limitations

- Schon gelieferte Workouts behalten zwei Einzelübungen, bis Claude sie neu liefert.
- Auf Hennings iPhone wirkt die Änderung erst mit der neuen App-Fassung, nachdem sie einmal geöffnet wurde.

## Changelog

- 2026-12-20: Erste Fassung
