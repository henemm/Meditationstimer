---
entity_id: feat-380-impuls-frage
type: feature
created: 2026-12-27
updated: 2026-12-27
status: draft
workflow: impuls-frage-380
issue: 380
epic: 44
---

# Mini-Spec: Frage bei ausgelassenem Tag einer Impuls-Challenge (#380)

Von Claude lieferbar: ja, ohne Formatänderung; jede gelieferte Impuls-Challenge bekommt die Frage von selbst.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** Gewohnheiten. **Baustein:** Impuls-Challenge (Karte „Heute“, Fortschritt).
- **Gibt es schon:** Rechenkern kennt Entscheidungen (`Decisions.extendedBy`, `madeUp`), `ChallengeEntryWriter.complete(day:)` schreibt Einträge für frühere Tage, ausgelassene Tage sind grauer Punkt.
- **Echter Unterschied:** Die Entscheidungen werden nirgends gefragt oder gespeichert (`ChallengeTodayState.items` ruft `compute` ohne `decisions`; die Abschrift meldet `extendedBy` immer 0).
- **Entwurf:** Variante A (Frage in der Karte) oder B (Zeile plus Auswahlblatt) im Issue-Kommentar; **PO hat am 2026-12-27 Variante A gewählt** (Frage mit drei Knöpfen direkt in der Karte, bis zur Antwort), B verworfen. Ablage `DOCS/artifacts/feat-380-impuls-frage/`.

## Entscheidungen

1. **Speicher:** `ClaudeStoredChallenge` bekommt optionale Felder `extendedBy: Int?`, `madeUpDays: [String]?`, `askedDays: [String]?` (Tage als `JJJJ-MM-TT`, Ortszeit). Altdaten ohne Felder bleiben lesbar. Eine erneute Lieferung derselben Kennung ersetzt den Rahmen samt Entscheidungen wie bisher (kein neuer Weg).
2. **Kern (Foundation):** `ChallengeProgress.Decisions` bekommt `asked: Set<Date>`; neue reine Funktion liefert den **ältesten ausgelassenen Tag, der noch nicht gefragt wurde** (Status `skipped`, nicht `asked`). Heute zählt nie als ausgelassen. Ziel-Tage (Impuls `goal`) erlauben „Nachholen“ nicht.
3. **Karte:** `ChallengeTodayItem` trägt `missedDay: Date?` und `canMakeUp: Bool`; nur Phase laufend. Darstellung Variante A: in der Karte unter den Punkten der Text „Tag %d ist ausgefallen. Was möchtest du tun?“ (Tag = laufende Nummer im Plan) mit Knöpfen „Nachholen“ (nur wenn `canMakeUp`), „Um einen Tag verlängern“, „So lassen“. Kennungen `challengeMissed_<itemId>`, `challengeMissed.makeUp|extend|leave_<itemId>`. Nach einer Antwort kommt der nächste ausgelassene Tag (falls vorhanden) mit derselben Frage; je Tag genau eine Frage.
4. **Antworten (`ClaudeStore.answerMissedDay`):** „Nachholen“ schreibt einen Eintrag ohne Notiz für den Tag (`ChallengeEntryWriter.complete`), merkt Tag in `madeUpDays` und `askedDays`; „Verlängern“ zählt `extendedBy` um 1 hoch und merkt den Tag in `askedDays`; „So lassen“ merkt nur `askedDays`. Danach `claudeStoreDidChange`. Fehlschlag beim Schreiben: nichts merken, Frage bleibt.
5. **Gesamtzahl:** `totalDays = days + extendedBy` (wie im Kern). Mit Verlängerung passt die Stufen-Summe nicht mehr, die Stufenzeile fällt auf „Tag x von y“ zurück (bestehendes Verhalten von `ChallengeStages.position`). Der Zähler „x von N Tagen“ des ruhigen Abschlusses (#379) nutzt dieselbe Gesamtzahl `totalDays`; beim Zusammenführen den neuesten Hauptstand holen.
6. **Abschrift an Claude:** `extendedBy` meldet den echten Wert statt 0.
7. **Nebenwirkungen:** Keine neuen Berechtigungen, keine neuen Abhängigkeiten, keine geänderten AppStorage-Schlüssel (Feldzugabe im bestehenden JSON `claudeChallenges`). Neue Texte DE/EN in `Localizable.xcstrings` mit `manual`/`translated`.

## Acceptance Criteria

- **AC-1:** Fehlt in einer laufenden Impuls-Challenge ein vergangener Tag ohne Eintrag, zeigt die Karte „Heute“ die Frage mit den Antworten „Nachholen“, „Um einen Tag verlängern“ und „So lassen“; ohne fehlenden Tag und für den heutigen offenen Tag erscheint keine Frage.
- **AC-2:** „Nachholen“ macht den gefragten Tag zum erledigten Tag (grüner Punkt, Eintrag im Kalender ohne Notiz), die Frage zu diesem Tag erscheint nicht wieder; bei Ziel-Tagen wird „Nachholen“ nicht angeboten.
- **AC-3:** „Um einen Tag verlängern“ erhöht die Gesamtzahl der Tage um 1 (aus „Tag 4 von 7“ wird „Tag 4 von 8“), die Challenge endet einen Tag später, die Frage zu diesem Tag erscheint nicht wieder.
- **AC-4:** „So lassen“ ändert weder Tage noch Gesamtzahl, die Frage zu diesem Tag erscheint nicht wieder, auch nicht nach Neustart der App.
- **AC-5:** Mehrere ausgelassene Tage werden nacheinander gefragt, der älteste zuerst, je Tag genau einmal; die Antworten bleiben über einen App-Neustart erhalten.
- **AC-6:** Gespeicherte Challenges aus Altdaten (ohne die neuen Felder) lassen sich weiter lesen und zeigen die Frage, wenn ein Tag fehlt; die Abschrift an Claude meldet den echten Wert `extendedBy`.
- **AC-7:** Lieferprobe: Eine von Claude gelieferte Impuls-Challenge (Beispieldatei im Vertrag, eingespeist per `uitest-claude-apply` mit fester App-Uhr) zeigt ohne weiteres Zutun die Frage im festen Rahmen der Karte „Heute“.

## Scope

Dateien App-Code: `Services/ChallengeProgress.swift`, `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift`, `Meditationstimer iOS/Models/ClaudeApply.swift` und `ClaudeStore.swift` (Felder, Antwort-Funktion), `HabitTranscript.swift` (`extendedBy`), `TrackerTab.swift` (Entscheidungen an `items` reichen) und `Localizable.xcstrings`. Unter 250 Zeilen App-Code. Nicht dabei: neue Anlege-Oberfläche, Hinweis „von Claude“, Änderung am Lieferformat, ruhiger Abschluss (#379).

## Definition of Done

Build grün, neue Unit- und UI-Tests grün (`Executed N tests`, N ≥ 1), Benachbartes grün (`ChallengeProgressTests`, `ChallengeTodayStateTests`, `ChallengeHeuteKarteUITests`, `HabitTranscriptChallengeTests`), Durchlauf im Simulator belegt, DE/EN-Texte vorhanden, Vertrag und Wirkungstabelle fortgeschrieben, falls Angaben betroffen.

## Test Plan

Siehe „Tests (zuerst rot)“: UI-Lieferprobe zuerst, danach Unit-Tests des Kerns, der Antwort-Funktion, der Altdaten und der Abschrift.

## Tests (zuerst rot)

1. **UI (Lieferprobe zuerst):** `ChallengeFrageUITests` (neue Klasse): Lieferung mit Start vor 3 Tagen, ein Tag ausgelassen; Frage sichtbar; je ein Test „Nachholen“, „Verlängern“, „So lassen“ mit Neustart (`uitest-disk-store`) und Wert aus `challengeDayLabel`/`challengeDots`.
2. **Unit:** Kernfunktion (ältester ungefragter ausgelassener Tag, heute nie, Ziel-Tag ohne Nachholen), `answerMissedDay` für drei Antworten und Fehlschlag, Altdaten-Dekodierung, Abschrift `extendedBy`.
