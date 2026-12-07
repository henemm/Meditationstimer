# Kontext: #233 S12 Schnitt 1, Wirkungsnachweis Gewohnheiten (S3, S6, S7, S8)

Teil von #229 (S12), Epic #160. Maßstab: AC-1 bis AC-6 aus #229, eingeschränkt auf Gewohnheiten, und D1 bis D14 im
Epic #160. Stand des Codes: `origin/main` 791244b (Schnitt 0, PR #236). Grundlage: `DOCS/context/feat-229-wirkungsnachweis.md`
(Bestandsaufnahme und Abschnitt „Analysis“); hier steht nur, was für Schnitt 1 gilt und was seit Schnitt 0 neu ist.

Parallel läuft S10 #178 (Branch `origin/worktree-feat-178-erinnerung`). Nicht anfassen: `server/test/vertrag.test.ts`,
`Scripts/test-vertrag.sh`, `LoeschenRueckfrageUITests.swift`, `ReminderListUITests.swift`, `DeleteConfirmHelper.swift`,
`s10-*.json`, Erinnerungs-Tests. Vor der Auslieferung den Hauptstand einarbeiten.

## Ziel vor Ticket

- **Bereich:** Gewohnheiten. **Bausteine des Rahmens:** Karte unter „Heute“ (Antwort Skala/Notiz, Erfüllt-Regel),
  Stufenplan (Impuls- und Ziel-Stufen), Selbstfüllung aus Meditation, Workout oder Tracker, dazu Beenden und Löschen (S3).
- **Was die App schon kann:** alles davon annehmen, anzeigen und abspielen; Lieferproben, Bestand und Oberfläche stimmen.
- **Echter Unterschied, der bleibt:** kein neuer Baustein. Es fehlt (1) die geschlossene Kette für die Beispiele von
  S3, S6, S7, S8, (2) der Wirkungstest einzelner Angaben, (3) Ablehnungen am Dienst-Aufruf statt nur im Prüfer,
  (4) Ändern, Zurücknehmen und Neustart für Karte, Stufenplan und Ziel-Stufe.
- **Von Claude lieferbar:** ja, alle Beispiele sind Aufrufe von `tracker_create` und `challenge_create`.

## Stand nach Schnitt 0 (was schon da ist)

- **Gerüst Dienst** `server/test/kette.ts`: `pair`, `applyChange`, `normalized`, `trackerInputFrom`,
  `challengeInputFrom`, `chainOf(t, tool, file)`, `day`. Bisher nur von `karte-s9.test.ts` benutzt;
  `kette-geruest.test.ts` prüft nur die Datei selbst.
- **Gerüst App** `LeanHealthTimerUITests/ChainDelivery.swift`: `base()`, `variant(name)`, `update()`, `withdraw()`,
  `variantNames`, `allFiles` (liest den Ordner). Benutzt von `KarteWocheUITests` und `KetteGeruestUITests`.
- **Vorbild** `server/test/karte-s9.test.ts` (Annahme, Ablehnungen, Kette mit Varianten/Update/Withdraw, Fassung,
  Ändern und Zurücknehmen) und `KarteWocheUITests` (23 Tests über `ChainDelivery`).
- **Aus Schnitt 0 wirksam:** Dienst lehnt Antwortart-Wechsel ab (`antwortart-wechsel.test.ts`), Kennungen an Menü und
  Rückfrage der Karte, `UITEST_SEED_DAYS_AGO`, `UITEST_NO_RETRY`/`UITEST_ITERATIONS`, Health-Helfer zweisprachig.

## Paare unter `Contracts/deliveries/vertrag/`

| Datei | Werkzeug | Inhalt | Stand |
|---|---|---|---|
| `s3-handy-beim-essen-weg` | `challenge_create` | 1 Stufe, 7 Impulse, `moment: day` | nur `input` |
| `s6-schlaf-check` | `tracker_create` | Skala, `note: true`, `fulfilled entered`, Frage | nur `input` |
| `zusatz-s6-abendrueckblick` | `challenge_create` | 14 Tage `kind: question`, `moment: evening` | nur `input` |
| `zusatz-s6-dankbarkeit` | `tracker_create` | `answer.type note` | nur `input` |
| `s7-dehnen-einfuehren` | `challenge_create` | 3 Impuls-Stufen (3, 4, 7 Tage) | nur `input` |
| `s8-meditation-einueben` | `challenge_create` | 3 Ziel-Stufen (2, 5, 10 Minuten Meditation) | nur `input` |
| `zusatz-s7-meditation-einueben`, `zusatz-s7-abendroutine` | `challenge_create` | 3 Impuls-Stufen | **fehlt** |
| `zusatz-s8-bewegung-am-tag`, `zusatz-s8-noalc` | `challenge_create` | 1 Ziel-Stufe Workout bzw. Tracker | **fehlt** |

Das sind sechs vorhandene Dateien ohne `delivery` (das Issue nennt fünf; `s3-…` zählt dazu) und vier neue.
Die Dateien unter `valid/` bleiben unverändert (Prüfer-Bestand, D7). Bekannte Abweichungen `valid/` gegen Dienst:
Fassung `/1` statt `/2` bei Stufenplänen, `challenge-goal-meditation-einueben` mit einer statt drei Stufen,
`challenge-handy-essen` mit anderem Text.

## Bestehende Tests im Bereich

**UI (`LeanHealthTimerUITests/`), Quelle der Lieferung:**
- `KarteFrageSkalaUITests` (14): `valid/tracker-schlaf-check`, `tracker-dankbarkeit`, `challenge-abendrueckblick`.
- `ChallengeHeuteKarteUITests` (19): von Hand gebautes JSON, `kind: question` mit Fassung `/1`.
- `ChallengeStufenUITests` (4): `valid/challenge-dehnen-einfuehren`, `challenge-meditation-einueben`.
- `ChallengeQuelleUITests` (7): `valid/challenge-goal-*`.
- `ChallengeBeendenUITests` (5): `valid/challenge-handy-essen`.
- `ClaudeGewohnheitUITests` (2): von Hand gebautes JSON (Zähler von `tracker_create`).

**Dienst (`server/test/`):** `karte-s6` (10: Skala, Notiz, `answer.max`, unbekannte Art `slider`, `mode` mit `answer`),
`karte-s7` (5), `karte-s8` (4: Grenze 181 Minuten, unbekannter Tracker), `mcp-habit` (36: Arten von `tracker_create`,
sieben Stufen abgelehnt), `mcp-challenge` (27), `antwortart-wechsel` (6), `mcp-write` (allgemeines Ändern und
Zurückziehen).

**Unit (`LeanHealthTimerTests/`):** `ChallengeTodayStateTests` (30), `ChallengeStagesTests` (10), `ChallengeSourceTests`
(13), `ClaudeChallengeAnnahmeTests` (47), `ClaudeTrackerAnnahmeTests` (34), `CardAnswerWriterTests` (19).

## Lücken für Schnitt 1 (aus der Bestandsaufnahme, am Stand geprüft)

- **Kette (AC-3):** zehn Paare ohne geschlossene Kette (Tabelle oben); UI-Tests der Lieferproben hängen an `valid/`
  oder an Hand-JSON.
- **Wirkung (AC-1, AC-2):** `answer.note: false` bei Skala (`ChallengeTodayCard.swift:89`, Kennung
  `challengeInlineNote`); `type: saboteur` mit Skala (keine Anzeige an der Karte gefunden: in der Analyse klären, ob
  Wirkung im Verhalten oder Ablehnung); `moment: evening` (`challengeMoment`, nur bei Impuls-Challenges);
  Stufenzahl ungleich drei (`challengeDayLabel`); `goal.trackerId` `own.<uuid>` und `claude.<id>` am Bildschirm
  (`challengeGoalLine_<itemId>`); gemischte Stufen; Symbol der Karte (`ChallengeTodayCard.swift:252`, keine Kennung);
  Beschreibung (`challengeDescription`); `fulfilled.rule entered` an täglicher Karte; Bestand `tracker_create`
  (Ja/Nein, Stufen, Bewusstsein, Vermeiden, `levels`, `joker`, `dayStartHour`) am Bildschirm.
- **Ablehnung am Dienst-Aufruf (D6):** `answer.type` `check`/`count`/`levels`, `answer.min`, `fulfilled.value`
  außerhalb 1 bis 5, `atMost`/`atLeast` an täglicher Karte (`atLeast` hat S9 schon), `saboteur` + `note`,
  `answer` zusammen mit `levels`/`dailyGoal`/`joker`/`dayStartHour`.
- **Ältere App (AC-5):** vorhanden für Skala, Stufenplan, Ziel-Stufe; fehlt einzeln für `answer.type note`,
  `fulfilled` allein, `kind: question`.
- **Neustart (AC-4):** für S7 (Stufenplan) und S8 (Ziel-Stufe) fehlt je ein Test aus der Kette.
- **Ändern und Zurücknehmen (AC-6):** für Karte S6, Stufenplan und Ziel-Stufe fehlen Dienst-Test und UI-Test;
  „nichts bleibt geplant“ nach Rücknahme.

## Vermutlich echter App-Code (Grenze 250 Zeilen)

Eine Kennung am Symbol der Karte (1 bis 2 Zeilen). Alles Weitere nur, falls ein Wirkungstest einen echten Fehler zeigt
(wie `fulfilled` in S9). Dienst-Code, Tests und `Contracts/` zählen nicht zur Grenze.

## Abhängigkeiten und Risiken

- **Dienst-Tests** brauchen Postgres (`pg_ctl -D /opt/homebrew/var/postgresql@18 start`,
  `DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/postgres`, danach stoppen).
- **Rechnerweite Sperren** vor jedem `xcodebuild`-/Simulator-Lauf: `mkdir /tmp/heavy-build.lock`,
  `mkdir /tmp/loose-ends-testlauf.lock`, `touch /tmp/meditationstimer-uitest.lock`; danach wieder entfernen. Gilt
  auch in Aufträgen an Agenten.
- **Bilder** nur per `simctl recordVideo` plus `ffmpeg`. Nichts auf Hennings Geräten.
- **UI-Laufzeit:** rund 20 neue UI-Tests; Ziel-Stufen brauchen echte Einheiten (`uitest-seed-session`).
- **Tests ohne festen deutschen Text** (CI läuft englisch): nur Kennungen.
- **Tageswechsel im Stufenplan:** bestehende Tests stellen spätere Tage über das Startdatum der Lieferung her; ob das
  mit unveränderter Ketten-Lieferung geht, klärt die Analyse (Variante mit `startDate`).
- **`vertrag.test.ts`** prüft neue `delivery` ohne Änderung mit und verlangt `sN-` je genau einmal: neue Beispiele
  heißen `zusatz-sN-…`.
- **F001 bis F006** aus Schnitt 0 (alle LOW) bleiben offen für den Abschluss von #229; F004 (Ausweg im App-Test)
  berührt den Bereich und wird in der Analyse eingeordnet.

## Quellen

Issue #233, Issue #229 samt Kommentar zu Schnitt 0 (2026-12-07), Epic #160 (D1 bis D14),
`DOCS/context/feat-229-wirkungsnachweis.md`, `DOCS/vertrag/lieferformat.md` (Z. 116 bis 161),
`DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md`.
