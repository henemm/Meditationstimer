# #267 Durchgang 5: beendeter Stufenplan, Anstoß nach Beenden und Uhr (Workflow `feat-267-d5-abgebrochen`)

Spec: `DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md`, Durchgang D5 (AC-23, AC-21 Teil D5, AC-9 Abschluss), Grundlage „Entwurf AC-23 (D5)“ in `feat-267-d4-selbstfuellend.md`. Stand: main 526ce79; D1 bis D4 ausgeliefert, Dienst im Betrieb auf 1268344; voller Lauf D4 grün (`DOCS/artifacts/feat-267-voller-lauf-d4/`).

## Grenzen (bei jeder Übergabe weitergeben)

- Auto-Modus bis zum Abschluss, Auftrag des Tech Lead, keine Freigabe von Henning. Nur #267; S14 (#241) nie selbst starten; keine zusätzliche Sitzung außer einer Übergabe.
- Höchstens 5 App-Dateien und 250 Zeilen; der Hauptkontext schreibt keinen Code.
- Hennings Geräte nicht anfassen. Vor jedem Bau- oder Simulatorlauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen, direkt danach lösen, fremde nie löschen; `Scripts/kettenprobe.sh` nimmt sie selbst.
- `Kettenprobe*.swift` im Bestand nicht ändern; kein `uitest-claude-apply` in der Kettenprobe.
- #262 ändert parallel `ClaudeSync` und `TranscriptBuilder`: wer später ausliefert, führt zusammen.
- Reihenfolge: Dienst zuerst (`HH_COMMIT` in henemm-infra `scripts/deploy-habits.sh` per PR, Skript auf dem Server, nicht 02:45 bis 03:30), dann App. Danach voller Lauf aller Kettenprobe-Klassen (`Scripts/kettenprobe.sh` ohne Angabe plus `RueckwegGewohnheitenUITests/`), Rohprotokolle je Klasse mit Stand-Zeile und SHA per `git add -f` wie in `DOCS/artifacts/feat-267-voller-lauf-d4/`; dann #267 mit Beleg je AC-1 bis AC-26 und den bekannten Grenzen schließen; Zeile an den Tech Lead (`ssh mbp`, `herdr agent prompt wC:p3Q`). Vorgängerin w74 schließen.

## Kontext (Code, gelesen 2026-12-12)

- **Beenden heute:** `ClaudeStore.endChallenge` (`Models/ClaudeStore.swift:141-148`) filtert den Rahmen aus `challengesKey` und meldet `.claudeStoreDidChange`. Versteckter Tracker und Einträge bleiben. Einziger Aufrufer: Menü in `Tracker/ChallengeTodayCard.swift:306` (`challengeEndConfirm_<itemId>`). Erneute Lieferung derselben `itemId` stellt den Plan wieder her (#210).
- **Anstoß heute:** `ClaudeSyncTrigger` (`Claude/ClaudeSyncTrigger.swift:29-37`) beobachtet `ModelContext.didSave`, `SessionDiary.didChange` und `.healthSessionSaved`, **nicht** `.claudeStoreDidChange`. Beenden kommt also erst beim nächsten Anstoß an. `ClaudeStore.apply` meldet `.claudeStoreDidChange` nur, wenn eine Lieferung Listen schreibt (Zeile 199).
- **Uhr:** `PhoneMindfulnessReceiver.saveMindful` (Zeile 49-62) schreibt Einheiten der Uhr direkt per `store.save` nach Health, ohne Meldung (Gegenprüfung D4, F004). Die Meldung `.healthSessionSaved` steht in `Services/HealthKitManager.swift:43`, gesendet über `HealthKitManager.announcing`.
- **Abschrift:** `ClaudeSync` (Zeile 72, 114) lädt `ClaudeStore.loadChallenges` und reicht sie an `HabitTranscript.challenges`/`reportable` (`Models/HabitTranscript.swift:53-73`). `reportable`: gültig, letzter Tag höchstens 90 Tage her, je Kennung einer (frühester Start), höchstens 20. Fortschritt: `days(...)` über `ChallengeProgress.compute(... today: now)`, Summen über `HabitSourceLoader.stageSums(... today: now)`.
- **Gespeicherter Plan:** `ClaudeStoredChallenge` (`Models/ClaudeApply.swift:77`); ein neues Feld dort wäre eine 6. Datei.
- **Dienst:** Schema `Contracts/transcript/transcript-v2.schema.json`, Def `challenge` mit `additionalProperties: false` → `ended` muss ins Schema. Prüfung `server/src/transcripts.ts` (`challengeDaysProblem`, Tag höchstens UTC-Tag von `generatedAt` + 1). Rückblick `server/src/history.ts:89-140`: `isCompleted`, `day`, `goalsMissing` rechnen mit `today`. Werkzeugbeschreibung `server/src/mcp.ts:151`. Die Datenbanksperre (Migration 010) prüft nur Schlüssel oberster Ebene: **keine Migration nötig**.
- **Kettenprobe:** `RueckwegGewohnheitenUITests` hat 10 Tests (Sollzahl in `Scripts/kettenprobe.sh:37`), keiner beendet einen Plan. Der Prüfdienst `server/test/kettendienst.ts` hat Zusatzrouten `/test/neu`, `/test/apple`, `/test/konto`, `/test/tool`, keine Störung.
- **Health verweigert (Nachtrag 4), recherchiert:** Apple verrät Lese-Verweigerung absichtlich nicht; Abfragen liefern dann nur, was die App selbst geschrieben hat, wie ein leerer Speicher, kein Fehler ([Apple: Authorizing access to health data](https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data), [HKAuthorizationStatus](https://developer.apple.com/documentation/healthkit/hkauthorizationstatus)). Folge: Einheiten aus dieser App zählen weiter; Einheiten anderer Apps fehlen und werden als 0 gemeldet, nicht als „unbekannt“. Nicht unterscheidbar, daher benannte Grenze statt Test.

## Analysis

### Type
Feature (Durchgang 5 der Spec #267). Ziel vor Ticket: Bereich Gewohnheiten, Baustein Rückweg. Vorhanden: alles bis auf den Vermerk „beendet“ und zwei Anstöße. Von Claude lieferbar: ja, unverändert (die Lieferung ändert sich nicht; Claude liest nur mehr im Rückblick).

### Zuschnitt App (5 Dateien, ca. +70/-10)

| Datei | Änderung |
|---|---|
| `Models/ClaudeStore.swift` | `endChallenge` legt den Rahmen mit Tag (`ended`, JJJJ-MM-TT Ortszeit) in eine eigene Liste unter eigenem Schlüssel; Lesen der Liste; Aufräumen beim Schreiben (Frist, Höchstzahl wie `reportable`) |
| `Models/HabitTranscript.swift` | beendete Pläne zusammenführen: laufender Plan mit derselben Kennung hat Vorrang; Fortschritt mit „heute“ = Tag des Beendens (eingefroren); `ended` in den Eintrag |
| `Claude/ClaudeSync.swift` | beendete Pläne laden und mitgeben (auch für den Bedarf an Minuten) |
| `Claude/ClaudeSyncTrigger.swift` | beobachtet zusätzlich `.claudeStoreDidChange` |
| `PhoneMindfulnessReceiver.swift` | nach erfolgreichem `store.save` `.healthSessionSaved` melden |

Der beendete Eintrag wird als eigener kleiner Typ in `ClaudeStore.swift` gehalten (Plan plus `ended`), nicht als Feld an `ClaudeStoredChallenge`, sonst wäre `ClaudeApply.swift` die 6. Datei.

### Zuschnitt Dienst (zählt nicht zur App-Grenze)
Schema (`ended`, Datum, freiwillig), Prüfung (`ended` ≥ `startDate`, höchstens UTC-Tag von `generatedAt` + 1, keine Tage nach `ended`), Rückblick (`ended` weiterreichen; `completed`, `day`, `goalsMissing` rechnen mit min(heute, `ended`)), Werkzeugbeschreibung (ein Satz zu `ended`), Tests, Goldendatei `Contracts/transcript/app-generated/habits-beendet.json` über die echte Route, Beispiel in `Contracts/transcript/v2/valid/` und ungültige Gegenstücke, Doku `openspec/specs/integrations/claude-rueckblick.md`.

### Entscheidungen

1. **Eingefroren:** Ein beendeter Plan wird immer mit „heute“ = Tag des Beendens gebaut (Tage, Summen). Spätere Einträge im versteckten Tracker ändern ihn nicht. War er an diesem Tag schon abgeschlossen, bleibt `completed` wahr (der Dienst rechnet mit diesem Tag).
2. **Vorrang:** gleiche Kennung laufend und beendet → nur der laufende; zwei beendete mit gleicher Kennung → der jüngste. Erneut beendet ersetzt den alten Eintrag.
3. **Frist und Zahl:** wie `reportable` (letzter Tag + 90 Tage, höchstens 20 gemeldet, zusammen mit laufenden). Beim Schreiben werden abgelaufene beendete Einträge entfernt; die Liste hält höchstens 20.
4. **Anstoß:** `.claudeStoreDidChange` stößt an. Ein Durchlauf mit Lieferung zieht genau einen weiteren nach sich, der ohne Lieferung endet (wie in D4 für `didSave`); keine Schleife. Uhr: Meldung nur bei Erfolg.
5. **Reiter unverändert:** Die neue Liste liest nur die Abschrift; in der App bleibt der Plan verschwunden.
6. **Nachtrag 2 (Nachholen nach Netzfehler):** Kettentest mit Störschalter im Prüfdienst (`/test/stoerung`: Abschriften bekommen 503, bis er wieder aus ist): Störung an → Karte beantworten → Störung aus → zweite Antwort stößt an → Rückblick zeigt beide. Nur Testcode (`server/test/kettendienst.ts`, eigene Klasse), keine App-Datei.
7. **Nachtrag 3:** Belege mit Stand-Zeile des ausgelieferten Commits und ganze Unit-Suite (App und Dienst) am Ende.
8. **Nachtrag 4 und 5:** benannte Grenzen im Abschlusskommentar (siehe Kontext oben, dazu F001, über 50 Gewohnheiten, über 20 Pläne, Einzelfehler ohne Vermerk, Minuten-Ziel-Stufen nur per Unit-Test, Meditation als Yoga-Training zählt nicht).
9. **Kettenprobe, zwei neue Tests** in `RueckwegGewohnheitenUITests` (Sollzahl 10 → 12): (a) begonnener Plan mit erledigtem Tag und Notiz steht im Rückblick → „Challenge beenden“ → binnen 30 s, ohne Neustart, jüngere Abschrift zeigt ihn mit `ended`, `completed` falsch und Stand; (b) Nachholen nach Störung (Entscheidung 6).

### Alternative (verworfen)
`ended` als Feld an `ClaudeStoredChallenge` und den Rahmen in der bestehenden Liste lassen (Reiter filtert): weniger neue Typen, aber 6 Dateien und der Reiter müsste ihn ausfiltern (Risiko, dass er wieder auftaucht). Würde kippen, wenn die Grenze von 5 Dateien fiele. Keine ADR betroffen.

### Risiko
Mittel: Vertragsänderung am Dienst (freiwilliges Feld, alte Abschriften bleiben gültig); App-Anzeige unverändert.

### Open Questions
- keine (Produkt)

## Teilung in D5 und D5b (2026-12-12, TDD RED)

Die RED-Tests zeigen: `TranscriptBuilder.build` muss die beendeten Pläne an `HabitTranscript.challenges` durchreichen (`ended:`), das ist eine 6. App-Datei. Statt die Grenze zu reißen, wird geteilt wie bei D3/D4: D5 = `ClaudeStore`, `HabitTranscript`, `TranscriptBuilder`, `ClaudeSync`, `ClaudeSyncTrigger` (beendet, Anstoß nach Beenden, Störschalter-Kettentest). D5b = `PhoneMindfulnessReceiver` (Anstoß nach Uhr), Tests geparkt unter `DOCS/artifacts/feat-267-d5-abgebrochen/uhr-tests-d5b.swift.txt`; danach voller Lauf (AC-9) und Abschluss von #267. #262 ändert `TranscriptBuilder` parallel: wer später ausliefert, führt zusammen. Grenzen oben gelten für D5b unverändert.
