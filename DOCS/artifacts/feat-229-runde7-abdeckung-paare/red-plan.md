Stand: 989cddeb4efff995744dfdc0cf5e7c8e16cc923c

# Rote Phase #229 Runde 7: Plan je Angabe (AC-47)

Zahl: Die Tabelle führt 36 Zeilen mit `offen, Runde 7`; mit der neuen Zeile `reminder.withdraw` sind es die 37 Angaben, die fest im
Prüfskript `Tests/release/test-wirkungstabelle.sh` stehen (`AC47`). Weg: W = Wirkungstest aus einem Paar (Variante mit genau diesem
`change.path`), A = Ablehnung per Diensttest (Wert aus einem Paar geändert), V = Vermerk. "vorhanden" = Variante mit diesem Pfad liegt
schon im Paar; der genannte Test benutzt sie, die grüne Phase stellt die Tabelle nur auf `belegt` um (und prüft, dass der Test Basis
und Variante im selben Test zeigt).

## Meditation

| Angabe | Weg | Test (neu = rot) | Variante / Prüfwert für GREEN |
|---|---|---|---|
| breath.holdInSeconds | W | neu `testFlacheEinzelzeitenWirkenEinzeln` (KetteMeditationUnitTests) | neu `halten-ein-flach` in `zusatz-s2-kreis-flach.json` (holdInSeconds 4 auf anderen Wert) |
| breath.exhaleSeconds | W | derselbe Test | neu `ausatmen-flach` (exhaleSeconds) |
| breath.holdOutSeconds | W | derselbe Test | neu `halten-aus-flach` (holdOutSeconds) |
| breath.endGong | W | neu `testSchlussgongImKlangprotokoll` (KetteMeditationKlangUITests); bisherige Tests prüfen nur die Entscheidung | Varianten `endgong-false` vorhanden (`zusatz-s4-stille-kurz.json`); Prüfwert neu: Feld `gong=<0|1>` am Wert von `atem.session.liveStep` (Zahl der Schlussgongs), bleibt bis zum Schließen stehen |
| breath.sections[].inhaleSeconds | W | neu `testAbschnittsAtemzeitenWirkenEinzeln` | neu `einatmen-laenger` in `zusatz-s2-abendatem-kreis.json` (sections.0.inhaleSeconds) |
| breath.sections[].exhaleSeconds | W | derselbe Test | `exhale-laenger` vorhanden |
| breath.sections[].holdInSeconds | W | neu `testAbschnittsHaltenWirktEinzeln` | neu `halten-laenger` in `zusatz-s2-anhalte-tabelle.json` (sections.0.holdInSeconds) |

## Workout

| Angabe | Weg | Test | Variante |
|---|---|---|---|
| program.rounds | W | vorhanden `testRundenWirken` | `runden-2` vorhanden |
| program.steps[].workSeconds | W | vorhanden `testArbeitszeitWirkt` | `arbeit-kurz` vorhanden |
| program.steps[].restSeconds | W | vorhanden `testPauseWirkt` | `pause-kurz` vorhanden |
| program.parts[].steps[].exerciseId | W | neu `testTeilUebungKommtAusDemKatalog` (WirkungRunde7WorkoutTests) | neu `teil-uebung` in `s1-kraft-zu-hause.json` (parts.1.steps.0.exerciseId) |
| program.parts[].steps[].workSeconds | W | neu `testTeilArbeitszeitWirkt` | neu `teil-arbeit` (parts.0.steps.0.workSeconds) |
| program.parts[].steps[].restSeconds | W | neu `testTeilPauseWirkt` | neu `teil-pause` (parts.0.steps.0.restSeconds) |
| program.parts[].steps[].bothSides | W | neu `testTeilSeitenwechselWirkt` | neu `teil-seiten` (parts.1.steps.2.bothSides true auf false) |
| exercise.nameEn | W | vorhanden `testNameEnWirktBeiEnglischerSprache` | `name-en` vorhanden |
| exercise.why | V | neu (Dienst) `testUebungOhneWhyWirdAbgelehnt` | Vermerk: Pflichtangabe der Lieferung, ohne Anzeige an der Übung; ohne `why` lehnt der Dienst ab |

## Gewohnheiten

| Angabe | Weg | Test | Variante / Prüfwert |
|---|---|---|---|
| challenge.title | W | vorhanden `testVarianteTitelAendertDieKarte` | `titel-andere` vorhanden |
| challenge.symbol | W | vorhanden `testVarianteSymbolAendertDieAnzeige` | `symbol` vorhanden |
| challenge.stages[].content.goal.minutes | W | vorhanden `testVarianteMinutesAendertSchwelle` | `minutes-andere` vorhanden |
| challenge.stages[].content.goal.trackerId | W | vorhanden `testZielStufeAufClaudeTrackerZeigtTrackerName` | `quelle-noalc` vorhanden |
| tracker.mode | W | neu `testModusBestimmtDieStatusanzeigeDerZeile` (ClaudeGewohnheitUITests) | neu `modus-vermeiden` in `zusatz-s6-bestand-bewusstsein.json` (mode awareness auf avoidance) |
| tracker.dailyGoal | W | vorhanden `testVarianteDailyGoalAendertZaehlerStand` | `ziel-andere` vorhanden |
| tracker.levels[].icon | W | neu `testStufenIconAendertDenKnopfDerZeile` | neu `stufen-icon-anders` in `zusatz-s6-bestand-stufen.json` (levels.0.icon) |
| tracker.joker | W | vorhanden `testJokerAendertStreakBeiGleichenEintraegen` | `mit-joker` vorhanden |
| tracker.joker.earnEveryDays | W + A | neu `testJokerEarnEveryDaysAendertDenStreakBeiGleichenEintraegen` (ClaudeTrackerWirkungTests); Ablehnung 0 und 31 neu `testJokerEarnEveryDaysAusPaarBestandStufenNullUndEinunddreissigWerdenAbgelehnt` (Dienst) | neu `joker-alle-14-tage` in `zusatz-s6-bestand-stufen.json` (`base` mit-joker, joker.earnEveryDays 14); Tabelle nennt beide Tests |
| tracker.dayStartHour | W | vorhanden `testDayStartHourVerschiebtDenTag` | `tagesstart-vier` vorhanden |
| tracker.answer.note | W | vorhanden `testVarianteNoteFalseZeigtKeinNotizfeld` | `note-false` vorhanden |
| tracker.answer.min | A | neu `testAnswerMinAusPaarSchlafCheckNullUndZweiWerdenAbgelehnt` (Dienst) | keine Variante möglich (jede Variante ist gültig); Skript prüft den Diensttest statt der Variante |
| tracker.answer.max | A | neu `testAnswerMaxAusPaarSchlafCheckSiebenUndVierWerdenAbgelehnt` (Dienst) | wie oben |
| tracker.answer.goal.minutes | W | vorhanden `testMinutenFuenfzehnGegenZwanzig` | `minuten-20` vorhanden |
| tracker.answer.goal.trackerId | W | neu `testQuelleTrackerAndererTrackerZaehltNoAlcNicht` (KarteWocheUITests) | neu `quelle-tracker-claude` in `s9-kraft-dreimal-die-woche.json` (`base` quelle-tracker, answer.goal.trackerId = `claude.<id>` eines mitgelieferten Trackers) |
| tracker.rhythm.times | W | `testZweiGegenDreiMalZeigtVonZweiGegenVonDrei` umgestellt auf Variante | neu `mal-zwei` in `s9-kraft-dreimal-die-woche.json` (rhythm.times 2, Inhalt wie `update.delivery`) |

## Erinnerung

| Angabe | Weg | Test | Variante |
|---|---|---|---|
| reminder.title | W | neu `testTitelWirktAufDieMitteilung` (ReminderWirkungRunde7Tests) | neu `titel-anders` in `s10b-zazen-25-2000.json` (title) |
| reminder.lookbackHours | W | neu `testRueckblickFensterEntscheidetUeberErledigt` | neu `lookback-kurz` (lookbackHours 12 auf 2) |
| reminder.target | W | neu `testZielOhneIstNoAlcUndOhneInhalt` | neu `ziel-ohne` (target entfernt, `remove: true`) |
| reminder.why | V | neu (Dienst) `testReminderOhneWhyWirdAbgelehnt` | Vermerk: Pflichtangabe, ohne Anzeige; ohne `why` lehnt der Dienst ab |
| reminder.withdraw (neue Zeile) | W | neu `testRuecknahmeNimmtDieErinnerungZurueck` | neu `withdraw` im Paar `s10b-zazen-25-2000.json` (Form wie bei den anderen Paaren: `input.why`, `delivery` mit `withdrawal`); neue Tabellenzeile unter Erinnerung, Zeilenzahl der Tabelle prüft das Skript |

## Weitere rote Tests

- AC-4a: `s10c pairs: delivery is built from input` (`server/test/reminder-s10.test.ts`). Kann sofort grün sein, wenn die s10c-Paare
  schon stimmen; Beleg dann die Ausgabe des Orchestrators.
- AC-4b: `testKraftFolgewocheStehtNachErledigtInDerDiagnose` (ReminderLieferungUITests). Offener Punkt für GREEN: Die Einheit des
  Programms wird per `UITEST_SEED_ITEM` (Programmkennung) geschrieben; trägt der Seed-Weg Programme nicht, braucht er sie (App-Code,
  Prüfwert) oder der Test nimmt `UITEST_SEED_KIND=workout`.
- AC-6/7/8: `KarteWocheUITests` komplett auf feste Uhr (Standard `wochenmitte2000`), `producibleDays` und `lastDays` entfernt,
  `todayIndex()` ohne `Date()`; neue Tests `testEinheitVorMitternachtZaehltFuerDenVortag` (00:05) und
  `testEinheitNachMitternachtZaehltFuerHeute` (00:30). Beide können sofort grün sein, weil die App die Regel "Tag des Beginns" schon
  hat; rot sind die Prüfskripte, bis Uhr und `Date()` bereinigt sind.
- Prüfskripte: `test-wirkungstabelle.sh` (Ablehnungen jetzt über Diensttest statt Variante), `test-229-6-paare.sh`, neu
  `test-229-7-feste-uhr.sh` (Details im Bericht).

## Abweichungen von der Spec (Befunde der roten Phase)

- Die vier Klassen mit `valid/`-Dateien (`ChallengeStufenUITests`, `ChallengeQuelleUITests`, `ChallengeBeendenUITests`,
  `KarteFrageSkalaUITests`) laden schon Paare über `ChainDelivery`; das Skript prüft sie jetzt mit und ist dort grün. Echte
  `valid/`-Leser sind `LoeschenRueckfrageUITests` (Zeilen 86 und 442), jetzt in der Dateiliste.
- Von den sieben Handtext-Dateien sind `ChallengeHeuteKarteUITests`, `ClaudeGewohnheitUITests` und `ReminderLieferungUITests` schon
  frei von Literalen; offen sind `ClaudeUebungsauswahlUITests` (3), `ClaudeKennzeichenUITests` (2), `MeditationSperrbildschirmUITests`
  (1), `WorkoutTeileUITests` (1), `LoeschenRueckfrageUITests` (4), je als Rücknahme-/Umschlag-Literale.
- `test-229-7-feste-uhr.sh` findet außer `KarteWocheUITests` die Dateien `ReminderLieferungUITests` und `RueckwegGewohnheitenUITests`
  (Seed-Start ohne `FesteUhr.anwenden`), dazu `Date()` mit Tageslogik in `KettenprobeUITestCase`, `KetteUITestCase` (Rückfall
  `referenzZeit ?? Date()`), `ReminderLieferungUITests` und `RueckwegGewohnheitenUITests`. Umstellen oder namentlich ausnehmen
  (Grund z. B. bei Rückweg: Einheiten gehen mit der echten Uhr nach Health) entscheidet die grüne Phase.
