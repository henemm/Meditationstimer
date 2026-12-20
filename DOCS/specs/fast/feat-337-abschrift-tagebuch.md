---
entity_id: feat-337-abschrift-tagebuch
type: feature
created: 2026-12-20
status: draft
workflow: feat-337-abschrift-tagebuch
issue: 337
---

# Mini-Spec: Abschrift für Claude rechnet mit dem App-Tagebuch statt mit Apple Health (#337)

## Problem

Serien, Tage selbstfüllender Karten und Summen der Minuten-Ziele in der Abschrift für Claude entstehen aus Minuten in Apple Health.
Apple erlaubt die Weitergabe von Health-Daten nur eingeschränkt; das gefährdet die Freigabe im App Store (#335, PO-Entscheidung 2026-12-19).

**Ziel-Einordnung:** alle drei Bereiche, Baustein Rückmeldung an Claude. Kein neuer Inhalt, keine neue Oberfläche.
Von Claude lieferbar: ja, unverändert (Lieferformat gleich; Claude liest dieselben Felder, nur ihre Quelle ändert sich).

## Lösung

1. **Minuten:** `HabitSourceLoader` bekommt eine zweite Quelle: Minuten je Kalendertag aus `SessionDiary` (`meditation` und `breath` =
   Meditation, `workout` = Workout, Tag = Beginn der Einheit, erst je Tag summieren, dann `wholeMinutes`). `ClaudeSync` nutzt sie
   als Vorgabe. Der Reiter Gewohnheiten behält `HabitSourceLoader()` (Health).
2. **Serien:** `TranscriptBuilder.readCurrent` liest nicht mehr die gespeicherte `StreakData`, sondern rechnet aus dem Tagebuch, mit der
   Regel der App (`calculateStreakAndRewards`: ab 2 Minuten, Joker). Die Funktion bekommt „heute“ als Parameter (Vorgabe wie bisher) und
   gibt zusätzlich den Höchstwert im Durchlauf zurück; ihr bisheriges Ergebnis bleibt gleich.
3. **Grenze 90 Tage:** Es zählen heute und die 89 Tage davor. Beide Serienwerte (laufende und längste) sind damit höchstens 90.
   Beginnt eine Minuten-Ziel-Stufe vor dieser Grenze, entfällt ihre Summe, und der Rückblick meldet `unknown`, nie „nicht geschafft“.
   Das trifft nur beendete Pläne: Ein laufender Plan dauert höchstens 90 Tage.
4. **Tagebuch nicht lesbar oder voll** (1000 Einträge, ältere Tage können fehlen): Minuten sind unbekannt (`nil`), also keine Summen und
   kein Stand selbstfüllender Karten. Ein leeres Tagebuch heißt dagegen: nichts getan (0). Serien aus unlesbarem Tagebuch: 0/0 wie bisher (R22).
5. **Beschreibung für Claude:** `history` in `server/src/mcp.ts`, `transcript-v2.schema.json`, `claude-rueckblick.md`,
   `claude-gewohnheit-stufenplan.md` und `lieferformat.md` nennen das Tagebuch als Quelle, die Grenze von 90 Tagen und den neuen Grund für `unknown`.
6. **Datenschutztext:** nur der Absatz „Werte aus Apple Health“ (Abgrenzung zu #338), Vorschlag:
   - DE: „**Keine Werte aus Apple Health.** Die Serien, die Tage mancher Gewohnheiten von Claude, die sich selbst ausfüllen, und die
     Minutensummen in Stufenplänen berechnet die App auf deinem iPhone aus ihrem eigenen Tagebuch der letzten 90 Tage. Daten aus Apple Health stehen nicht in der Abschrift.“
   - EN: “**No values from Apple Health.** The streaks, the days of some habits from Claude that fill themselves in, and the minute totals
     in step plans are calculated by the app on your iPhone from its own diary of the last 90 days. The transcript contains no data from Apple Health.”

**Alternative:** Health behalten und vor der Anmeldung eine ausdrückliche Zustimmung einholen. Verworfen: Offen bleibt, ob Apple
Anthropic als zulässigen Empfänger ansieht. Dafür müsste die PO-Entscheidung vom 2026-12-19 kippen; ein ADR ist nicht betroffen.

## Sichtbare Folgen (nur in dem, was Claude liest)

- Meditationen, die auf der Apple Watch gestartet wurden, stehen nur in Apple Health und fehlen Claude künftig.
- Mit „Meditation als Yoga-Workout“ oder „Workout als Achtsamkeit“ zählt die App anders als Claude: Das Tagebuch behält die echte Art.
- Pausen im freien Workout zählen für Claude nicht mehr mit (das Tagebuch zieht sie ab, Health nicht).
- Claude kennt keine Serie über 90 Tage; die App zeigt sie weiter voll an.

## Acceptance Criteria

- **AC-1:** Given Health und Tagebuch haben für dieselben Tage verschiedene Minuten (auch gespeicherte `StreakData` mit anderen Serien), When die App die Abschrift sendet, Then stammen beide Serien, Tage und Wochenstand selbstfüllender Karten und alle Minuten-Summen allein aus dem Tagebuch, und die Health-Abfrage wird dabei nicht aufgerufen.
- **AC-2:** Given eine Serie von mehr als 90 Tagen in Health, When App und Reiter Gewohnheiten rechnen, Then sind Serie, Joker und Summen in der App unverändert; alle bestehenden Tests zu `StreakManager` und Reiter bleiben ohne Änderung grün.
- **AC-3:** Given die Beschreibung von `history`, das Schema und die Vertragstexte, When Claude sie liest, Then nennen sie das Tagebuch der App als Quelle und die Grenze von 90 Tagen für laufende und längste Serie, und „Health nicht lesbar“ kommt als Grund nicht mehr vor.
- **AC-4:** Given der neue Absatz im Datenschutztext (DE/EN), When Henning den Wortlaut per AskUserQuestion freigibt, Then wird er danach veröffentlicht, Live-Seiten und Entwurf sind gleich, und vorher ist nichts geändert; Freigabe und Wortlaut stehen im Issue.
- **AC-5:** Given ein beendeter Plan, dessen Minuten-Ziel-Stufe vor dem ältesten der 90 Tage begann, When die Abschrift entsteht, Then fehlt die Summe dieser Stufe und der Rückblick nennt `unknown`; beginnt die Stufe genau am ältesten Tag, steht die Summe da.
- **AC-6:** Given ein nicht lesbares oder volles Tagebuch, When die Abschrift entsteht, Then fehlen Minuten-Summen und Stand selbstfüllender Minuten-Karten (unbekannt); bei leerem Tagebuch stehen sie mit 0 erfüllten Tagen da.
- **AC-7:** Given Tage mit Meditation und Atemübung, mehreren kurzen Einheiten und Lücken mit Joker, When Serien aus dem Tagebuch gerechnet werden, Then gilt dieselbe Regel wie in der App, heute ohne Einheit bricht nichts ab, und die längste Serie ist nie kleiner als die laufende und nie größer als 90.

## Scope

- App-Code (geschätzt 90 bis 120 Zeilen, 5 Dateien): `StreakManager`, `HabitSourceLoader`, `HabitTranscript`, `TranscriptBuilder`, `ClaudeSync`.
- Nur Prüfhilfe (DEBUG): `uitest-seed-session` schreibt die Einheiten auch ins Tagebuch, `UITEST_SEED_RESET` leert es für denselben Zeitraum.
- Dienst und Vertrag: Texte aus Lösung 5; keine Änderung an Feldern, Fassung oder Datenbank.
- Entwürfe `DOCS/artifacts/docs-335-datenschutztext/entwurf-de.md` und `entwurf-en.md` samt `belege.md`; Website-Repo `henemm/henemm-website`.
- Nicht dabei: Anzeige in der App, Uhr-App, Abschnitt „Abmelden und löschen“ (#338), App-Store-Angaben (#329).
- Keine neuen Berechtigungen, AppStorage-Schlüssel oder Abhängigkeiten.

## Was darf sich nicht ändern

- Serien, Joker, Karten und Summen in der App; was die App in Health schreibt und daraus liest.
- Aufbau der Abschrift, Größenkürzung, Verhalten ohne Anmeldung (keine Abfrage).

## Test Plan

1. Unit-Tests zuerst rot: `ClaudeSyncTests` (AC-1, mit Zähler an der Health-Abfrage), `HabitSourceLoaderTests` (AC-5, AC-6), `StreakManagerJokerTests` (AC-2, AC-7), `TranscriptBuilderTests` (Serien aus dem Tagebuch; die bisherigen Fälle mit gespeicherter `StreakData` werden auf die neue Quelle umgestellt).
2. Dienst: `goals-missing-d4.test.ts` und ein neuer Test für die Beschreibung (AC-3) zuerst rot.
3. Durchlauf im Simulator: `Scripts/kettenprobe.sh` mit den Gewohnheiten-Klassen (Werkzeug, Dienst, App, Rückmeldung).
4. `Tests/release/test-335-datenschutztext.sh`, nach der Veröffentlichung mit `DATENSCHUTZ_LIVE=1` (AC-4).

## Definition of Done

- Alle Kriterien belegt, Dienst ausgerollt, Datenschutztext nach Hennings Freigabe live, Stand im Issue.
