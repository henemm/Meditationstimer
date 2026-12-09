# Zweite rote Phase #233 – Beleg (2026-12-07, Lauf 19:26–21:21 MEZ)

| Klasse | grün | rot |
|---|---|---|
| ChallengeBeendenUITests | 0 | 5 |
| ChallengeHeuteKarteUITests | 17 | 2 |
| ChallengeQuelleUITests | 4 | 3 |
| ChallengeStufenUITests | 3 | 1 |
| ClaudeGewohnheitUITests | 0 | 9 |
| DayDetailHabitsUITests | 0 | 3 |
| Editor-testEditorSheetShowsHealthKitToggleForCompatibleTracker | 0 | 1 |
| Editor-testEditorSheetShowsHistoryLink | 0 | 1 |
| Editor-testEditorSheetShowsIntegrationToggles | 0 | 1 |
| HabitStripUITests | 0 | 5 |
| KarteFrageSkalaUITests | 9 | 5 |
| KetteGeruestUITests | 2 | 4 |
| KetteKarteUITests | 15 | 12 |
| KetteStufenplanUITests | 10 | 0 |
| KetteZielStufeUITests | 10 | 4 |

Summe UI: 56 rot in 14 Läufen; KetteStufenplanUITests komplett grün (App kann den Stufenplan schon, nicht als RED registriert).
Dienst: 1180 Tests, 31 rot (red2-dienst.txt). Umfang-Skript: 129 Fehlschläge (red2-umfang.txt).
Unit-Suite: 1096 Tests, 0 Fehler – die neuen Unit-Tests starten grün, weil die App das Verhalten schon hat (nicht als RED registriert).

## Ursachen der roten UI-Tests (alle fehlendes Verhalten, kein Testfehler)
- Paar-Dateien fehlen: zusatz-s6-bestand-{zaehler,ja-nein,stufen,bewusstsein,vermeiden}, zusatz-s8-tracker-claude (ClaudeGewohnheit, HabitStrip, DayDetailHabits, Editor, KetteGeruest, KetteZielStufe)
- Varianten/Schlüssel fehlen in Paaren: s3 (beschreibung-andere, impuls-text-andere, nachfrage, update, withdraw), s6-schlaf-check (art-notiz, text-andere)
- Kennungen/Werte in der App fehlen: challengeMenuEnd_<id>, challengeStartsOn, challengeDoneState, Ziel-Zeile (Quelle meditation:/workout:/Tracker), Wertzeile „filled“
- Test-Helfer noch Stubs (laut Spec Teil der Umsetzung): ChainDelivery.Item.withdrawalJSON, listsAreParallel, allFiles; Aufräumen im Aufbau von KetteUITestCase
