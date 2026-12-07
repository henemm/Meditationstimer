# Kontext: #229 S12 Wirkungsnachweis für S1 bis S8 und S11

Teil von Epic #160 (Spur iMac, letzter Schritt der Spur). Maßstab: AC-1 bis AC-16 im Issue #229 (Stand 2026-12-07,
inklusive der Nachträge aus S11 #202, S9 #177 und der Gegenprüfung von S9) und D1 bis D14 im Epic #160.
Stand des Codes: `origin/main` 6635a19 (S9 #177 ausgeliefert). Parallel läuft S10 #178 (Erinnerungen, MacBook Pro):
dessen Dateien (`reminder_create`, `ReminderList*`, `ReminderTap*`, `SmartReminderEngine`, `mcp-reminder.test.ts`,
`s10-*.json`) werden hier nicht angefasst.

## Ziel vor Ticket

- **Bereich:** alle drei (Meditation, Workout, Gewohnheiten). Kein neuer Baustein, sondern der Nachweis für die
  vorhandenen Bausteine der Schritte S1 bis S8 und S11.
- **Was die App schon kann:** Annahme, Abspielen und Anzeige aller Angaben; Lieferproben, Bestand und Oberfläche stimmen
  (Gegenprüfung 2026-12-06).
- **Echter Unterschied, der bleibt:** (1) die Kette Werkzeug → Dienst → App ist nur für S9 geschlossen, (2) einzelne
  Angaben haben keinen Wirkungstest, (3) wenige Stellen wirken tatsächlich falsch oder gar nicht und brauchen App- oder
  Dienst-Code (siehe „Vermutlich echter Code“).

## Vorbild: so macht es S9 (#177)

- Paar-Datei `Contracts/deliveries/vertrag/s9-kraft-dreimal-die-woche.json`: `input`, `delivery`, `variants`
  (`name`, `change {path, value|remove}`, `delivery`), `update {input, delivery}`, `withdraw {input, delivery}`.
- Dienst `server/test/karte-s9.test.ts`: ruft das Werkzeug mit `input` auf, normalisiert `deliveryId`, `createdAt`,
  `itemId` (`normalized`), vergleicht mit `delivery`; `applyChange` für Varianten; `testValidGleichtKettenDelivery`.
  Kein Schalter zum Neuschreiben der Dateien (Pflege von Hand).
- `server/test/vertrag.test.ts`: alle `delivery` der Paare bestehen `validateDelivery`; verlangt Paare bisher nur für S9.
- App `LeanHealthTimerUITests/ChainDelivery.swift`: `base()`, `variant(name)`, `update()`, `withdraw()`; ändert nur
  `deliveryId`; `allFiles` kennt nur die drei S9-Dateien. Nutzer: `KarteWocheUITests`.
- Einspeisen: `uitest-claude-apply` + `UITEST_CLAUDE_DELIVERY`; verzögert mit `UITEST_CLAUDE_DELAY` (postet dann
  `.claudeStoreDidChange` bei offener Oberfläche).

## Befund je Bereich

### Kette (AC-3, D2): fehlt überall außer S9

Keine der Dateien `s1-*`, `zusatz-s1-*` (3), `s2-*`, `s3-*`, `s4-*`, `s5-*`, `s6-*`, `zusatz-s6-*` (2), `s7-*`, `s8-*`,
`s11-*` hat `delivery`. Die UI-Tests speisen `Contracts/deliveries/valid/*.json` oder von Hand gebaute Umschläge ein.
Echte Abweichungen zwischen `valid/` und dem, was der Dienst erzeugt:

- `valid/challenge-dehnen-einfuehren.json` (S7) trägt Fassung `/1`, der Dienst schreibt für einen Stufenplan `/2`.
- `valid/challenge-goal-meditation-einueben.json` (S8) hat eine Stufe mit 10 Minuten; das Paar `s8-…` hat drei Stufen.
- `ChallengeHeuteKarteUITests` baut `kind: question` mit `/1`; der Dienst schreibt `/2`.
- `valid/challenge-handy-essen.json` (S3) weicht in Beschreibung und Impulstext vom Paar ab.
- Für S2, S4, S5 gibt es die weiteren Rasterbeispiele nur unter `valid/` (kein `input`): S2 `breath-anhalte-tabelle`,
  `breath-abendatem-kreis`, `breath-kreis-flach`; S4 `breath-gehmeditation`, `breath-sitzen-ausklang`,
  `breath-einschlafen-still`, `breath-stille-kurz`; S5 `breath-metta`, `breath-muskelentspannung`, `breath-leitsatz-tag`.
  S7: `challenge-meditation-einueben`, `challenge-abendroutine`; S8: `challenge-goal-bewegung-am-tag`, `challenge-goal-noalc`.

### Wirkung je Angabe (AC-1, AC-2, D3): Zeilen „fehlt“

**Workout (S1):**
- `symbol`, `description`: nur gespeichert, keine Anzeige geprüft.
- `hint` fehlt vs. vorhanden; `bothSides: false` ausdrücklich geliefert; `parts[].name`, `parts[].rounds`, `reps`-Zahl,
  `workSeconds`, `restSeconds`: kein Paar „nur diese Angabe verschieden“.
- `exerciseId`: Name im Training nicht belegt (nur Editor).

**Meditation (S2, S4, S5):**
- `symbol`, `description`: Anzeige ungeprüft.
- `text` im Atem-Abschnitt: am Bildschirm ungeprüft.
- `type: breath` ausdrücklich, `bell.atStart: false` ausdrücklich, leeres `bell`, `bell.soft: false`: nur Annahme.
- `bell.soft: true` und `endGong` (mit `sections`): nur am gespeicherten Merkmal geprüft, nicht am Abspielen
  (`AtemView.swift:635`, `:1029`, `:1067`).
- `endGong` an flacher Atemübung: keine Wirkung belegt.
- Flache Zeitfelder, `display`, Abschnitts- und Folge-`rounds`: kein Paar „nur diese Angabe verschieden“.
- Glocken klingen: kein Test (UI-Läufe sind stumm).

**Meditation S11 (AC-9, AC-10):**
- Zeit-Texte bildet die Widget-Erweiterung aus Daten (`MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift`:
  `StepElapsedText` Z. 344–353, `big` Z. 386–398, klein Z. 400–408, `countdown` Z. 415); Tests an der Anzeige fehlen,
  DE/EN nur für die Abschnittszeile (`LiveStepFieldsBreathTests.testAnzeigetexteDeutschUndEnglisch`).
- Übergabe an ActivityKit: `LiveActivityController` (`Activity.request` Z. 89, `update` Z. 152/170) ist eine konkrete
  Klasse ohne Naht; das Prüfelement `atem.session.liveStep` (`AtemView.swift:568/623/703/1087`) schreibt die App selbst
  und spiegelt weder `stepLabel` noch Enddaten.

**Gewohnheiten (S6, S7, S8):**
- `answer.note: false` bei Skala: kein Test, keine Beispieldatei (Code `ChallengeTodayCard.swift:89`).
- `answer.type` `check`/`count`/`levels`: Ablehnung nur im Prüfer, nicht am Dienst-Aufruf; ebenso `answer.min`,
  `fulfilled.value` außerhalb, `saboteur` + `note`, `answer` + `levels`/`dailyGoal`/`joker`/`dayStartHour`.
- `fulfilled.rule entered` an täglicher Karte: Wirkung nicht belegt (ist die Vorgabe); `atMost` täglich: Ablehnung am
  Dienst nicht getestet.
- `type: saboteur` mit Skala: Wirkung in der App nicht belegt.
- `moment: evening`: Anzeige ungeprüft.
- `stages`: Anzeige nur mit drei Stufen; `goal.trackerId` `own.<uuid>` und `claude.<id>`: nur Unit/Dienst;
  gemischte Stufen (Impuls + Ziel): nur Annahme.
- Bestand `tracker_create` (`mode` Ja/Nein, Stufen, Bewusstsein, Vermeiden; `levels`, `joker`, `dayStartHour`):
  am Bildschirm nur der Zähler belegt. Bestand ist nicht „seit S1 neu“; gehört laut AC-1 trotzdem in die Tabelle,
  soweit der Vertrag ihn als lieferbar führt.

### Echter Weg mit Neustart (AC-4, D4)

- Gewohnheiten: vorhanden (`KarteFrageSkalaUITests.testAntwortUeberstehtNeustart`, `KarteWocheUITests.testSkalaEintragUeberstehtNeustart`,
  `testWochenstandUeberstehtNeustart`); S7 und S8 haben keinen Neustart-Test, die Lieferung kommt nicht aus der Kette.
- Meditation: fehlt. Workout: fehlt. Kein Test spielt eine gelieferte Übung und prüft danach über einen Neustart.

### Ältere App (AC-5, D5)

Vorhanden: Workout nur als Sammelfall (`workout-teile.test.ts` „Claim AC-4 …“), Meditation `sections`/Stille/`endGong`,
Karte `answer scale`, `rhythm`+`auto`, `goal`, Stufenplan. Fehlt je Angabe: `parts`, `reps`, `bothSides` einzeln;
`text` im Abschnitt, `bell.soft`, flaches `display: circle`; `answer.type note`, `fulfilled` allein, `kind: question`,
`rhythm` an Notiz.

### Ändern und Zurücknehmen (AC-6, D8)

- Workout: Dienst-Tests für `item_update`/`item_withdraw` an Programmen fehlen; App-UI nur mit Hand-Lieferung.
- Meditation: Dienst-Tests an Meditationen mit Abschnitten fehlen; „geänderte Angabe sichtbar“ fehlt in der UI.
- Gewohnheiten: S9 belegt; für Karte S6, Stufenplan und Ziel-Stufe fehlen Dienst-Test und UI-Test; „nichts bleibt
  geplant“ nach Rücknahme nicht gesondert geprüft.

### Nebenbefunde (AC-7, D13)

- **a) `server/test/migrate.test.ts`:** `lockIsFree()` (Z. 190–206) pollt `pg_try_advisory_lock` 50 × 100 ms und kann
  hinter wartenden `pg_advisory_lock` der parallel laufenden Dateien verhungern (`server/src/migrate.ts:45/96`, feste
  Sperr-Nummer, gilt je Datenbank, nicht je Schema). Fertige Korrektur: PR #218 (Branch
  `fix/migrate-test-sperre-parallel`, nur diese Datei, +13/−10, lässt sich konfliktfrei auf `main` setzen).
- **b) „hinweg: ttl folgt der restlaufzeit“:** `server/test/oauth-interaction.test.ts:248–265` gegen
  `server/src/oauth-interaction.ts:87`. Uhr im Test ist die echte Uhr plus Versatz; Toleranz 1000 ms bei zwei
  Sekundenrundungen (Vermutung, in der Analyse nachzustellen).
- **c) `AtemSectionsUITests.test_AC16_163_letzterAbschnittOhneEntfernen`** (`:383`): besteht nur mit Wiederholung
  (`Scripts/run-uitests.sh` Z. 82–83, `-retry-tests-on-failure -test-iterations 3`). Siehe Memory „Atem-Karte Knopfsuche“.
- **d) Antwortart-Wechsel (#173):** Der Dienst lehnt nicht ab (`server/src/write-tools.ts:221–240`, `updateLocked`
  vergleicht `answer.type` nicht). Die App lehnt ab (`ClaudeTrackerGateway.swift:69`, `AnswerTypeChanged`), meldet aber
  `TRACKER_SAVE_FAILED` mit „… bitte später neu liefern.“ (`ClaudeStore.swift:152–153, 178`): kein Feld, kein Grund,
  falscher Ausweg.

### Nachträge AC-11 bis AC-16

- **AC-11:** `AtemView.liveActivityEndDate` (`AtemView.swift:195`) hat nur noch Aufrufer in Tests
  (`BreathSectionsTests:222/224`, `:347–349`).
- **AC-12:** „Stille bis Tippen“ weist nur der Prüfer ab (`Contracts/validator/test/meditation-stille.test.ts:176`,
  `FIELD_UNKNOWN`); Dienst-Test und Datei unter `invalid/` fehlen. Satz erscheint auf dem Sperrbildschirm nicht
  (`LiveStepFieldsBreathTests.testKoerperreiseZeigtTitelNichtDenSatz`).
- **AC-13:** Menü der Karten unter „Heute“ `ChallengeTodayCard.swift:276–287` (`Menu`, `.foregroundStyle(.secondary)`,
  ohne `.buttonStyle(.plain)`); Tracker-Karten `TrackerRow.swift:107–113/183–189` (`Button`, `.plain`, `.secondary`).
  Ursache der schlechteren Sichtbarkeit im Dunkeln noch nicht belegt (Analyse: nachstellen per Bild hell/dunkel).
- **AC-14:** `seedUITestSession` (`Meditationstimer_iOSApp.swift:144–175`) schreibt nur Einheiten von heute; es gibt
  keinen Tagesversatz und keine stellbare Uhr. Die Woche folgt `Calendar.current` (`ChallengeProgress.swift:121–170`,
  `TrackerTab.swift:162–181`). Am Wochenbeginn gibt es keine drei vergangenen Tage derselben Woche.
- **AC-15:** `KarteWocheUITests.swift` Z. 68/109 erzwingt Deutsch, Z. 391/394/411/416 sucht „Löschen“; der Menüeintrag
  und der Knopf der Rückfrage (`ChallengeTodayCard.swift:279/293–295`) tragen keine Kennung.
- **AC-16:** Nach dem Anwenden postet `ClaudeStore` `.claudeStoreDidChange` (`ClaudeStore.swift:191`), `TrackerTab`
  (Z. 84–88, 126–130, 162) lädt daraufhin die Quellen neu, liest die Karten aber aus `@Query allTrackers`, das der
  Meldung hinterherhinken kann. Ob der Fehler auftritt, ist offen; ein Test mit `UITEST_CLAUDE_DELAY` stellt es nach.

## Vermutlich echter Code (zählt zur Grenze von 250 Zeilen)

| Stelle | Was | Bereich |
|---|---|---|
| Dienst `updateLocked` | Antwortart-Wechsel mit Feldpfad, Grund, Ausweg ablehnen (AC-7d) | Dienst (zählt nicht) |
| `ClaudeStore`/`ClaudeTrackerGateway` | eigener Ablehnungsgrund statt `TRACKER_SAVE_FAILED` (AC-7d) | App, klein |
| `AtemView.liveActivityEndDate` | entfernen (AC-11; Löschen zählt nicht) | App |
| `LiveActivityController` | Naht am Aufruf `update` (AC-10) | App, klein |
| Widget | Zeit-Texte prüfbar machen (AC-9), z. B. Textbildung als reine Funktion | App, klein |
| `ChallengeTodayCard` | Menüfarbe (AC-13), Kennungen für Löschen und Rückfrage (AC-15) | App, klein |
| `seedUITestSession` | Tagesangabe (AC-14), nur DEBUG | App, klein |
| `TrackerTab` | Quelle sofort zählen (AC-16), nur falls der Test den Fehler zeigt | App, klein |
| je nach Wirkungstest | Kennungen für `symbol`/`description`, Satz im Atem-Abschnitt usw. | App, offen |

Alles Übrige sind Tests, Paar-Dateien unter `Contracts/` und Dienst-Tests (zählen nicht zur Grenze).

## Abhängigkeiten und Risiken

- **Umfang:** über hundert neue Tests in drei Bereichen plus Dienst; eine Runde reicht nicht. Schnitt nach Bereich in der
  Analyse (Regel „Runde je Schnitt“).
- **UI-Laufzeit:** Meditations- und Workout-Tests laufen in echter Zeit; neue Wirkungstests brauchen kurze Lieferungen
  (Varianten mit wenigen Sekunden), sonst sprengt die Suite den Rahmen. Wo ein Unit-Test das Verhalten belegt
  (ausgerollte Folge, Klangwahl), genügt er nach D3 („am Bildschirm oder im Verhalten“).
- **Klang:** UI-Läufe sind stumm; „Glocke klingt leise“ ist nur über eine Naht am Abspielaufruf prüfbar.
- **Widget:** Der Widget-Prozess ist aus XCUITest nicht lesbar; AC-9 braucht eine reine Funktion oder die Grenze mit
  Beleg (AC-10 erlaubt das ausdrücklich nur für die Übergabe).
- **Ältere `valid/`-Dateien:** Werden sie an die Kette angeglichen, hängen viele Bestandstests daran (K6).
- **S10 parallel:** `s10-*.json`, Erinnerungs-Tests und `vertrag.test.ts`-Zeilen zu S10 können sich überschneiden;
  vor jeder Auslieferung Hauptstand einarbeiten.
- **Dienst-Tests lokal:** `npm run test:local` in `server/` (wegwerfbares Postgres, Node ≥ 26).

## Quellen

Issue #229 (Text vom 2026-12-07 mit AC-14 bis AC-16), Epic #160 (D1 bis D14, Befunde der Gegenprüfung),
`DOCS/vertrag/lieferformat.md`, `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`, Spec `feature-177-karte-woche.md`
(Abschnitt „Kette“), PR #218.
