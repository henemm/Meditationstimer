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

## Schritt 1 (Verständnis, PO-Freigabe „stimmt“ 2026-12-05)
Wortlaut und PO-Antworten stehen als Kommentar in #209.

## Analysis: Schritt 2 Rückschau (2026-12-05, wartet auf PO-Freigabe)

Maßstab: K1–K7 aus Schritt 1, dazu die PO-Präzisierung vom 05.12. (je Bereich Meditation, Workout, Habits ein fester Rahmen, den Claude per Beschreibung füllt). Belege aus Code, Vertrag und Dienst gelesen und stichprobenhaft gegengeprüft; die genannten Tests existieren, wurden für die Rückschau aber nicht neu ausgeführt. Pfade: `iOS/` = `Meditationstimer iOS/`.

### Gesamturteil
Von den elf gebauten Schritten kann Claude heute keinen einzigen liefern; nur einer (Sperrbildschirm im Workout) erfüllt das Ziel, weil er ohne Zutun für jedes Workout gilt. Die Abspieler können mehr als vorher und der Bestand ist unversehrt, aber sieben Schritte haben Bearbeiten-Oberflächen in der App gebaut statt des Lieferwegs, und für Meditation gibt es gar keinen Rahmen, den Claude füllen könnte.

### Was Claude heute liefern kann (Ausgangslage aller Urteile)
- Lieferarten: Übung, Workout-Programm, Atemübung, Erinnerung, Challenge, Tracker, Rücknahme (`Contracts/schema/delivery-v1.schema.json:133-141`, `server/src/mcp.ts:86`). **Keine Art für Meditation, keine für einen Ablauf.**
- Atemübung: Name, Symbol, Beschreibung, vier Zeiten, Runden; jedes weitere Feld wird abgelehnt (`schema:388-452`, `server/src/mcp.ts:80-84`, `iOS/Models/ClaudeApply.swift:197-199`).
- Workout-Schritt: Übung, Arbeitszeit, Pause, Hinweis; `reps` wird ausdrücklich abgelehnt mit dem Rat „gehört in den Hinweis“ (`Contracts/validator/src/index.ts:115`, `Contracts/deliveries/invalid/unknown-field-step.json:34-38`).
- Challenge-Tag: Text, Tageszeit, Zusatzfrage; kein `kind` (`Contracts/validator/src/challenge.ts:28`).

### Urteil je Schritt

| Schritt | K1 Claude liefert | K2 kein Zutun | K4 Raster | K6 Bestand | K7 keine neue Oberfläche | Urteil |
|---|---|---|---|---|---|---|
| G1 Ablauf-Modell #161 | nein | – | teils | ja | ja | nur teilweise |
| G2 Atem-Abschnitte #162 | nein | nein | ja | ja | **verletzt** | nur teilweise |
| G3 Halten bis Tippen #163 | nein | nein | ja | ja | **verletzt** | nur teilweise |
| G4 Atmender Kreis #164 | nein | nein | ja | ja | **verletzt** | nur teilweise |
| G5 Wiederholungen #165 | nein (aktiv abgelehnt) | nein | ja | ja | **verletzt** | nur teilweise |
| G6 Seitenwechsel #166 | nein | nein | ja | ja | **verletzt** | nur teilweise |
| G7 Intervallglocken #167 | nein (keine Lieferart) | nein | nein | ja | **verletzt** | Abweichung |
| G8 Einstiegstext #168 | nein (keine Lieferart) | nein | nein | ja | **verletzt** | Abweichung |
| G9 Sperrbildschirm Workout #169 | nicht nötig | ja | ja (nur Workout) | ja | ja | zielgerecht |
| G10 Frage mit Notiz #170 | nein (Dienst lehnt ab) | ja, aber Löschen fehlt | ja | ja | ja | nur teilweise |
| G19 Format v2 + Abgleich #179 | bewirkt noch nichts | – | – | ja | ja | nur teilweise |

K3 (Probe mit einem nie dagewesenen Inhalt nur über die Beschreibung) ist bei keinem Schritt möglich, weil K1 fehlt; am nächsten kommt G10 (Test speist eine Lieferung ein). K5 (feste Darstellung) ist bei G2–G6, G9, G10 auf der Abspielseite erfüllt.

**G1 Ablauf-Modell.** Neu: eine gemeinsame Beschreibung für Schritte, Runden, Abschnitte (`iOS/Models/FlowSpec.swift:35-60`). Es ist eine Lese-Brücke aus den alten Daten, nicht das Format, das Claude füllt (`FlowSpec.swift:5-7`); in Vertrag und Dienst kommt es nicht vor. Nur der Atem-Abspieler spielt danach ab (`iOS/Tabs/AtemView.swift:573,706`); die Workout-Brücke hat außerhalb der Tests keinen Aufrufer, die Meditation nutzt sie nur für Glockenzeiten (`iOS/Tabs/MeditationTab.swift:472`). Bestand: `FlowSpecBridgeTests.testAC5_AltJsonAtem`, `testAC6_AltJsonWorkout`, Golden-Tests je Vorgabe. Beitrag zum gemeinsamen Rahmen: Ansatz richtig, aber nur für Atem wirksam und falsch herum gebaut (App liest Altes, statt Neues anzunehmen).

**G2 Atem-Abschnitte.** Neu: eine Atemübung aus bis zu fünf Teilen mit eigenem Muster (`AtemView.swift:81,152-167`, Abspieler `:42-57`). Deckt mehrere Arten ab (Aufwärmen + Hauptteil, Runden mit Wechsel, Ausklang). Erreichbar nur über den neu gebauten Editor (`AtemView.swift:1130-1209`, Commit #190). Lieferung kennt `sections` nicht; eine Aktualisierung durch Claude baut die Übung ohne Abschnitte neu (`ClaudeApply.swift:197-202`). Tests: `BreathSectionsTests`, `AtemSectionsUITests`; Bestand `testAC1_AltJsonOhneSectionsIstNil`.

**G3 Halten bis Tippen.** Neu: ein Teil endet erst auf Tipp, mit Halte-Uhr (`AtemView.swift:159,180-188`). Deckt Atemanhalten nach Wim Hof, Anhalte-Tabellen, freies Halten. Nur über neuen Knopf im Editor (`AtemView.swift:1144-1152`, #192); `untilTap` kommt in Vertrag, Dienst und Annahme nicht vor. Tests: `BreathSectionsTests.testAC6_163_TippSchrittEndetNieVonSelbst`, `AtemSectionsUITests.test_AC8_163_…`; Bestand `testAC1_163_AltJsonOhneUntilTapIstNil`.

**G4 Atmender Kreis.** Neu: zweite feste Darstellung der Atemübung (`AtemView.swift:62,83,769-816`). Passt zu „Claude wählt aus Vorgaben“, aber die Wahl trifft Henning im Editor (`AtemView.swift:1051-1060`, #194); eine neue Atemübung von Claude hat immer Ringe (`BreathCircleTests.testAC15_neueClaudeVorgabeHatKeinDisplay`). Bestand: `testAC1_altJsonOhneDisplayDekodiertMitNil`.

**G5 Wiederholungen + „Fertig“.** Neu: Übung nach Anzahl statt Zeit, endet auf „Fertig“ (`iOS/Tabs/WorkoutProgramsView.swift:229,686-699,2105-2125`). Deckt Kraftübungen aller Art. Nur über neuen Umschalter im Editor (`:1970-1983`, #198). Der Vertrag weist `reps` aktiv zurück (siehe oben); die Annahme baut Schritte ohne Wiederholungen (`ClaudeApply.swift:177-178`). Tests: `WorkoutRepsFinishGateTests`, `WorkoutRepsUITests`; Bestand `WorkoutPhaseMigrationTests.testLegacyPhaseWithoutRepsDecodes`.

**G6 Seitenwechsel.** Neu: rechts, Wechselzeit, links mit Ansage (`WorkoutProgramsView.swift:231,2129-2167,1363-1371`). Deckt Dehnungen, einbeinige und einarmige Übungen. Nur über neuen Schalter im Editor (`:1993-1994`, #200); in Vertrag und Dienst nicht vorhanden. Tests: `WorkoutSidesTests`, `WorkoutSidesUITests`; Bestand `testLegacyPhaseWithoutBothSidesDecodes`.

**G7 Intervallglocken.** Neu: Glocke alle N Minuten mit Marken am Ring (`iOS/Models/IntervalBells.swift:11-31`, `MeditationTab.swift:460-473`). Es ist eine Einstellung der einen offenen Meditation (`MeditationTab.swift:36`, Menü `:435-451`, #199). Gespeicherte oder benannte Meditationen gibt es nicht, eine Lieferart für Meditation auch nicht. Der Baustein wäre in einem Meditations-Rahmen brauchbar; gebaut wurde ein Schalter. Tests: `IntervalBellsTests`, `IntervalBellsUITests`.

**G8 Einstiegstext.** Neu: ein Satz, den Henning eintippt und der in der Sitzung statt des Titels steht (`iOS/Models/IntroText.swift:11-22`, `MeditationTab.swift:41,391-419,640-651`, #203). Gleiche Lage wie G7: Einstellung statt Inhalt, kein Lieferweg, ein Einzelfall. Tests: `IntroTextTests`, `IntroTextUITests`.

**G9 Sperrbildschirm im Workout.** Neu: Sperrbildschirm zeigt Übung, Seite, „12×“ und Zeit (`WorkoutProgramsView.swift:816-823,2171-2194`, `MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift:352-398`). Gilt ohne Einstellung für jedes Programm, auch für ein von Claude geliefertes, weil es derselbe Abspieler ist (`ClaudeApply.swift:183`; aus dem Code geschlossen, nicht durch einen Lauf belegt). Nur Workout; Atem und Meditation fehlen (#202). Tests: `LiveStepFieldsTests`, `LiveActivityStepUITests`; Bestand `LiveActivityContentStateTests.testContentState_decode_withoutStepFields_backwardCompatible`.

**G10 Frage mit Notiz.** Neu: ein Challenge-Tag kann eine Frage mit Notizfeld sein, auf der Heute-Karte und im Kalender (`iOS/Tracker/ChallengeTodayCard.swift:106-181`, `iOS/Views/DayDetailSheet.swift:156-157,464-470`). App-Seite ist richtig herum gebaut: ohne Editor, per eingespeister Lieferung geprüft (`ChallengeHeuteKarteUITests.testQuestionDayShowsHeaderQuestionNoteField` u. a.). Aber der Dienst lehnt `kind: question` ab (`Contracts/validator/src/challenge.ts:28`), Claude kann also keine Frage schicken (offen: #183, #185). Zusätzlich: Eine Challenge kann Henning in der App weder löschen noch beenden; sie verschwindet nur nach Ablauf oder durch Rücknahme von Claude (`ClaudeApply.swift:207-236`, kein Löschweg in `iOS/Tracker`, `iOS/Views`). Bestand: `ClaudeChallengeAnnahmeTests.testKindMissingReadsAsImpulse`.

**G19 Format v2 + Abgleich.** Gebaut: Der Prüfer nimmt die Kennung „/2“ an, der Dienst gibt nur Lieferungen heraus, deren Fassung die App meldet (`Contracts/validator/src/index.ts:21,59`, `server/src/app-routes.ts:128-133`). Fassung 2 hat denselben Inhalt wie Fassung 1, die Werkzeuge schreiben weiter „/1“ (`server/src/write-tools.ts:111`), und die App meldet ihre Fassung gar nicht (kein `X-Delivery-Formats` in `iOS/Claude/ServiceClient.swift`). Eine neue Fähigkeit ist dadurch nicht entstanden.

### Beitrag je Bereich
- **Meditation:** kein Rahmen. Eine offene Meditation mit Einstellungen; G7 und G8 sind zwei weitere Einstellungen. Nichts davon ist beschreibbar.
- **Workout:** Rahmen vorhanden (Programm aus Schritten, ein Abspieler, Sperrbildschirm). G5, G6, G9 erweitern den Abspieler sinnvoll; die Beschreibung von Claude kennt davon nichts.
- **Atem:** wie Workout. G2–G4 erweitern den Abspieler; die Beschreibung kennt davon nichts. Ob Atem ein eigener Bereich ist oder zu Meditation gehört, ist offen.
- **Habits:** am weitesten (Tracker und Challenge kommen schon von Claude). G10 ist die Hälfte; mehrstufige Challenges und Ziel-Stufen bietet der Dienst Claude an, die App lehnt sie aber noch ab (`iOS/Models/ClaudeDelivery.swift:251-260`, `server/src/mcp.ts:98`).

### Was daraus folgt (für Schritt 3, noch keine Entscheidung)
1. Die Abspiel-Fähigkeiten aus G2–G6, G9, G10 bleiben brauchbar; es fehlt je Bereich die Beschreibung, mit der Claude sie setzt.
2. Die sieben neuen Bearbeiten-Oberflächen (G2–G8) widersprechen K7. Ob sie bleiben oder zurückgebaut werden, entscheidet der PO mit dem Konzept.
3. Meditation braucht zuerst einen Rahmen (benannte Meditationen als Inhalt), bevor Glocken und Text einen Platz haben.
4. Löschen von Challenges in der App fehlt (K2).
5. Widerspruch im Bestand: Der Dienst sagt Claude Fähigkeiten zu (Stufenpläne), die die App nicht annimmt.

## Analysis: Schritt 3 Konzept je Bereich (2026-12-05, wartet auf PO-Freigabe)

**Von Claude lieferbar: noch nein** (Entwurf, nichts Neues gebaut). Entwurfsseite: `DOCS/artifacts/konzept-160-app-nach-umbau/index.html`, Bilder je Abschnitt hell/dunkel unter `img/`; Zusatz https://claude.ai/artifact/8n7StLm8EZHyngQexKvU3A. Wortlaut und Bilder stehen als Kommentar „Schritt 3“ in #209.

### Kern
Drei Bereiche, je ein fester Rahmen, den Claude per Beschreibung füllt. Atem gehört zu Meditation (schon heute derselbe Reiter, derselbe Abspieler).
- **Meditation:** Folge von Abschnitten. Je Abschnitt: Stille oder Atemtakt · Ende nach Zeit/Runden/Tippen · Titel und Satz (neu) · Bild Symbol/Pfeile/Kreis · Glocke am Anfang/alle N min, Schlussgong ja/nein. Sitzung: Name, Symbol, Beschreibung, Wiederholen. Rahmen = Abspieler der Atemübung (Name, „Abschnitt x von y · Titel“, Ring, Satz, Beenden) plus eine Liste „Meditationen“. Beispiele: Zazen 25, Wim-Hof-Runden, Körperreise am Abend, Box Breathing (Bestand).
- **Workout:** Teile (neu) → Runden → Schritte. Je Schritt: Übung (Katalog oder von Claude) · Ende nach Zeit oder Wiederholungen · Seiten · Pause · Hinweis. Beispiele: Tabata klassisch (heute lieferbar), Kraft zu Hause, Hüfte öffnen.
- **Gewohnheiten:** eine Karte unter „Heute“. Bausteine: Antwort (Abschließen, Zahl, Stufen/Skala, Notiz, füllt sich selbst) · Erfüllt-Regel · Rhythmus (täglich, N×/Woche) · Verlauf (dauerhaft, bis 6 Stufen) · Text des Tages (keiner, fest, je Tag Impuls/Frage). Dauerhafte Tracker ohne Tagestext bleiben Zeilen. Beispiele: Abendrückblick, Meditation einüben, Schlaf-Check, Kraft dreimal die Woche, Wasser (heute lieferbar).
- **Quer:** Erinnerung als Angabe an jedem Inhalt; Kalender unverändert; „füllt sich selbst“ als einzige Brücke; Löschen/Beenden für alles Gelieferte; Sperrbildschirm für jede Sitzung.
- **Draußen:** gesprochene Anleitung (später: Satz vorlesen, Sprachausgabe gibt es im Workout), Musik, Messung, Gewichte mitschreiben, Strecke/Video, Health-Werte, Fotos/Teilen.

### Fakten aus dem Bestand (für die Spec)
- Vertrag v1: kein reps/bothSides (Programm), keine sections/untilTap/display (Atem), kein `kind` am Impuls; mehrstufige und Ziel-Challenges (`goal` meditation/workout Minuten, tracker) sind im Vertrag gültig, die App lehnt sie ab (`ClaudeDelivery.swift:252-260`).
- `FlowStep` hat `text`/`say`/`untilTap`/`reps`/`side`; `text`/`say` liest kein Abspieler. Sprachausgabe nur im Workout (`speakExerciseNames`).
- Meditation: keine benannten Sitzungen; Gongs fest (`takt`, `gong-dreimal`, `gong-ende`).

### Gebautes
G1 umdrehen (wird das Format, das Claude füllt) · G2–G6 Bausteine, Beschreibung fehlt · G7/G8 werden Bausteine je Abschnitt · G9 Teil des Rahmens · G10 Baustein der Karte · G19 wird mit Schritt 1 wirksam. Bearbeiten-Oberflächen G2–G8: Empfehlung einfrieren, Alternative Rückbau (~2 Runden).

### Offene Schritte
G9b bleibt, weiter gefasst · G13+G22+G24 zusammenlegen (Antwort Skala, ohne Anlegen in der App) · G15 bleibt · G16 neu anlegen (#172/#176 beide zu) · G17 bleibt · G18+G26+G27 zusammenlegen, Auswahlliste entfällt · G20/G21 je Bereich neu schneiden · G23/G25 gehen auf · G11/G14 bleiben zu.

### Neuer Zuschnitt (11 Schritte, jeder mit Lieferprobe, App und Dienst im selben Schritt)
1 Workout Wdh./Seiten/Teile („Kraft zu Hause“) · 2 Atem Teile/Halten/Kreis („Wim-Hof-Runden“) · 3 Löschen/Beenden · 4 benannte Meditation, Stille mit Glocken („Zazen 25“) · 5 Satz je Abschnitt („Körperreise“) · 6 Karte Frage und Skala · 7 Stufen · 8 füllt sich selbst · 9 N×/Woche · 10 Erinnerung an jedem Inhalt · 11 Sperrbildschirm jede Meditation.

### Alternativen
A drei Rahmen (empfohlen, 11 Schritte; ersetzt in ADR 0001 die vier Grundformen quer durch drei Bereiche, Plan/Anstoß werden Angaben) · B beim Erreichten bleiben (Schritte 1, 2, 3, 6) · C jetzt aufhören · D ein Baukasten für alles (bisheriger Weg, 14 offen) · E freie Seiten von Claude (kippt K5).

### Offene PO-Entscheidungen
1. Weg A / B / Korrektur. 2. Bearbeiten-Oberflächen einfrieren oder zurückbauen. 3. Eine Liste „Meditationen“ samt Atemübungen oder zwei Listen.

Nach Freigabe: ADR 0001 neu fassen, Epic #160 und Issues anpassen. Vorher nichts ändern.

### PO-Entscheidungen zu Schritt 3 (05.12.2026)

- **Bearbeiten-Oberflächen aus G2 bis G8:** einfrieren. Sie bleiben, wie sie sind, bekommen nichts Neues; neue Bausteine nur über Claude.
- **Liste im Reiter Meditation:** eine Liste „Meditationen“, in der Atemübungen und neue Meditationen gemeinsam stehen.
- **Weg (A drei Rahmen / B beim Erreichten bleiben / C aufhören):** noch offen. Henning hatte die Entwurfsseite beim Fragen nicht vor Augen („wonach soll ich entscheiden? Wolltest du mir etwas zeigen?“); er sieht sie sich erst an.

### Schritt 3 freigegeben: Weg A (PO, 05.12.2026)

Henning hat nach Ansicht der Entwurfsseite Weg **A, drei Rahmen** gewählt (Antwort „A“). Verworfen: B (beim Erreichten bleiben), C (aufhören), D (ein Baukasten für alles, bisheriger Weg), E (freie Seiten von Claude). Dazu gelten: Bearbeiten-Oberflächen aus G2 bis G8 einfrieren; eine Liste „Meditationen“ samt Atemübungen.

Neue sichtbare Texte laut Entwurf: Überschrift „Meditationen“ (ersetzt „Atemübungen“ im Reiter Meditation); im Abspieler „Abschnitt x von y · <Titel>“ für jede Meditation; im Workout-Abspieler „<Name des Teils> · Runde x / y“; auf der Karte „Stufe x von y · Tag x von y“, „x von y diese Woche“, „füllt sich von selbst“.

Als Nächstes (noch nicht getan): ADR 0001 neu fassen (drei Bereiche mit je einem Rahmen; Plan und Erinnerung als Angaben an einem Inhalt), danach Epic #160 und seine Issues auf den Zuschnitt in elf Schritten umstellen (Tabelle im Kommentar „Schritt 3“).

## Stand nach Phase 3 (05.12.2026): Spec freigegeben (Ampel grün, automatisch)

Spec `DOCS/specs/features/konzept-209-app-nach-umbau.md`, Briefing `DOCS/briefings/konzept-209-app-nach-umbau.md`. Nächster Schritt: `/40-tdd-red #209` (Prüfskript `Scripts/test-konzept-209.sh` schreiben, rot zeigen).

Hinweise der Spec-Prüfung, die beim Schreiben der Schritt-Issues zu beachten sind (keine Fehler der Spec, sie bleibt unverändert, sonst wird das Briefing ungültig):
- S6: setzt auf der Vorarbeit #173 auf, die nicht auf main liegt; im Issue unter „Vorarbeit“ und „Abhängigkeiten“ nennen. Lieferprobe = nur „Schlaf-Check“; „Abendrückblick“ (Frage-Tage) ist ein zweiter Test.
- S3: Beispiele für gelieferte Atemübung/Programm/Erinnerung betreffen Inhalte, die es heute schon als Lieferart gibt (v1); Lieferprobe bleibt die Challenge.
- #173 trägt einen aktiven Claim einer anderen Sitzung (geprüft 05.12.); vor dem Umformulieren per SendMessage klären. Alle übrigen offenen Epic-Issues sind frei.
- Tab der Vorgängerin (wC:t18) war schon geschlossen.
