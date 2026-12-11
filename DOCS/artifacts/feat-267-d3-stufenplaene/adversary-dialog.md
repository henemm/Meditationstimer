# Adversary-Protokoll #267 D3 (HEAD d2538f7 gegen Basis 0a2602d)

Ich habe keine Quell- oder Testdatei geändert und keinen xcodebuild-Lauf gestartet. Beide Sperren waren von fremden Läufen belegt (der UI-Lauf der Hauptsitzung).

Eigene Experimente:
- **Dienstprüfer:** `checkTranscript` gegen 12 gebaute Vermerk-Varianten.
- **Wegwerf-Postgres:** Port 54370, Migrationen 001 bis 010, danach gestoppt und gelöscht.
- **Swift-Skript:** Gregorianisch, Buddhistisch und Japanisch, im Scratchpad.

Der Stand von `ui-summary.txt` fehlt noch. Nur `ui-ChallengeQuelleUITests.txt` existiert, und die Datei endet beim Start der Tests, ohne Ergebnis. Der UI-Beleg für AC-22 ist deshalb noch offen. Meine Aussage zu AC-22 beruht auf Codevergleich.

## Runde 1: Konformität und Testqualität

Was ich geprüft habe: Diff der acht Quelldateien, Dienstprüfer, Migration, die Beweisprotokolle und die Tests auf Aussagekraft.

- **Protokolle:** Unit 1309 Tests, 0 Fehler, 1 übersprungen. Der Skip ist `TrackerSchemaMigrationTests:137` (`XCTSkip` für `TRACKER_FIXTURE_GENERATE`), also ein Test aus der Zeit vor D3 und kein D3-Test. Kette: 8 von 8. Dienst: 1491, 0 übersprungen. Das Unit-Protokoll stammt aus Commit 1da6b57 und damit nach dem letzten Quellstand 94d1b7b.
- **Testqualität:**
  - `HabitSourceLoaderTests`: `testFulfilledDaysGleichDerBisherigenRechnungDesReiters`, `testOfZaehltVergangeneTageEinschliesslichHeute`, `testNichtLesbareMinutenSindImReiterOffen`, `testKeineAbfrageOhneMinutenZiel`.
  - `HabitTranscriptChallengeTests`: Zeitumstellung Berlin und Azoren, 90-Tage-Grenze, 20 Pläne, Verkleinern mit Vermerk, Gleichheit mit der Goldendatei samt Gegenprobe.
  - `ClaudeSyncTests`: `testPlanUndAntwortWaehrendDesMinutenladensStehenInDerselbenAbschrift`.
  - Die Tests würden eine falsche Umsetzung merken.
  - Die Kettenprobe prüft `completed` als echten Wahrheitswert (nicht `1`) und hat eine Gegenprobe. Der Vergleicher wird vorab gegen Gleiches und Falsches geprüft.
  - Lücke: Die Kette endet am letzten Tag, nicht danach. Die Ziel-Stufe als letzte Stufe wird in der Kette nicht gefahren. Sie steht im Dienst-Test (`isCompleted`).
- **Dienstprüfer mit `shortened`:**
  - Gültig: `trackersFrom` bis UTC-Tag von `generatedAt` plus 1, `trackers: []` zusammen mit `trackerDays`, `__proto__` als Schlüssel (kein Fehler, kein Schaden).
  - Abgelehnt, nur mit Pfad: `trackersFrom` +2 Tage, `2026-02-30`, `trackerDays` mit `trackersFrom`, `trackersFrom` ohne `trackers`, leere oder doppelte `omitted`, `shortened: null`.
- **Migration 010:** Die Migration lief auf Postgres im Anschluss an die Migrationen 001 bis 009 und bei bereits vorhandener Zeile mit `trackers`, ohne Fehler.
  - Fassung 2 mit `shortened`: angenommen.
  - Fassung 1 mit `shortened`: abgelehnt.
  - Unbekannter Schlüssel: abgelehnt.
  - Datenschutzgrenze und Rückrollen: Alt-Code liest gespeicherte Zeilen ohne Revalidierung (`getTranscript` ist ein reines SELECT).
- **Größe und Vermerk:**
  - `TranscriptBuilder`: Versuche in der Reihenfolge Fenster 90, 30, 7, 0 mit Plänen, dann dasselbe ohne Pläne, danach ohne beides.
  - `trackersFrom` = heute minus (Fenster minus 1), nach Kalendertag, also sommerzeitfest.
  - Bei Gewohnheiten mit eigenem Tagesbeginn beginnen die Tage einen Tag früher als `trackersFrom`. Das ist erlaubt und konservativ.
  - Die Reihenfolge in `omitted` stimmt mit dem Vertrag.
- **Zeitzonen:**
  - Der Dienst erlaubt Tage bis UTC-Tag plus 1. Der lokale Kalendertag liegt höchstens 1 Tag vor oder nach dem UTC-Tag (UTC+14 bis UTC−12), also kann die App keinen 400 durch Tage erzeugen.
  - Längen zählen Unicode-Skalare (`Rules.clean`), wie ajv `maxLength`.
  - Die Gesamtdauer eines Plans ist laut `ClaudeDelivery.swift:483` höchstens 90 Tage, damit bleibt `progress.days` unter dem Schema-Limit 180.
  - Notizen gibt es nur an erledigten Tagen, damit entsteht kein `skipped` oder `open` mit `note`.

## Runde 2: schwächste Punkte, neue Angriffe

1. **Reiter gegenüber vorher (AC-22).**
   - Der Reiter filtert schon vorher `isActive && challengeItemId == nil` (`ChallengeProgress.swift:175`). Der neue Filter in `goalTracker` ändert dort nichts.
   - `.min(by: isOrderedBefore)` gibt dieselbe Reihenfolge wie die Abfrage nach `displayOrder` und ist bei Gleichstand eindeutig.
   - Die Erfolgstage werden jetzt ab dem Starttag je Plan gelesen statt ab dem frühesten Start aller Pläne. Das Ergebnis ist gleich, weil nur Tage ab Start gewertet werden.
   - Der Reiter fragt Health nicht mehr ab, wenn nur Gewohnheits-Ziele vorhanden sind oder der Plan in der Zukunft liegt. Das Ergebnis ist unverändert, weil Minuten dort ohnehin nicht zählen.
   - Nicht lesbar ergibt weiter offen (`minutes ?? [:]`).
   - In `reloadWeekSources` gilt weiter: Minuten nicht lesbar, dann leer (`?? [:]`).
2. **Bearbeitung während `await`.**
   - `reloadSources` liest `allTrackers` nach dem `await` neu, wie vorher.
   - `ClaudeSync` liest Pläne und Gewohnheiten nach dem Minutenladen neu und nimmt den Zeitpunkt danach. `running` hält Anstöße zurück, und ein weiterer Anstoß führt zu genau einem Folgedurchlauf.
3. **Zeitzone, Zeitumstellung und Spannen.**
   - Plan mit Start in der Zukunft: `days: []`, keine Summe, keine Minutenabfrage.
   - Letzter Tag mit Ziel-Stufe: `of` entspricht dann den Tagen der Stufe, das passt zu `isCompleted`.
4. **400-Nachsenden.** `bare` und `first` sind gleich, wenn nichts abgelehnt werden konnte oder wenn schon alles weggelassen war. Dann kommt kein zweiter Versuch (`guard bare != first`). Das Protokoll nennt nur Status und Grund.
5. **Alte App und alter Dienst.** Eine App mit D3 gegen einen Dienst ohne Migration 010 und ohne neues Schema scheitert doppelt (400), weil auch die Nachsendung `shortened` trägt (siehe F004).
6. **Halbes D4:** nichts gefunden. `auto` bleibt über `origin?.card?.answer.type != .auto` draußen, `ClaudeSyncTrigger` und `TrackerTab` haben keinen Anstoß nach Health. Das Diff berührt `ClaudeSyncTrigger.swift` nicht.
7. **Datenschutz.** In einem Plan stehen nur Titel, Beschreibung, Impulse, Notizen und Summen. Das Ziel trägt `trackerId` und `minutes` als Ziel-Vorgabe, nie `trackerName` und nie Ist-Minuten. `why` wird entfernt. Das Protokoll enthält keine Inhalte.

## Findings

Keine mit Wirkung auf die Spec.

**F001 — LOW, edge_case (schon vorher vorhanden, Reiter betroffen)**
- Beschreibung: `ChallengeProgress.startDay` parst das Startdatum mit `Calendar.current` (`Services/ChallengeProgress.swift`), das Datum wird also im Kalender des iPhones gelesen.
- Ablauf (mit Swift-Skript belegt): Startdatum `2026-12-05` ergibt im buddhistischen Kalender `1483-12-05`, im japanischen `4044-12-05`. Bei Gerät mit nicht-gregorianischem Kalender fällt der Plan aus `reportable` (zu alt) oder zeigt keine Tage (Zukunft), ohne Vermerk. Der Reiter zeigt dort ebenfalls Falsches. D3 führt das nicht ein, nutzt es aber.
- Auswirkung: kein 400, nur ein fehlender oder leerer Plan.
- Abhilfe: gregorianischen Kalender für das Datum verwenden, wie es `dayText` schon tut.

**F002 — LOW, edge_case (Plattformgrenze)**
- Beschreibung: Verweigert der Nutzer die Leseerlaubnis für Health, liefert HealthKit leere Ergebnisse statt eines Fehlers. Die App meldet dann `met: 0` statt „nicht lesbar“ (kein Eintrag).
- Abhilfe: keine, nicht erkennbar. Der Reiter verhält sich gleich (offen). Hinweis für AC-16, kein Blocker.

**F003 — LOW, anti_pattern**
- Beschreibung: `await loadMinutes()` (`ClaudeSync.swift:68`) hat keine Frist, während `running` auf true steht (`ClaudeSync.swift:46`).
- Auswirkung: Hinge die Abfrage dauerhaft, würde der Abgleich auch für Meditation und Workout blockieren. HealthKit liefert bei gesperrtem Gerät einen Fehler (damit nil) und hängt in der Regel nicht.
- Abhilfe: Frist von etwa 10 Sekunden, danach nil.

**F004 — LOW, regression (nur bei falscher Ausrollreihenfolge)**
- Beschreibung: Die App sendet `shortened` auch in der Nachsendung (`TranscriptBuilder.swift` Zeilen 118 ff.). Ein Dienst ohne Migration 010 und ohne neues Schema lehnt auch diese mit 400 ab, dann kommen auch Meditation und Workout nicht an.
- Abhilfe: im Ausrollplan festhalten, dass der Dienst vor der App kommt.

## Prüfung je Kriterium

- [x] **AC-1: PROVEN.**
  - Stufenpläne mit Tagen, Notizen und Summen: `HabitTranscript.swift:49`.
  - Dienst-Lauf und Goldendateien: `habits-stufenplaene.json` und `habits-gekuerzt.json`, grün im Dienst-Lauf.
  - Gültig und ungültig je Regel: `Contracts/transcript/v2/valid` und `v2/invalid`, 12 Fälle selbst im Dienstprüfer nachvollzogen.
- [x] **AC-2: PROVEN.** Paare `impulse.json`, `question.json` und `goal.json` in `Contracts/transcript/rueckweg/`. `offenBisD4` enthält nur `auto`.
- [x] **AC-3: PROVEN (mit Lücke).** `testStufenplanBisZumLetztenTagZeigtTageNotizenSummenUndAbschluss` ist grün (8 von 8). Es prüft Tage, Notizen mit Impuls und Frage, Summe 1 von 2 und `completed` wahr, mit Gegenprobe. Lücke: kein Lauf nach dem letzten Tag.
- [x] **AC-9: PROVEN.** Feste Testzahl 8 in `Scripts/kettenprobe.sh`, 8 Tests in der Klasse, keine Wiederholung, Gegenprobe mit 4 falschen Werten.
- [x] **AC-10: PROVEN.** Kein Tracker-Name, keine Minuten (Test `testKeineMinutenKeinGewohnheitsnameKeineUhrzeitInDerAbschrift`), `why` entfällt.
- [x] **AC-11: PROVEN.** `frame` und `stage` lassen nur den ungültigen Plan weg (Summe der Tage, gemischte Stufe, uneinheitliches Ziel, leerer Text oder Titel, mehr als 6 Stufen). Symbol wird zu `⭐️`, Längen werden gekürzt.
- [x] **AC-12: PROVEN.** Versuchsliste `TranscriptBuilder.swift:101`, Grenze 262144, Tests `testZuGrossePlaeneFehlenZuerstUndDasFensterBeginntNeuBeiNeunzig` und `testZuGrossAuchOhnePlaeneLaesstGewohnheitenUndPlaeneWeg`.
- [x] **AC-16: PROVEN.** `stageSums` in `HabitSourceLoader.swift:68` gibt keinen Eintrag bei nicht lesbaren Minuten oder gelöschtem Ziel, 0 bei leer. Gewohnheits-Ziele zählen immer. F002 bleibt als Plattformgrenze.
- [x] **AC-18: PROVEN.** `ClaudeSync.swift:68` bis `ClaudeSync.swift:85`, 5 neue Tests, genau ein Nachsenden, `reminders` bleiben.
- [x] **AC-19: PROVEN.** Genannt wird nur, was es gab. Der Dienst prüft Widersprüche mit Pfad. `historyDoc` führt `shortened` und lässt `days` ohne `progress` weg. Die Beschreibung des Werkzeugs `history` enthält `trackersFrom`, `omitted` und „unbekannt, nicht unerledigt“. Die Kettenprobe prüft, dass ohne Kürzung kein Vermerk da ist.
- [x] **AC-22: PROVEN per Code, UI-Lauf offen.** Siehe Runde 2, Punkt 1. `reloadSources`, `reloadWeekSources` und `goalTracker` nutzen jetzt `HabitSourceLoader`. `testKeineAbfrageOhneMinutenZiel` belegt die fehlende Abfrage ohne Minuten-Ziel für den Rückweg. Die UI-Tests ChallengeQuelle, ChallengeStufen, KetteZielStufe und KarteWoche sind nicht geändert (`git diff --stat`: nur `RueckwegGewohnheitenUITests`); ihr Ergebnis steht noch aus.
- [x] **AC-4 bis AC-8, AC-13 bis AC-15, AC-17 (Rückschritte): keine gefunden.** Trigger und Stempel sind unverändert. Die Testzahl wurde von 7 auf 8 geändert. Die Klasse hat 8 Tests.
- [x] **AC-20, AC-21, selbstfüllende Karten (D4): nichts Halbes drin.**

## Code references

Code reference: Meditationstimer iOS/Claude/ClaudeSync.swift:68
Code reference: Meditationstimer iOS/Models/HabitTranscript.swift:38
Code reference: Meditationstimer iOS/Models/TranscriptBuilder.swift:101
Code reference: Meditationstimer iOS/Services/HabitSourceLoader.swift:68
Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:133
Code reference: server/src/history.ts:149
Code reference: server/src/mcp.ts:150
Code reference: server/src/transcripts.ts:231

## Nachtrag der Hauptsitzung zu AC-22 (nach dem Bericht des Prüfers)

Der offene UI-Lauf ist durch, ohne Wiederholung (`UITEST_NO_RETRY=1`), Protokoll `DOCS/artifacts/feat-267-d3-stufenplaene/ui-ac22.txt`: alle Tests der Klassen ChallengeQuelle, ChallengeStufen, KetteZielStufe und KarteWoche bestanden, 0 rot, 0 übersprungen.

## Verdict

**VERIFIED**

- **Kein belegter Verstoß gegen die Spec** und kein Rückschritt mit echter Auswirkung.
- **Offen:** der UI-Lauf zu AC-22 (siehe oben). Sollte er einen der vier unveränderten UI-Tests rot zeigen, gilt dieses Verdict nicht mehr.
- **Gering (F001 bis F004):** zur Kenntnis. F004 ist eine Ausroll-Vorgabe: Dienst vor App.

## Geprüfte Dateien

- sha256:b458413ed2e9371294d7a09dfe15d77ea9012b63bf7787e8bdd383b7db258234  Meditationstimer iOS/Claude/ClaudeSync.swift
- sha256:f96952dd721c258be3ced4de96533f043af80d39a6b345b4d063dfb8c49b0777  Meditationstimer iOS/Models/HabitTranscript.swift
- sha256:52aef09f8442340e2d3b48fd421d663dbe7b0f357b16802af394ea15bf9704f0  Meditationstimer iOS/Models/TranscriptBuilder.swift
- sha256:61c477a4e900557c48a6f332297dc012ff3260de8c472c729437014cf47fb1da  Meditationstimer iOS/Services/HabitSourceLoader.swift
- sha256:392914e3844ee66d6734384e41be14427860021d3d79bc91044e6539b85a6258  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:50e3515c135545e59ce46423f9d5248cf3b751990d571cfb359c192a3267f08d  server/src/history.ts
- sha256:278b7ae0802498a07c11f02f87eec5f48d395ac4f85959832575c638ff658ef3  server/src/mcp.ts
- sha256:2ecfe6b49895bbdb91e68c74e578c35cae84c3f416a7d48a60f6ab6ac6018edf  server/src/transcripts.ts

## Prüfbasis

- base: 0a2602d3d035ef93e469ddd054fce61967f2c41a
- blob:9ab6715790ad8e1afd470fb7070617203c91159c  Meditationstimer iOS/Claude/ClaudeSync.swift
- blob:e525e2d102ffae99f0e116b377d2c7e35e036ba9  Meditationstimer iOS/Models/HabitTranscript.swift
- blob:ffda296fb11030d153ee56ff99d07d719e099e3b  Meditationstimer iOS/Models/TranscriptBuilder.swift
- blob:0166be3f7587d9bb04845ab4e70c7fffa24c8550  Meditationstimer iOS/Services/HabitSourceLoader.swift
- blob:9fc99623938029131c7d9b87cd337e9baa9e6e04  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:25d397f0c608a1076ccd50035b6e56ed2bfbf25b  server/src/history.ts
- blob:541cfa66aaa850be43021bb80a6601772536fc3d  server/src/mcp.ts
- blob:9c8aab49494da0b863ecea08a645521963e2191c  server/src/transcripts.ts
- fp:9856369e5ccc43501a1ce4b9062a162179de7f36fb9f4da759e0ec15287ca49e  Meditationstimer iOS/Claude/ClaudeSync.swift
- fp:b5197c398114f4960b0869bd163f4c81393d0a37f9ef757518c9c6fdeb182045  Meditationstimer iOS/Models/HabitTranscript.swift
- fp:03e38f3a75b0aad077b77def086fa1c3de57b102bad37c829180faa52ee2735d  Meditationstimer iOS/Models/TranscriptBuilder.swift
- fp:04b030924d70a5077f629ec13ca0c22d5fad943ca7975c88ec0f0f105935ea65  Meditationstimer iOS/Services/HabitSourceLoader.swift
- fp:3f4be48afeca605d959651736a16a3b59dc67404d47b5680d51dce0f23e8b302  Meditationstimer iOS/Tabs/TrackerTab.swift
- fp:033230b3ffb8099a03fd6e430fbae3070e0a0166c272165b06e37e3f2aec33cf  server/src/history.ts
- fp:efc8ef86b6b13b798c1f0590c1255e5f494205c8ca2ed8e9593ae1a8b6b96d92  server/src/mcp.ts
- fp:991d7bb89c205fb6bb4966ae446f049699bb6ddbc0cff6745e41472b20277291  server/src/transcripts.ts

## Geprüfte Dateien

- sha256:b458413ed2e9371294d7a09dfe15d77ea9012b63bf7787e8bdd383b7db258234  Meditationstimer iOS/Claude/ClaudeSync.swift
- sha256:f96952dd721c258be3ced4de96533f043af80d39a6b345b4d063dfb8c49b0777  Meditationstimer iOS/Models/HabitTranscript.swift
- sha256:52aef09f8442340e2d3b48fd421d663dbe7b0f357b16802af394ea15bf9704f0  Meditationstimer iOS/Models/TranscriptBuilder.swift
- sha256:61c477a4e900557c48a6f332297dc012ff3260de8c472c729437014cf47fb1da  Meditationstimer iOS/Services/HabitSourceLoader.swift
- sha256:392914e3844ee66d6734384e41be14427860021d3d79bc91044e6539b85a6258  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:50e3515c135545e59ce46423f9d5248cf3b751990d571cfb359c192a3267f08d  server/src/history.ts
- sha256:278b7ae0802498a07c11f02f87eec5f48d395ac4f85959832575c638ff658ef3  server/src/mcp.ts
- sha256:2ecfe6b49895bbdb91e68c74e578c35cae84c3f416a7d48a60f6ab6ac6018edf  server/src/transcripts.ts

## Prüfbasis

- base: 0a2602d3d035ef93e469ddd054fce61967f2c41a
- blob:9ab6715790ad8e1afd470fb7070617203c91159c  Meditationstimer iOS/Claude/ClaudeSync.swift
- blob:e525e2d102ffae99f0e116b377d2c7e35e036ba9  Meditationstimer iOS/Models/HabitTranscript.swift
- blob:ffda296fb11030d153ee56ff99d07d719e099e3b  Meditationstimer iOS/Models/TranscriptBuilder.swift
- blob:0166be3f7587d9bb04845ab4e70c7fffa24c8550  Meditationstimer iOS/Services/HabitSourceLoader.swift
- blob:9fc99623938029131c7d9b87cd337e9baa9e6e04  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:25d397f0c608a1076ccd50035b6e56ed2bfbf25b  server/src/history.ts
- blob:541cfa66aaa850be43021bb80a6601772536fc3d  server/src/mcp.ts
- blob:9c8aab49494da0b863ecea08a645521963e2191c  server/src/transcripts.ts
- fp:9856369e5ccc43501a1ce4b9062a162179de7f36fb9f4da759e0ec15287ca49e  Meditationstimer iOS/Claude/ClaudeSync.swift
- fp:b5197c398114f4960b0869bd163f4c81393d0a37f9ef757518c9c6fdeb182045  Meditationstimer iOS/Models/HabitTranscript.swift
- fp:03e38f3a75b0aad077b77def086fa1c3de57b102bad37c829180faa52ee2735d  Meditationstimer iOS/Models/TranscriptBuilder.swift
- fp:04b030924d70a5077f629ec13ca0c22d5fad943ca7975c88ec0f0f105935ea65  Meditationstimer iOS/Services/HabitSourceLoader.swift
- fp:3f4be48afeca605d959651736a16a3b59dc67404d47b5680d51dce0f23e8b302  Meditationstimer iOS/Tabs/TrackerTab.swift
- fp:033230b3ffb8099a03fd6e430fbae3070e0a0166c272165b06e37e3f2aec33cf  server/src/history.ts
- fp:efc8ef86b6b13b798c1f0590c1255e5f494205c8ca2ed8e9593ae1a8b6b96d92  server/src/mcp.ts
- fp:991d7bb89c205fb6bb4966ae446f049699bb6ddbc0cff6745e41472b20277291  server/src/transcripts.ts
