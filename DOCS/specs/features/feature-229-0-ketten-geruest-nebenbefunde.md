---
entity_id: feature-229-0-ketten-geruest-nebenbefunde
type: feature
created: 2026-12-07
updated: 2026-12-07
status: draft
workflow: feat-229-wirkungsnachweis
issue: 229
epic: 160
step: S12/11, Schnitt 0 von 4
parent: wirkungsnachweis
---

# S12 Wirkungsnachweis, Schnitt 0: Ketten-Gerüst und Nebenbefunde (#229, Epic #160)

Von Claude lieferbar: ja, unverändert. Dieser Schnitt führt keine neue Inhaltsart, kein neues Feld und keinen neuen sichtbaren Text ein. Es ändert sich nur, was Claude vom Dienst und von der App zurückbekommt: der Wechsel der Antwortart einer Gewohnheit wird mit Feldpfad, Grund und Ausweg abgelehnt (heute meldet die App nur „bitte später neu liefern“), und „Stille bis Tippen“ ist am Dienst mit Datei belegt abgewiesen.

**Lieferprobe dieses Schnitts (Projektregel „Lieferprobe zuerst“).** Es gibt keinen Inhalt, den es vorher nie gab. Deshalb besteht die Lieferprobe aus zwei Teilen, die beide zuerst rot sind: (1) die vorhandene S9-Kette „Kraft dreimal die Woche“ (Eingabe → Dienst → Lieferung → App) läuft über das neue Gerüst (`server/test/kette.ts`, `ChainDelivery` liest den Ordner); sie ist der Beweis, dass das Gerüst trägt, bevor rund 29 Paare in den Schnitten 1 bis 3 daran hängen; (2) der Wechsel der Antwortart über `item_update` am Dienst, die einzige Lieferung dieses Schnitts, deren Ergebnis sich für Claude ändert.

Quelle der Akzeptanzkriterien: Issue #229 (AC-7a bis AC-7d, AC-12 nur die Abweisung, AC-13 bis AC-16; Maßstab D1 bis D14 im Epic #160). Bestandsaufnahme und Schnitt: `DOCS/context/feat-229-wirkungsnachweis.md` (Abschnitt „Analysis“ gültig; die Bestandsaufnahme wird hier nicht wiederholt). Formvorlage: `feature-177-karte-woche.md`.

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO. Eine Produktfrage ist nicht offen: kein neues Design, kein neuer sichtbarer Text, keine neue Oberfläche. Alle Entscheidungen unter „Entscheidungen“ sind technisch und vom Tech Lead getroffen.

## Ziel vor Ticket

- **Bereich:** alle drei (Gewohnheiten: Antwortart, Menü der Karte, Wochenstand, offener Reiter; Meditation: „Stille bis Tippen“, Test im Atem-Editor; übergreifend: Dienst, Gerüst der Kette). Kein neuer Baustein, sondern Nachweis und Behebung von Nebenbefunden des Epics.
- **Was die App schon kann:** Annahme und Anzeige der Karten (S6 bis S9), Löschen der Karte über Menü und Rückfrage, Antwortart-Wechsel wird abgelehnt (#173), Kette Eingabe → Lieferung → App für S9.
- **Echter Unterschied, der bleibt:** (1) Die Kette ist nur für S9 geschlossen, und ihr Gerüst steckt in einer Testdatei (`karte-s9.test.ts`) und in einer UI-Hilfsklasse mit festem Dateisatz; (2) vier Nebenbefunde (wackelnder Test der Datenbank-Sperre, ein einmal roter Anmelde-Test, ein UI-Test, der nur mit Wiederholung besteht, ein irreführender Ablehnungsgrund); (3) vier Nachträge aus S9/S11 (Menüfarbe, Tagesangabe, Kennungen statt deutschem Text, Lieferung im offenen Reiter). Kein „abgedeckt“: Jede Zeile hat einen Befund mit Beleg.

## Purpose

Das Gerüst der Kette wird aus der S9-Testdatei in eine Hilfsdatei gehoben und an S9 bewiesen, damit die Schnitte 1 bis 3 (#233, #234, #235) nur noch Paar-Dateien und Wirkungstests ergänzen. Daneben werden die Nebenbefunde AC-7a bis AC-7d, die Abweisung „Stille bis Tippen“ (AC-12) und die Nachträge AC-13 bis AC-16 behoben oder belegt verworfen. Nicht in diesem Schnitt: die Paare und Wirkungstests der Schnitte 1 bis 3 (Abschnitt „Nicht Teil“).

## Source

- Issue #229, Epic #160 (D1 bis D14, Zeilen 32 bis 45), ADR 0002 `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`
- Analyse: `DOCS/context/feat-229-wirkungsnachweis.md` (Abschnitt „Analysis“: Gerüst der Kette, Schnitte, „Reihenfolge in Schnitt 0“)
- Vorgänger und Vorbild: `feature-177-karte-woche.md` (Abschnitt „Kette“), `feature-173-checkin.md` (S6, Antwortart-Wechsel)
- Teil-Issues: #233 Gewohnheiten (Schnitt 1), #234 Workout (Schnitt 2), #235 Meditation samt Sperrbildschirm (Schnitt 3, AC-9 bis AC-12 Vermerk). #229 bleibt offen bis nach Schnitt 3 (AC-8).
- Code (gelesen, tatsächliche Stellen; Zeilennummern der Analyse sind teils verrutscht, siehe „Abweichungen von der Analyse“):
  - `server/test/karte-s9.test.ts` Z. 25 bis 62 (`read`, `pair`, `deep`, `trackerInputFrom`, `challengeInputFrom`, `applyChange`, `normalized`), Z. 177 bis 182 (`chainOf`)
  - `server/src/write-tools.ts` Z. 44 bis 70 (`Known`, `fromDeliveries`), Z. 217 bis 239 (`updateItem`, `updateLocked`), Z. 20 und 131 (`refuse`, `errorLine`)
  - `LeanHealthTimerUITests/ChainDelivery.swift` Z. 29 bis 32 (fester Dateisatz `allFiles`)
  - `Meditationstimer iOS/Models/ClaudeTrackerGateway.swift` Z. 59 bis 69 (`AnswerTypeChanged`), `ClaudeStore.swift` Z. 152 bis 153 und 178 (`TRACKER_SAVE_FAILED`)
  - `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` Z. 276 bis 297 (`endMenu`)
  - `Meditationstimer iOS/Meditationstimer_iOSApp.swift` Z. 144 bis 175 (`seedUITestSession`), Z. 118 bis 142 (`uitestDelivery`, Verzögerung)
  - `Meditationstimer iOS/Tabs/TrackerTab.swift` Z. 85 bis 88, 126 bis 130 (`reloadChallenges`), 133 (`reloadSources`), 162 (`reloadWeekSources`), 23 (`@Query allTrackers`)
  - `LeanHealthTimerUITests/KarteWocheUITests.swift` Z. 68, 109 (erzwungenes Deutsch), Z. 391, 394, 411, 416 (Text „Löschen“)
  - `LeanHealthTimerUITests/AtemSectionsUITests.swift` Z. 383 bis 412 (`test_AC16_163_letzterAbschnittOhneEntfernen`)
  - `server/test/migrate.test.ts` Z. 190 bis 206 (`lockIsFree`), `server/test/oauth-interaction.test.ts` Z. 73, 248 bis 265, `server/src/oauth-interaction.ts` Z. 87
  - `Contracts/validator/src/index.ts` Z. 234 bis 238 (Stille-Abschnitt), `Contracts/validator/src/messages.ts` Z. 163, `Contracts/validator/test/meditation-stille.test.ts` Z. 176

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0002 (keine neue ADR, stützt sich auf ADR-0002)

Keine neue ADR; ADR 0002 bleibt maßgeblich, keine Schemaänderung der Tracker-Datenbank (kein `TrackerSchemaVn`), keine neue Abhängigkeit. Gekippt wird keine frühere Entscheidung. Die Entscheidung „Dateien unter `valid/` bleiben, wie sie sind“ (Analyse, K6/D7) gilt weiter.

## Entscheidungen (verbindlich)

1. **Gerüst (AC-3 teilweise, D2).** `server/test/kette.ts` (kein `.test.` im Namen, wird von `node --test 'test/*.test.ts'` nicht als Test geladen) enthält: `read`, `pair`, `deep`, `day`, `applyChange`, `normalized`, `trackerInputFrom`, `challengeInputFrom` und `chainOf(t, tool, file)`. `chainOf` ruft das Werkzeug `tool` mit `input` der Paar-Datei auf, liest die gespeicherte Lieferung und vergleicht sie mit `delivery` nach `normalized`. `karte-s9.test.ts` importiert nur noch aus `./kette.ts`; Inhalt und Namen seiner Tests bleiben. Die Paar-Pflicht für S1 bis S8 und S11 (jede `sN-…`/`zusatz-sN-…` hat `input` und `delivery`) steht erst in den Schnitten 1 bis 3 in `server/test/kette-<bereich>.test.ts`, nie in `vertrag.test.ts`.
2. **`ChainDelivery` liest den Ordner, aber nur Paare mit `delivery`.** `allFiles` ist die sortierte Liste aller `*.json` unter `Contracts/deliveries/vertrag/`, die auf oberster Ebene ein Objekt `delivery` tragen. Begründung (Abweichung von der Analyse): im Ordner liegen heute schon Dateien ohne `delivery` (`s1` bis `s8`, `s11`, `zusatz-s1-*`, `zusatz-s6-*`, dazu `s10-zazen-25-erinnerung.json` aus S10). Eine Liste „alle Dateien“ ließe `testLieferungenKommenAusDenPaaren` (`KarteWocheUITests`) sofort an Dateien ohne `delivery` scheitern. Mit der Regel „trägt `delivery`“ wachsen die Schnitte 1 bis 3 von selbst hinein, und S10 stört nicht. Der feste Satz `kraft`, `rueckblick`, `dehnen` bleibt als benannte Konstanten.
3. **Ablehnung des Antwortart-Wechsels am Dienst (AC-7d, D6, D8).** `updateLocked` (`write-tools.ts`) vergleicht bei `kind: tracker` die Antwortart der höchsten bekannten **Lieferung** (neues optionales Feld `answerType` an `Known`, gefüllt in `fromDeliveries` aus `i.answer?.type`) mit `fields.answer?.type`. Ungleich (auch „vorher keine Antwort, jetzt eine“ und „vorher eine, jetzt keine“) lehnt der Dienst ab, nichts wird gespeichert. Ist die höchste Fassung nur in der Abschrift bekannt (`source: "transcript"`, die Abschrift trägt keine Antwortart: `TrackerEntry` in `transcripts.ts` Z. 18), entfällt der Vergleich; dann greift die App-Ablehnung (Entscheidung 4). Wortlaut, im Stil der vorhandenen Ablehnungen (`errorLine`: Pfad, Meldung, `Ausweg:`; `server/src/write-tools.ts` Z. 131 und 139):

   ```
   Die Lieferung wurde abgelehnt, nichts wurde gespeichert:
   /items/0/answer/type (items[0].answer.type): Die Antwortart einer Gewohnheit lässt sich nicht ändern (bisher „scale“, jetzt „note“). Ausweg: Behalte „scale“ in der Aktualisierung, oder ziehe die Gewohnheit mit item_withdraw zurück und liefere sie mit neuer itemId neu.
   ```

   Ist `answer` in der neuen Fassung nicht vorhanden, steht statt „jetzt „note““ der Text „jetzt ohne Antwort“; war vorher keine Antwort geliefert, steht statt „bisher „scale““ der Text „bisher ohne Antwort“. Der Pfad ist immer `/items/0/answer/type`. Eine Datei unter `Contracts/deliveries/invalid/` gibt es dafür nicht: ob der Wechsel falsch ist, hängt vom gespeicherten Stand ab, nicht von einer einzelnen Lieferung (Prüfer und Schema sehen nur die neue Lieferung). Der Vertrag nennt die Regel (Entscheidung 13).
4. **Eigener Ablehnungsgrund in der App (AC-7d).** `ClaudeTrackerGateway` meldet, warum `perform` scheitert (`AnswerTypeChanged` unterscheidbar von einem Speicherfehler, z. B. über eine lesbare Eigenschaft `failure` am Gateway); `ClaudeStore.apply` (Z. 178) gibt dann `rejected(code: "ANSWER_TYPE_CHANGED", reason: "Die Antwortart der Gewohnheit „<Name>“ lässt sich nicht ändern (answer.type); liefere sie unter einer neuen itemId neu.")` zurück statt `TRACKER_SAVE_FAILED`. `TRACKER_SAVE_FAILED` und `TRACKER_STORE_UNAVAILABLE` bleiben für echte Speicherfehler mit unverändertem Text. Der Grund geht an Claude (`delivery_status`); für Henning gibt es keinen neuen sichtbaren Text, keinen Dialog und keine Mitteilung.
5. **„Stille bis Tippen“ (AC-12, nur die Abweisung).** Der Prüfer weist `untilTap` im Stille-Abschnitt heute mit `FIELD_UNKNOWN` am Abschnittspfad ab (`index.ts` Z. 236 bis 238), also auch der Dienst (er ruft `validateDelivery`). Die Meldung sagt aber „Ein Stille-Abschnitt hat keine Atemzeiten („untilTap“)“ mit dem Ausweg „setze „type“: „breath““; das führt in die Irre. Neu (Prüfer, zählt nicht zur App-Grenze): eigene Meldung für diesen Fall, Grund „Stille gibt es nur mit fester Dauer („seconds“); „Stille bis Tippen“ gibt es nicht.“, Ausweg „Gib „seconds“ an, oder setze hinter die Stille einen eigenen Abschnitt „untilTap“: true (Halten bis Tippen).“ Code `FIELD_UNKNOWN`, Pfad `/items/0/sections/0` unverändert. Datei: `Contracts/deliveries/invalid/breath-untiltap-in-silence.json` (Name bewusst ohne Muster `breath-silence-…`, denn `server/test/meditation-stille.test.ts` Z. 160 bis 162 zählt alle `breath-silence-*` und erwartet genau 10). Dieser Dienst-Test ist von Anfang an grün (das Verhalten besteht schon); er ist ein Beleg-Test, kein roter Test, und der Abschlusskommentar sagt es so.
6. **Menüfarbe (AC-13).** Am Menü der Karte (`ChallengeTodayCard.endMenu`, Z. 276 bis 297) wird `.buttonStyle(.plain)` ergänzt, wie am Knopf in `TrackerRow` (Z. 106 bis 113: `Button`, `.buttonStyle(.plain)`, `.foregroundStyle(.secondary)`). Vorher wird die Ursache per Bild nachgestellt (Reihenfolge, Schritt 6). Zeigt das Bild vorher keinen Unterschied zwischen Wochenkarte und Tracker-Karte, wird nichts geändert und das im Abschlusskommentar mit den Bildern belegt (AC-13: „gleiche Farbe wie dort, kein neues Design“).
7. **Tagesangabe für `uitest-seed-session` (AC-14, nur DEBUG).** Neue Umgebungsvariable `UITEST_SEED_DAYS_AGO`, kommagetrennt, **parallel zu `UITEST_SEED_MINUTES`** (je Eintrag die Zahl der Tage zurück ab heute, 0 = heute; fehlt die Variable oder ist die Liste kürzer, gilt 0). Einheit mit `d > 0`: endet um 12:00 Uhr Ortszeit des Tages `heute − d` (Mittag, damit kein 18-Uhr-Wechsel und keine Mitternachtsgrenze eine Rolle spielt, vgl. Memory „cutoffHour“); Einheiten desselben Tages stehen hintereinander wie bisher. Einheiten mit `d = 0` verhalten sich unverändert (Ende eine Minute vor jetzt). Der Reset (`UITEST_SEED_RESET=1`) löscht schon ab Wochenbeginn der laufenden Woche (Z. 155) und deckt die zurückliegenden Tage ab. Die Sitzungen entstehen als echte Health-Einträge über denselben Weg wie bisher (`logWorkout`/`logMindfulness`), nicht als gesetzter Zustand.

   **Wochenbeginn (Lösung).** Der Test macht „heute“ zum dritten Tag der Woche, indem er den Wochenbeginn des Simulators setzt, statt die Uhr zu verstellen: Startargument `-AppleFirstWeekday "{gregorian = N;}"` mit `N = ((w − 3 + 7) mod 7) + 1`, `w` = Wochentag von heute (1 = Sonntag). Der Wochenbeginn ist eine echte Einstellung des Nutzers („Wochenbeginn wie am iPhone eingestellt“, Entscheidung 2 der Spec S9); die App und der Seed lesen sie über `Calendar.current` wie bisher. Damit gibt es an jedem Wochentag drei Tage (heute, gestern, vorgestern) in derselben Woche. **Vor der Umsetzung** wird belegt (Recherche in Apples Dokumentation und Foren, Ergebnis ins Issue; dann der rote Test), dass `Calendar.current` im Simulator den Schlüssel `AppleFirstWeekday` aus den Startargumenten übernimmt. Stand der Recherche vom 2026-12-07: kein Beleg gefunden, weder dafür noch dagegen; für `-AppleLocale` gibt es einen Bericht, dass eine abgeleitete Einstellung nicht folgte (Apple-Forum 678634). Der rote Test entscheidet. **Wird er nicht übernommen (Rückfall):** der Test prüft an jedem Wochentag die Zahl der herstellbaren Tage `min(3, Tage seit Wochenbeginn + 1)`, erwartet `k von 3` und das Soll als erreicht nur bei 3; die Fälle „drei Tage erreicht“ und „zweimal nach zwei Tagen“ sind dann an Wochentagen mit zu wenigen Tagen nur durch die Unit-Tests `testWeekWithThreeFulfilledDaysIsReached` und `testTimesTwoReachedAfterTwoDaysThreeNot` (nächstbester Beleg nach D4) belegt, die Grenze steht im Abschlusskommentar. Heute (2026-12-07) ist ein Montag: bei Wochenbeginn Montag ist nur ein Tag herstellbar, der Rückfall würde also gerade jetzt greifen.
8. **Kennungen statt deutschem Text (AC-15).** Neu in `ChallengeTodayCard`: `challengeMenuDelete_<itemId>` am Menüeintrag „Löschen“ (Z. 279, heute `Label("Delete", …)`) und `challengeDeleteConfirm_<itemId>` am Knopf der Rückfrage (Z. 293 bis 295, `Button("Delete", role: .destructive, …)`). `KarteWocheUITests` sucht beides über diese Kennungen und setzt `-AppleLanguages`/`-AppleLocale` nicht mehr (Z. 68, 109 entfallen), prüft aber auch keine andere Sprache. Die Rückfrage wird über die Kennung des Knopfes erkannt, nicht über `waitForDeleteQuestion` (das nach „löschen?“ sucht). **Offen bis zum roten Test:** ob die Kennung am Knopf in der Sprechblase ab iOS 26 im Zugriffsbaum erscheint (Memory „Rückfrage = Apple-Sprechblase“). Erscheint sie nicht, wird die Kennung zusätzlich an den Titel der Rückfrage gesetzt und der Knopf über `app.popovers`/`sheets` gefunden (Muster `questionButton` in `DeleteConfirmHelper.swift`, dort nicht ändern, siehe „Nicht anfassen“); eigener kleiner Helfer in `KarteWocheUITests`.
9. **Lieferung im offenen Reiter (AC-16).** Zuerst ein roter Test (S0-13); Code in `TrackerTab` nur, falls der Test den Fehler zeigt. Beide Ausgänge:
   - **Test grün:** Der Fehler tritt nicht auf; kein App-Code; der Abschlusskommentar nennt Testname, Protokollzeile und den Satz „Fehler nicht nachstellbar“.
   - **Test rot** (Karte erscheint mit `0/3`, obwohl eine Einheit von heute vorliegt, und wird ohne Hintergrund und Rückkehr nicht `1/3`): Vermutete Ursache ist, dass `reloadChallenges` (Z. 126 bis 130) den Zähler `sourceReload` setzt, `reloadWeekSources` (Z. 162) die Karten aber aus `@Query allTrackers` liest, der die neue Karte beim Auslösen noch nicht kennt. Behebung: `.task(id:)` (Z. 88) hängt zusätzlich an der Zahl der Tracker (`allTrackers.count`), sodass das Laden der Quellen mit dem Eintreffen der Karte erneut läuft; drei bis fünf Zeilen, keine neue Berechtigung, kein neuer Text. Der Test ist danach grün.
10. **Nebenbefunde.** AC-7a: PR #218 (nur `server/test/migrate.test.ts`, +13/−10, Branch `fix/migrate-test-sperre-parallel`) wird als Stand übernommen, ohne eigene Neuerfindung; AC-7b und AC-7c nach Entscheidung 11 und 12.
11. **Anmelde-Test „hinweg: ttl folgt der restlaufzeit“ (AC-7b).** Nachstellen mit fester Uhr, dann beheben. Befund aus dem Code: Der Test rechnet mit `Date.now() + Versatz` (`oauth-interaction.test.ts` Z. 73), der Dienst berechnet `ttl = min(MAX_TTL, floor(details.exp − now/1000))` (`oauth-interaction.ts` Z. 87) und speichert `expires_at = jetzt + ttl*1000`; `details.exp` der Interaktion liegt auf ganzen Sekunden, die Interaktion selbst läuft auf Millisekunden ab. Nach dieser Rechnung liegt die Zeile des Dienstes um bis zu knapp 2 Sekunden **vor** dem Ablauf der Interaktion (zweimal abgerundet: `exp` auf Sekunden, `ttl` auf Sekunden); die Prüfung des Tests erlaubt 1000 ms (Z. 258) und liegt damit je nach Millisekunden-Anteil von „jetzt“ an der Grenze. Das ist eine Annahme aus dem Code, die der rote Test belegen muss, bevor etwas geändert wird: eine Schleife (200 Durchläufe, Uhr fest auf einem Versatz, Millisekunden-Anteil über alle Werte verteilt) misst den größten Abstand `interaktion − zeile`; zeigt er Werte über 1000 ms, ist das der Beleg. **Behebung nur im Test**, nicht im Dienst: Abrunden ist die sichere Richtung (die Zeile lebt nie länger als die Interaktion). Die Prüfung lautet danach `0 ≤ interaktion − zeile < 2000` (nie später, höchstens zwei Rundungen früher). Alternative (verworfen): im Dienst aufrunden; das ließe die Zeile bis zu 1 s über das Ende der Interaktion hinaus leben und kippt die Eigenschaft „höchstens die Restzeit der Interaktion“ (Kommentar in `oauth-interaction.ts` Z. 79). Zeigt die Messung keinen Wert über 1000 ms, ist der Befund anders zu suchen (z. B. gemeinsame Datenbank mit parallelen Dateien); dann wird der Befund mit dem Messergebnis im Issue festgehalten, die Toleranz nicht auf Verdacht erhöht.
12. **`test_AC16_163_letzterAbschnittOhneEntfernen` (AC-7c).** Der Test besteht heute nur mit Wiederholung (`Scripts/run-uitests.sh` Z. 82 bis 83: `-retry-tests-on-failure -test-iterations 3`). Die Ursache ist noch nicht belegt. Verdächtig, aus dem Code des Tests: die feste Wartezeit von 1 s in Z. 397 statt einer Bedingung; der Zähler `removeButtons` über alle Nachfahren (Z. 398) zählt auch verdeckte Elemente (Memory „UI-Test: Überlagerungen“, „Atem-Karte Knopfsuche“); die Suche des Bearbeiten-Knopfes über `editButton(belowTitleAt:)` (Z. 407) nach dem Speichern (Wiederholungen verdecken wackliges Grün, #163). Vorgehen: zuerst messen, ohne Wiederholung, 10 Durchläufe (S0-6; dazu bekommt `Scripts/run-uitests.sh` die Schalter `UITEST_NO_RETRY=1` und `UITEST_ITERATIONS=<n>`, Vorgabe unverändert); die Stelle, an der ein Durchlauf scheitert, ist der Beleg; dann die Bedingung statt der Wartezeit bzw. die Suche so ändern, dass 10 von 10 Durchläufen bestehen. Der Test prüft weiter genau das Verhalten aus AC-16 (#163): der letzte Abschnitt ist nicht entfernbar. Ist die Ursache ein Fehler der App (nicht des Tests), steht er im Abschlusskommentar mit Verbleib und wird, wenn er klein ist, hier behoben.
13. **Vertrag (D10).** `DOCS/vertrag/lieferformat.md` wird im selben Änderungssatz fortgeschrieben, an genau zwei Stellen: (a) S9-Regeln, Zeile „Ändern und Zurücknehmen“ (heute Z. 141: „ein Wechsel der Antwortart bleibt ausgeschlossen“) und Tabelle „Wirkt oder wird abgelehnt“: neue Zeile „`answer.type` bei `item_update` (Wechsel)“, wirkt: „gleiche Antwortart wie in der bisherigen Lieferung“, wird abgelehnt: „anderer Wert oder fehlende bzw. neu hinzugekommene `answer`: `answer.type`; Ausweg: Antwortart behalten oder mit `item_withdraw` zurückziehen und mit neuer `itemId` neu liefern“; (b) Meditationsabschnitt (Z. 66, „kein `untilTap`“): Satz „„Stille bis Tippen“ gibt es nicht; Stille hat immer `seconds`, Halten bis Tippen ist ein eigener Abschnitt“ samt Verweis auf `invalid/breath-untiltap-in-silence.json`. Der Abschnitt „Erinnerung“ und alles zu S10 bleibt unberührt, damit die Fortschreibung von S10 nicht kollidiert. `Scripts/test-vertrag.sh` wird nicht angefasst (siehe „Nicht anfassen“) und muss grün bleiben; `felder.json` ändert sich nicht (kein neues Feld).

## Acceptance Criteria

Eigene Nummern S0-1 bis S0-15. „Issue-AC“ ist das Kriterium in #229, „D“ der Punkt der Definition of Done. Test-Art: Dienst = `server/test/` (Node, `npm run test:local`), Prüfer = `Contracts/validator/test/`, Unit = `LeanHealthTimerTests`, UI = `LeanHealthTimerUITests`, Skript = `Tests/release/`.

| Nr | Prüfbares Kriterium | Issue-AC | D | Beleg (Art, Datei, Testname) |
|---|---|---|---|---|
| S0-1 | Das Gerüst der Kette liegt in `server/test/kette.ts`; `karte-s9.test.ts` importiert nur noch und besteht unverändert (alle bisherigen Testnamen); `kette.ts` wird nicht als Test geladen. | AC-3 (Gerüst) | D2 | Dienst `server/test/karte-s9.test.ts`: alle bestehenden Tests unverändert grün; neu `server/test/kette-geruest.test.ts`: `testKetteTsEnthaeltKeinenTest` (Datei liegt nicht unter `test/*.test.ts`, exportiert `chainOf`, `pair`, `applyChange`, `normalized`, `trackerInputFrom`, `challengeInputFrom`) |
| S0-2 | Lieferprobe über das Gerüst: S9-Kette Kraft (Eingabe → Dienst → `delivery`) läuft durch `chainOf(t, "tracker_create", file)`, und die App speist genau dieses `delivery` ein. | AC-3 | D1, D2 | Dienst `karte-s9.test.ts`: `testKetteKraftInputErzeugtDelivery`, `testKetteWochenrueckblickInputErzeugtDelivery`, `testKetteDehnenInputErzeugtDelivery` (jetzt über `kette.ts`); UI `KarteWocheUITests/testKraftDreimalDieWocheZeigtNullVonDrei` und `testLieferungenKommenAusDenPaaren` unverändert grün |
| S0-3 | `ChainDelivery.allFiles` liest den Ordner und liefert genau die Paare mit `delivery`; Dateien ohne `delivery` (S1 bis S8, S11, S10) und neue Paare ändern den Satz ohne Codeänderung. | AC-3 | D2 | UI-Test ohne App-Start: `LeanHealthTimerUITests/KetteGeruestUITests/testAllFilesLiestDenOrdnerUndNurPaareMitDelivery` (Satz enthält Kraft, Wochenrückblick, Dehnen, nie `s10-…`, nie `s1-…`) |
| S0-4 | AC-7a: Der wackelnde Test der Datenbank-Sperre besteht bei parallelem Lauf (Stand PR #218). | AC-7a | D13 | Dienst `server/test/migrate.test.ts`: `AC-3: after a failed run the lock is free and a repaired run finishes (S3)` grün in 5 Läufen der ganzen Dienst-Suite hintereinander (`npm run test:local`), Protokoll im Abschluss |
| S0-5 | AC-7b: Der Anmelde-Test wird mit fester Uhr nachgestellt (rot, wenn die Annahme stimmt), die Prüfung gilt danach für jeden Millisekunden-Anteil. | AC-7b | D13 | Dienst `server/test/oauth-interaction.test.ts`: neu `hinweg: ttl folgt der restlaufzeit, für jeden Millisekunden-Anteil` (200 Durchläufe, Schranke `0 ≤ interaktion − zeile < 2000`); bestehender Test `hinweg: ttl folgt der restlaufzeit` danach 20 Läufe hintereinander ohne Fehler |
| S0-6 | AC-7c: `test_AC16_163_letzterAbschnittOhneEntfernen` besteht ohne Wiederholung, 10 von 10 Durchläufen. | AC-7c | D13 | UI `AtemSectionsUITests/test_AC16_163_letzterAbschnittOhneEntfernen`, Aufruf `UITEST_NO_RETRY=1 UITEST_ITERATIONS=10 ./Scripts/run-uitests.sh AtemSectionsUITests/test_AC16_163_letzterAbschnittOhneEntfernen`, Protokoll `Executed 10 tests`, 0 Fehler; Messung vorher (rot) im Issue |
| S0-7 | AC-7d (Dienst): `item_update` einer Gewohnheit mit anderer Antwortart wird abgelehnt mit Feldpfad `/items/0/answer/type`, Grund und Ausweg (Wortlaut Entscheidung 3), nichts gespeichert; dasselbe Update mit gleicher Antwortart wird angenommen. | AC-7d | D6, D8 | Dienst `server/test/antwortart-wechsel.test.ts`: `testWechselSkalaZuNotizWirdAbgelehntMitFeldpfadGrundUndAusweg`, `testWechselNotizZuSkalaWirdAbgelehnt`, `testAntwortEntferntWirdAbgelehnt`, `testAntwortNeuHinzugekommenWirdAbgelehnt`, `testGleicheAntwortartWirdAngenommen`, `testAbgelehnterWechselSpeichertNichts` (Anzahl Lieferungen unverändert) |
| S0-8 | AC-7d (App): Die App meldet für den Wechsel `ANSWER_TYPE_CHANGED` mit Feldpfad `answer.type` und Ausweg; echte Speicherfehler melden weiter `TRACKER_SAVE_FAILED` mit unverändertem Text; der vorhandene Tracker bleibt unverändert. | AC-7d | D6 | Unit `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests`: neu `testChangingAnswerTypeIsRejectedWithOwnCode` (Code, Text enthält `answer.type`, Text enthält nicht „später neu liefern“); bestehend `testChangingAnswerTypeIsRejected` (Z. 778) und der Fall um Z. 425 (`TRACKER_SAVE_FAILED`) bleiben grün |
| S0-9 | AC-12 (Abweisung): „Stille bis Tippen“ wird am Dienst mit Feldpfad, Grund und Ausweg abgewiesen; Datei unter `invalid/`; der Leser der App lehnt sie ab. | AC-12 | D6 | Dienst `server/test/meditation-stille.test.ts`: neu `testStilleBisTippenWirdAmDienstAbgelehnt` (Pfad `items[0].sections[0]`, Text „Stille gibt es nur mit fester Dauer“, „Ausweg“, nichts gespeichert; Beleg-Test, schon grün); Prüfer `Contracts/validator/test/meditation-stille.test.ts`: `Stille mit untilTap ungültig` ergänzt um die Meldung, plus `invalid/breath-untiltap-in-silence.json` (`schemaRejects` so, wie das Schema entscheidet); Unit `LeanHealthTimerTests/ClaudeMeditationSilenceTests/testReaderRejectsStilleBisTippen` (liest die `invalid/`-Datei, `readBreath` meldet einen Fehler) |
| S0-10 | AC-13: Das „…“-Menü der Wochenkarte ist im dunklen Erscheinungsbild so gut sichtbar wie der Knopf der Tracker-Karte (Angleichen an `TrackerRow`); Beleg Bild hell und dunkel vorher und nachher. Zeigt das Bild vorher keinen Unterschied, wird nichts geändert und das belegt. | AC-13 | D3, D12 | Bilder (kein automatischer Test möglich: eine Farbe ist im Zugriffsbaum nicht lesbar): `simctl recordVideo` + `ffmpeg` im Issue, vier Einzelbilder; bestehende `KarteWocheUITests/testKarteHatKeinenRhythmusEditor` bleibt grün (Menü bleibt bedienbar nach `.buttonStyle(.plain)`) |
| S0-11 | AC-14: Eine Sitzung je Tag an drei verschiedenen Tagen derselben Woche (echte Health-Einträge über `uitest-seed-session` mit Tagesangabe) ergibt „3 von 3“ und die Woche als erreicht; bei „zweimal“ nach zwei Tagen „2 von 2“. | AC-14 | D4 | UI `KarteWocheUITests/testWocheErreichtNachDreiTagenAufEchtemWeg` (Kraft `delivery`, Seed Workout `15,15,15`, Tage `0,1,2`, `challengeWeekLine` `3/3`, Punkte mit drei `x`, keine Eingabe) und `testZweiMalErreichtNachZweiTagenAufEchtemWeg` (Kraft `update.delivery`, Seed `15,15`, Tage `0,1`: `2/2`); Rückfall siehe Entscheidung 7 |
| S0-12 | AC-15: `KarteWocheUITests` findet Menüeintrag „Löschen“ und Knopf der Rückfrage über Kennungen; die Klasse sucht keinen deutschen Text zum Löschen und erzwingt keine Sprache. | AC-15 | D9 | UI `KarteWocheUITests/testKarteHatKeinenRhythmusEditor`, `testKarteLaesstSichLoeschenUndVerschwindet` (umgestellt auf `challengeMenuDelete_<itemId>`, `challengeDeleteConfirm_<itemId>`); Skript `Tests/release/test-229-0-umfang.sh` prüft, dass `KarteWocheUITests.swift` weder `AppleLanguages` noch `"Löschen"` enthält; die Klasse läuft zusätzlich einmal mit englischer Sprache des Simulators grün |
| S0-13 | AC-16: Eine Wochenkarte mit Selbstfüllung, die geliefert wird, während „Heute“ offen ist, zählt ihre Quelle sofort (`1/3` bei vorhandener Einheit von heute), ohne Hintergrund und Rückkehr. | AC-16 | D4 | UI `KarteWocheUITests/testLieferungImOffenenReiterZaehltQuelleSofort` (Lauf 1: nur Seed Workout 15, beenden; Lauf 2: `UITEST_CLAUDE_DELAY=6`, Kraft `delivery`, Reiter „Heute“ offen, vor der Lieferung keine Karte, danach `1/3`); rot → Behebung `TrackerTab`, grün → kein App-Code, Aussage im Abschluss |
| S0-14 | Bestand und Umfang: Komplette Suiten grün; App-Code höchstens 250 Zeilen in höchstens 5 Dateien; keine Funktion über 50 Zeilen; die „Nicht anfassen“-Dateien ohne Diff gegen `origin/main`. | alle | D7, D11 | Skript `Tests/release/test-229-0-umfang.sh` (Muster `test-177-umfang.sh`); Unit-Suite, `KarteWocheUITests/`, `ClaudeGewohnheitUITests/`, `ChallengeHeuteKarteUITests/`, `AtemSectionsUITests/`, Dienst-Suite, Prüfer-Suite, `Scripts/test-vertrag.sh`; Protokolle mit `Executed N tests`, N ≥ 1 |
| S0-15 | Vertrag fortgeschrieben: Wechsel der Antwortart (Dienst lehnt ab) und „Stille bis Tippen“ stehen im Vertrag, im selben Änderungssatz. | AC-7d, AC-12 | D10 | `Scripts/test-vertrag.sh` und `server/test/vertrag.test.ts` grün (beide nicht geändert); Prüfpunkt im Abschluss: die zwei Stellen in `lieferformat.md` benannt |

Dieselben Kriterien als Liste (Format für die Werkzeuge des Workflows; Wortlaut wie Spalte „Prüfbares Kriterium“, Belege stehen in der Tabelle):

- **AC-S0-1:** Das Gerüst der Kette liegt in `server/test/kette.ts`; `karte-s9.test.ts` importiert nur noch und besteht unverändert (alle bisherigen Testnamen); `kette.ts` wird nicht als Test geladen.
- **AC-S0-2:** Lieferprobe über das Gerüst: S9-Kette Kraft (Eingabe → Dienst → `delivery`) läuft durch `chainOf(t, "tracker_create", file)`, und die App speist genau dieses `delivery` ein.
- **AC-S0-3:** `ChainDelivery.allFiles` liest den Ordner und liefert genau die Paare mit `delivery`; Dateien ohne `delivery` (S1 bis S8, S11, S10) und neue Paare ändern den Satz ohne Codeänderung.
- **AC-S0-4:** AC-7a: Der wackelnde Test der Datenbank-Sperre besteht bei parallelem Lauf (Stand PR #218).
- **AC-S0-5:** AC-7b: Der Anmelde-Test wird mit fester Uhr nachgestellt (rot, wenn die Annahme stimmt), die Prüfung gilt danach für jeden Millisekunden-Anteil.
- **AC-S0-6:** AC-7c: `test_AC16_163_letzterAbschnittOhneEntfernen` besteht ohne Wiederholung, 10 von 10 Durchläufen.
- **AC-S0-7:** AC-7d (Dienst): `item_update` einer Gewohnheit mit anderer Antwortart wird abgelehnt mit Feldpfad `/items/0/answer/type`, Grund und Ausweg (Wortlaut Entscheidung 3), nichts gespeichert; dasselbe Update mit gleicher Antwortart wird angenommen.
- **AC-S0-8:** AC-7d (App): Die App meldet für den Wechsel `ANSWER_TYPE_CHANGED` mit Feldpfad `answer.type` und Ausweg; echte Speicherfehler melden weiter `TRACKER_SAVE_FAILED` mit unverändertem Text; der vorhandene Tracker bleibt unverändert.
- **AC-S0-9:** AC-12 (Abweisung): „Stille bis Tippen“ wird am Dienst mit Feldpfad, Grund und Ausweg abgewiesen; Datei unter `invalid/`; der Leser der App lehnt sie ab.
- **AC-S0-10:** AC-13: Das „…“-Menü der Wochenkarte ist im dunklen Erscheinungsbild so gut sichtbar wie der Knopf der Tracker-Karte (Angleichen an `TrackerRow`); Beleg Bild hell und dunkel vorher und nachher. Zeigt das Bild vorher keinen Unterschied, wird nichts geändert und das belegt.
- **AC-S0-11:** AC-14: Eine Sitzung je Tag an drei verschiedenen Tagen derselben Woche (echte Health-Einträge über `uitest-seed-session` mit Tagesangabe) ergibt „3 von 3“ und die Woche als erreicht; bei „zweimal“ nach zwei Tagen „2 von 2“.
- **AC-S0-12:** AC-15: `KarteWocheUITests` findet Menüeintrag „Löschen“ und Knopf der Rückfrage über Kennungen; die Klasse sucht keinen deutschen Text zum Löschen und erzwingt keine Sprache.
- **AC-S0-13:** AC-16: Eine Wochenkarte mit Selbstfüllung, die geliefert wird, während „Heute“ offen ist, zählt ihre Quelle sofort (`1/3` bei vorhandener Einheit von heute), ohne Hintergrund und Rückkehr.
- **AC-S0-14:** Bestand und Umfang: Komplette Suiten grün; App-Code höchstens 250 Zeilen in höchstens 5 Dateien; keine Funktion über 50 Zeilen; die „Nicht anfassen“-Dateien ohne Diff gegen `origin/main`.
- **AC-S0-15:** Vertrag fortgeschrieben: Wechsel der Antwortart (Dienst lehnt ab) und „Stille bis Tippen“ stehen im Vertrag, im selben Änderungssatz.

**Zuordnung zu D1 bis D14.** D1 Lieferprobe: S0-2, S0-7 (Begründung oben). D2 Kette geschlossen: S0-1 bis S0-3 (für S9; S1 bis S8 und S11 in den Schnitten 1 bis 3). D3 Wirkung je Angabe: nicht neu in diesem Schnitt (keine neue Angabe); S0-10 belegt die Anzeige des Menüs. D4 echter Weg: S0-11, S0-13. D5 ältere App: trifft nicht zu (kein neues Feld, kein neues Format; die Fassungsregeln von S9 gelten unverändert). D6 Ablehnung: S0-7 bis S0-9. D7 Bestand: S0-14. D8 Ändern und Zurücknehmen: S0-7 (Antwortart bei `item_update`). D9 Oberfläche: S0-12 (Kennungen, kein neuer Text, kein neues Bedienelement, kein Hinweis „von Claude“). D10 Vertrag: S0-15. D11 Tests: S0-14. D12 Durchlauf: Abschnitt „Durchlauf“. D13 Nebenbefunde: S0-4 bis S0-6 (AC-7a bis AC-7c) und S0-7/S0-8. D14 Gegenprüfung: folgt nach Auslieferung durch den Tech Lead, nicht Sache dieser Sitzung.

## Reihenfolge (Lieferprobe zuerst)

1. **PR #218 auf den Stand setzen** (S0-4): nur `server/test/migrate.test.ts`, +13/−10; vor dem Übernehmen prüfen, dass der Branch gegen den aktuellen Hauptstand konfliktfrei ist. Danach die Dienst-Suite 5-mal hintereinander laufen lassen (Beleg S0-4).
2. **Erster roter Test (Lieferprobe, S0-1/S0-2/S0-7 zusammen):** `karte-s9.test.ts` importiert aus `./kette.ts` (Datei fehlt noch → alle S9-Dienst-Tests rot), und `server/test/antwortart-wechsel.test.ts` (Wechsel wird heute **angenommen** → rot). Rot-Protokolle sichern.
3. Rot: `ClaudeTrackerAnnahmeTests/testChangingAnswerTypeIsRejectedWithOwnCode` (S0-8) und `KetteGeruestUITests/testAllFilesLiestDenOrdnerUndNurPaareMitDelivery` (S0-3).
4. Rot: UI `testWocheErreichtNachDreiTagenAufEchtemWeg`, `testZweiMalErreichtNachZweiTagenAufEchtemWeg` (S0-11; Tagesangabe fehlt), `KarteWocheUITests` über Kennungen (S0-12; Kennungen fehlen), `testLieferungImOffenenReiterZaehltQuelleSofort` (S0-13; kann gleich grün sein, dann wird das so festgehalten), Anmelde-Test mit fester Uhr (S0-5), `test_AC16_163` ohne Wiederholung gemessen (S0-6), Beleg-Test „Stille bis Tippen“ (S0-9; schon grün, der Prüfer-Test mit der Datei ist rot, solange die Datei fehlt).
5. Grün machen, in dieser Reihenfolge: `kette.ts` und `ChainDelivery.allFiles`; Dienst (Entscheidung 3); App (Entscheidung 4); Kennungen und Seed (Entscheidungen 7 und 8); Prüfer-Meldung und Datei (Entscheidung 5); Anmelde-Test; `test_AC16_163`; `TrackerTab` nur, falls Schritt 4 rot war.
6. **AC-13:** Bild hell und dunkel **vor** der Änderung (Video mit `xcrun simctl io <Gerät> recordVideo`, Einzelbilder mit ffmpeg-fps-Filter, nie `simctl io screenshot`; Erscheinungsbild mit `xcrun simctl ui <Gerät> appearance light|dark`); Ursache der schlechteren Sichtbarkeit am Bild belegen; dann `.buttonStyle(.plain)` am Menü, Bild danach (S0-10).
7. Vertrag (Entscheidung 13), `Tests/release/test-229-0-umfang.sh`, `CLAUDE.md` (Startargument `UITEST_SEED_DAYS_AGO` unter „Startargumente für UI-Tests“) und `Meditationstimer iOS/CLAUDE.md` (Kennungen der Karte unter „Tageskarte“; kein neuer Abschnitt).
8. Komplettläufe (Unit, `KarteWocheUITests/`, Bestandsklassen, Dienst, Prüfer, `Scripts/test-vertrag.sh`), Durchlauf im Simulator.

## Scope

Grenze: App-Code höchstens 250 Zeilen (Schätzung **30 bis 45**); Tests, `Contracts/`, `server/`, `Scripts/`, Katalog und `DOCS/` zählen nicht; Funktionen höchstens 50 Zeilen; höchstens 5 App-Dateien.

### App-Code (zählt)

| Datei | Änderung | Zeilen ca. |
|---|---|---|
| `Meditationstimer iOS/Models/ClaudeTrackerGateway.swift` | MODIFY: Fehlergrund lesbar machen (`AnswerTypeChanged` unterscheidbar von Speicherfehler) | 10 |
| `Meditationstimer iOS/Models/ClaudeStore.swift` | MODIFY: `ANSWER_TYPE_CHANGED` mit Text statt `TRACKER_SAVE_FAILED` bei diesem Grund | 6 |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY: `.buttonStyle(.plain)` am Menü; zwei Kennungen | 4 |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | MODIFY, nur DEBUG: `UITEST_SEED_DAYS_AGO` in `seedUITestSession` (Funktion bleibt ≤ 50 Zeilen, sonst auslagern) | 15 |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY nur falls S0-13 rot ist: `.task(id:)` zusätzlich an der Zahl der Tracker | 0 bis 5 |

Summe 35 bis 40 (Spanne 30 bis 45), vier Dateien, mit `TrackerTab` fünf.

### Tests App

| Datei | Änderung |
|---|---|
| `LeanHealthTimerUITests/ChainDelivery.swift` | MODIFY: `allFiles` aus dem Ordner (nur Dateien mit `delivery`), Konstanten bleiben |
| `LeanHealthTimerUITests/KarteWocheUITests.swift` | MODIFY: Kennungen statt „Löschen“, Sprache nicht erzwungen; 3 neue Tests (S0-11, S0-13) |
| `LeanHealthTimerUITests/KetteGeruestUITests.swift` | CREATE: S0-3 |
| `LeanHealthTimerUITests/AtemSectionsUITests.swift` | MODIFY: Bedingung statt fester Wartezeit o. ä. (S0-6) |
| `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift` | MODIFY: ein Test (S0-8) |
| `LeanHealthTimerTests/ClaudeMeditationSilenceTests.swift` | MODIFY: ein Test (S0-9) |

### Dienst

| Datei | Änderung |
|---|---|
| `server/src/write-tools.ts` | MODIFY: `answerType` an `Known`, Vergleich in `updateLocked` (ca. 15 Zeilen) |
| `server/test/kette.ts` | CREATE (Gerüst) |
| `server/test/karte-s9.test.ts` | MODIFY: nur noch Importe aus `./kette.ts` (Zeilen 25 bis 62 und 177 bis 182 wandern) |
| `server/test/kette-geruest.test.ts` | CREATE |
| `server/test/antwortart-wechsel.test.ts` | CREATE |
| `server/test/meditation-stille.test.ts` | MODIFY: ein Test |
| `server/test/migrate.test.ts` | MODIFY: Stand PR #218 |
| `server/test/oauth-interaction.test.ts` | MODIFY: Schranke und Schleifentest |

### Contracts und Werkzeug

| Datei | Änderung |
|---|---|
| `Contracts/deliveries/invalid/breath-untiltap-in-silence.json` | CREATE (Name wie in Entscheidung 5) |
| `Contracts/validator/src/messages.ts`, `Contracts/validator/src/index.ts` | MODIFY: eigene Meldung für `untilTap` im Stille-Abschnitt |
| `Contracts/validator/test/meditation-stille.test.ts` | MODIFY: Meldung geprüft |
| `Scripts/run-uitests.sh` | MODIFY: `UITEST_NO_RETRY`, `UITEST_ITERATIONS` (Vorgabe unverändert) |
| `Tests/release/test-229-0-umfang.sh` | CREATE (Muster `test-177-umfang.sh`) |

### Doku

`DOCS/vertrag/lieferformat.md` (zwei Stellen, Entscheidung 13), `CLAUDE.md` (Startargument `UITEST_SEED_DAYS_AGO`), `Meditationstimer iOS/CLAUDE.md` (Kennungen der Karte), diese Spec; im Abschluss Bilder unter `DOCS/artifacts/feat-229-wirkungsnachweis/` (`git add -f`, Ordner ist ignoriert).

## Nicht anfassen

Parallel läuft S10 #178 (Erinnerungen, Branch `origin/worktree-feat-178-erinnerung`). Diese Dateien bleiben ohne Diff; `Tests/release/test-229-0-umfang.sh` prüft es gegen `origin/main`:

- `server/test/vertrag.test.ts`
- `Scripts/test-vertrag.sh`
- `LeanHealthTimerUITests/LoeschenRueckfrageUITests.swift`
- `LeanHealthTimerUITests/ReminderListUITests.swift`
- `Contracts/deliveries/vertrag/s10-*.json`
- alle Erinnerungs-Tests (`ReminderTap*`, `SmartReminderEngine*`, `server/test/mcp-reminder.test.ts`)

Zusätzlich bewusst unverändert, weil S10 sie mitnutzt: `LeanHealthTimerUITests/DeleteConfirmHelper.swift` (die neuen Suchen der Karte stehen als eigener Helfer in `KarteWocheUITests`). `lieferformat.md` wird nur an den zwei genannten Stellen geändert, der Abschnitt „Erinnerung“ bleibt unberührt; vor jeder Auslieferung wird der Hauptstand eingearbeitet.

## Durchlauf (D12)

Im Simulator (iPhone 17 Pro, iOS 27.2), als Nutzer, mit dem Stand, der ausgeliefert wird; nichts auf Geräten von Henning:

1. Kraft dreimal die Woche über das neue Gerüst einspeisen (`delivery` aus dem Paar): Karte mit sieben Punkten und „0 von 3 diese Woche“.
2. Menü der Karte hell und dunkel als Bild (Video + ffmpeg), neben dem Knopf einer Tracker-Karte; vor und nach AC-13.
3. Sitzungen an drei Tagen der Woche (Wochenbeginn so gesetzt, dass heute der dritte Tag ist): Karte zeigt „3 von 3“, Eingabe weg.
4. Reiter „Heute“ offen lassen, Lieferung eintreffen lassen: Quelle zählt sofort.
5. Karte löschen über Menü und Rückfrage bei englischer Sprache des Simulators (kein deutscher Text nötig).
6. Wechsel der Antwortart: Gewohnheit mit Skala liefern, Aktualisierung mit Notiz einspeisen. Die Ablehnung wird über den Unit-Pfad der App belegt; im Simulator zusätzlich, ob die App für Henning nichts anzeigt (kein Dialog, kein Hinweis). Ein Lauf gegen einen laufenden Dienst gehört nicht in diesen Schnitt (Kettenprobe #230).
7. Atem-Editor: letzter Abschnitt nicht entfernbar, 10 Läufe ohne Wiederholung.

Bilder (hell und dunkel) und Videoausschnitte im Issue (D12).

## Test Plan

„Unit“, „UI“, „Dienst“, „Prüfer“, „Skript“ wie oben. UI-Läufe immer als `./Scripts/run-uitests.sh Klasse/Methode` oder `Klasse/`; ein Lauf zählt nur mit `Executed N tests`, N ≥ 1; vorher Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen. UI-Tests prüfen nie festen deutschen Text (CI läuft englisch): Kennungen und `accessibilityValue`. Dienst-Tests mit `npm run test:local` in `server/`.

### Automated Tests (TDD RED)

- [ ] **RED 1 (Lieferprobe):** `karte-s9.test.ts` mit Import aus `./kette.ts` (Datei fehlt: rot) und `antwortart-wechsel.test.ts` (Wechsel wird angenommen: rot); beides im selben Lauf gesichert.
- [ ] Dienst: `testWechselSkalaZuNotizWirdAbgelehntMitFeldpfadGrundUndAusweg`, `testWechselNotizZuSkalaWirdAbgelehnt`, `testAntwortEntferntWirdAbgelehnt`, `testAntwortNeuHinzugekommenWirdAbgelehnt`, `testGleicheAntwortartWirdAngenommen`, `testAbgelehnterWechselSpeichertNichts`; `testKetteTsEnthaeltKeinenTest`; `testStilleBisTippenWirdAmDienstAbgelehnt`.
- [ ] Prüfer: `Stille mit untilTap ungültig` mit Meldung; Datei `breath-untiltap-in-silence.json`.
- [ ] Unit: `testChangingAnswerTypeIsRejectedWithOwnCode`, `testReaderRejectsStilleBisTippen`.
- [ ] UI: `testAllFilesLiestDenOrdnerUndNurPaareMitDelivery`, `testWocheErreichtNachDreiTagenAufEchtemWeg`, `testZweiMalErreichtNachZweiTagenAufEchtemWeg`, `testLieferungImOffenenReiterZaehltQuelleSofort`, umgestellte `testKarteHatKeinenRhythmusEditor` und `testKarteLaesstSichLoeschenUndVerschwindet`.
- [ ] Dienst: `hinweg: ttl folgt der restlaufzeit, für jeden Millisekunden-Anteil`; `migrate.test.ts` im Stand PR #218.
- [ ] UI: `test_AC16_163_letzterAbschnittOhneEntfernen` 10 von 10 ohne Wiederholung.
- [ ] Skript: `Tests/release/test-229-0-umfang.sh`.
- [ ] RED-Beleg: Protokolle der roten Läufe (RED 1 und die UI-Tests der Tagesangabe, der Kennungen) im Issue; ausdrücklich benannt, welche Tests schon grün starten (S0-9 Dienst, möglicherweise S0-13) und warum.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| S9 #177 (Kette Kraft, `ChainDelivery`, `karte-s9.test.ts`) | Vorgänger, ausgeliefert | `origin/main` 6635a19 |
| PR #218 (`server/test/migrate.test.ts`) | wird übernommen (S0-4) | offen, Branch `fix/migrate-test-sperre-parallel` |
| S10 #178 (Erinnerungen) | läuft parallel, keine gemeinsame Datei (Abschnitt „Nicht anfassen“) | in Arbeit |
| #233, #234, #235 (Schnitte 1 bis 3) | Nachfolger, bauen auf dem Gerüst auf | offen |

Keine neue Bibliothek, kein neues Werkzeug.

## Definition of Done

- [ ] S0-1 bis S0-15 einzeln belegt (Testname und Protokollzeile bzw. Bild), im Kommentar am Issue #229
- [ ] Build ohne Fehler; Unit-Suite, die UI-Klassen aus S0-14, Dienst-Suite, Prüfer-Suite und `Scripts/test-vertrag.sh` grün, jeweils mit `Executed N tests`, N ≥ 1
- [ ] `test_AC16_163_letzterAbschnittOhneEntfernen` 10 von 10 ohne Wiederholung
- [ ] `Tests/release/test-229-0-umfang.sh` grün (App-Code ≤ 250 Zeilen, ≤ 5 Dateien, „Nicht anfassen“ ohne Diff)
- [ ] Rot-Protokolle vor der Umsetzung gesichert; benannt, welche Tests schon grün starten
- [ ] Bilder hell und dunkel vor und nach AC-13 im Issue (Video + ffmpeg)
- [ ] `DOCS/vertrag/lieferformat.md` an den zwei Stellen fortgeschrieben, im selben Änderungssatz
- [ ] Durchlauf im Simulator mit dem ausgelieferten Stand, Belege im Issue (D12)
- [ ] Hauptstand vor der Auslieferung eingearbeitet; #229 bleibt offen („Teil von #229“)

## Nicht Teil

- Schnitte 1 bis 3: Paare und Wirkungstests für S1 bis S8 und S11 (#233 Gewohnheiten, #234 Workout, #235 Meditation samt Sperrbildschirm mit AC-9 bis AC-11 und dem Vermerk aus AC-12). #229 bleibt offen bis nach Schnitt 3 (AC-8, Abschlusskommentar mit den Tabellen aus AC-1).
- Neue Inhaltsarten, neue Felder, Änderung der Fassungsregeln, Schemaänderung der Tracker-Datenbank.
- Neues Design, neuer sichtbarer Text, neue Anlege- oder Bearbeiten-Oberfläche, Hinweis „von Claude“ (PO 2026-11-30).
- Änderungen an den Dateien aus „Nicht anfassen“ und an Erinnerungen.
- Eine stellbare Uhr für die App (siehe „Alternativen“).

## Seiteneffekte

- Keine neuen Berechtigungen, keine AppStorage-Änderung, keine Datenbankänderung, keine Audio-Dateien, keine neue Abhängigkeit.
- Dienst: `item_update` einer Gewohnheit mit anderer Antwortart wird jetzt am Dienst abgelehnt (vorher angenommen und von der App abgelehnt). Nichts, was vorher funktionierte, wird abgelehnt (die App hat jeden solchen Wechsel schon abgelehnt); er scheitert nur früher und mit klarem Grund.
- Prüfer: eine geänderte Meldung für `untilTap` im Stille-Abschnitt (Code und Pfad unverändert); die Bestandsdateien unter `valid/` und `invalid/` ändern ihr Ergebnis nicht.
- App: `ANSWER_TYPE_CHANGED` ist ein neuer Ablehnungscode; er erscheint nur im Ergebnis an Claude.
- `UITEST_SEED_DAYS_AGO` gibt es nur in DEBUG; `AppleFirstWeekday` setzt nur der Test per Startargument; die ausgelieferte App liest nichts davon zusätzlich.

## Risiken

- **Wochenbeginn im Simulator:** Wird `AppleFirstWeekday` nicht übernommen, greift der Rückfall (Entscheidung 7); am Montag ist dann nur ein Tag herstellbar, und AC-14 ist auf Unit-Ebene belegt, mit benannter Grenze (D4).
- **Rückfrage-Sprechblase:** Kennung am Knopf in der Sprechblase evtl. nicht im Baum (Entscheidung 8); Rückfall benannt.
- **`test_AC16_163`:** Ursache nicht belegt (Entscheidung 12); steckt sie in der App, wächst der App-Code, bleibt aber weit unter 250 Zeilen.
- **Anmelde-Test:** Die Annahme (zwei Rundungen) ist durch Messung zu belegen; zeigt die Messung etwas anderes, kommt der Befund mit Ergebnis ins Issue, keine Toleranz auf Verdacht.
- **Hintergrund-Läufe:** keine zwei UI-Läufe auf einem Simulator (Memory „Subagent-Hintergrundlauf“); Sperrdatei prüfen.
- **S10 parallel:** Hauptstand vor jeder Auslieferung einarbeiten; `lieferformat.md` und der Ordner `vertrag/` können sich überschneiden.
- **Ton:** UI-Läufe sind stumm; Mac nie selbst stumm schalten.
- **Dienst-Suite:** `npm run test:local` braucht wegwerfbares Postgres und Node ≥ 26.

## Alternativen

- **Tagesangabe (S0-11, Entscheidung 7).** Gewählt: Tagesangabe am Seed plus Wochenbeginn per Startargument (einfachster Weg: eine Variable, echte Health-Einträge, keine Änderung der ausgelieferten Logik). Alternative A: stellbare Uhr für „heute“ in der App (Startargument `uitest-today`). Verworfen: sie wäre ein direkt gesetzter Zustand und nach D4 kein echter Weg; sie liefe durch `TrackerTab`/`ChallengeToday` und brächte Testcode in den Produktpfad (mehr App-Zeilen, mehr Risiko). Alternative B: nur Unit-Test am Rechenkern (heutiger Stand). Verworfen: genau das bemängelt AC-14. Alternative C: nur die Tage seit Wochenbeginn nutzen und an Wochenanfängen überspringen. Verworfen als Hauptweg, weil gerade heute (Montag) nichts zu prüfen bliebe; bleibt als Rückfall mit Grenzbeleg.
- **Antwortart-Wechsel (S0-7/S0-8).** Gewählt: Dienst lehnt ab (früh, mit Pfad, Grund, Ausweg) und die App meldet einen eigenen Grund (zweite Verteidigungslinie für Fälle ohne Lieferungs-Stand am Dienst). Alternative A: nur den Dienst ablehnen lassen, die App unverändert. Verworfen: der Dienst kennt die Antwortart nur aus Lieferungen, nicht aus der Abschrift (`TrackerEntry`); dort bliebe der irreführende Text „bitte später neu liefern“. Alternative B: nur die App ändern. Verworfen: die Ablehnung käme erst nach dem Abholen; Claude sieht den Grund später, und der Auftrag liegt schon beim Dienst. Alternative C: den Wechsel zulassen und den Tracker neu anlegen. Verworfen: sie kippt die Entscheidung aus #173 („Wechsel der Antwortart wird abgelehnt“) und verlöre den Verlauf (Eigenes unberührt).
- **Gerüst (S0-1/S0-3).** Gewählt: eine Hilfsdatei `kette.ts` und `allFiles` aus dem Ordner. Alternative: weiter in `karte-s9.test.ts` kopieren. Verworfen: 29 Paare mehr würden dasselbe Gerüst mehrfach tragen. Alternative: `vertrag.test.ts` erweitern. Verworfen: die Datei ist bei S10 in Arbeit (Konfliktrisiko, „Nicht anfassen“). Für `allFiles`: Alternative „alle Dateien, jede muss `delivery` haben“ verworfen, weil sie in diesem Schnitt sofort scheitert (Entscheidung 2).
- **Anmelde-Test (S0-5).** Gewählt: Schranke im Test anpassen und mit fester Uhr messen. Alternative: im Dienst aufrunden. Verworfen (Entscheidung 11): die Zeile könnte die Interaktion überleben. Alternative: Test löschen. Verworfen: der Test schützt „höchstens die Restzeit“.
- **`test_AC16_163` (S0-6).** Gewählt: Ursache messen und beheben. Alternative: Wiederholung weiter hinnehmen. Verworfen: AC-7c und D11 verlangen Grün ohne Wiederholung; Wiederholungen verdecken wackliges Grün.
- **„Stille bis Tippen“ (S0-9).** Gewählt: Meldung am Prüfer schärfen und Datei anlegen. Alternative: Meldung unverändert lassen. Verworfen: der heutige Ausweg („setze `type`: `breath`“) führt in die Irre; D6 verlangt einen brauchbaren Ausweg. Alternative: „Stille bis Tippen“ als neue Fähigkeit liefern. Verworfen: AC-12 und der Vertrag halten sie ausdrücklich für nicht vorhanden; sie wäre ein neuer Baustein (Ziel vor Ticket).
- **Menüfarbe (S0-10).** Gewählt: erst Bild, dann gegebenenfalls `.buttonStyle(.plain)`. Alternative: Farbe fest auf `.secondary` ohne Bild setzen. Verworfen: Reproduktion vor Korrektur (globale Regel); es ist nicht belegt, dass `.buttonStyle(.plain)` die Ursache beseitigt.

## Abweichungen von der Analyse

Beim Prüfen der Code-Stellen für diese Spec passte folgendes nicht zur Analyse; die Spec folgt dem Code:

1. `ChainDelivery.allFiles` „aus dem Ordner“ ginge an den Dateien ohne `delivery` und an `s10-…` nicht vorbei; deshalb nur Paare mit `delivery` (Entscheidung 2).
2. Die Abweisung „Stille bis Tippen“ ist am Dienst nicht neu zu bauen, sie besteht schon (Prüfer). Der Dienst-Test ist ein grüner Beleg-Test; zu ändern ist nur die irreführende Meldung. Die Dateiname-Falle: `breath-silence-*` würde die feste Zahl 10 in `server/test/meditation-stille.test.ts` Z. 162 brechen.
3. Der Dienst kann den Antwortart-Wechsel nur gegen Lieferungen prüfen, nicht gegen die Abschrift (`TrackerEntry` ohne Antwortart); `Known` bekommt dafür ein Feld.
4. Am Wochenbeginn (heute Montag) ist nur ein Tag rückwärts herstellbar; die Analyse nannte den Rückfall, aber nicht, dass er heute greifen würde. Deshalb zusätzlich die Wochenbeginn-Einstellung per Startargument (zu belegen).
5. Zeilennummern: `TrackerTab` heute Z. 85 bis 88 (`onReceive`/`task`), 126 bis 130 (`reloadChallenges`), 133 (`reloadSources`), 162 (`reloadWeekSources`); Menü der Karte Z. 276 bis 297 (Analyse: 276 bis 287); `seedUITestSession` Z. 148 bis 175 (Analyse: 144 bis 175 mit Kommentar). Z. 391/394/411/416 und 68/109 in `KarteWocheUITests` stimmen.
6. Der Menüeintrag heißt im Code `Label("Delete", …)`, die Rückfrage trägt den Titel „Delete Tracker?“; das deutsche Wort „Löschen“ ist nur die Übersetzung des Katalogs. `DeleteConfirmHelper.waitForDeleteQuestion` sucht nach „löschen?“ und taugt für die Karte nicht ohne deutsche Sprache.
7. PR #218 und der Branch `fix/migrate-test-sperre-parallel` konnten beim Schreiben dieser Spec nicht eingesehen werden (kein Zugriff auf Git); die Angaben +13/−10 stammen aus der Analyse.
8. Die Ursache des einmal roten Anmelde-Tests ist in der Analyse nur „Vermutung“; die Spec leitet aus dem Code zwei Rundungen von zusammen knapp 2 Sekunden ab und verlangt die Messung, bevor etwas geändert wird.

## Changelog

- 2026-12-07: Initial spec created (Issue #229, Epic #160, Schnitt 0 von 4: Ketten-Gerüst, Nebenbefunde AC-7a bis AC-7d, AC-12 Abweisung, AC-13 bis AC-16)
