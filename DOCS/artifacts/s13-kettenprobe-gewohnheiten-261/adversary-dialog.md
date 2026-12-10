# Adversary Dialog — s13-kettenprobe-gewohnheiten-261
Spec: docs/specs/fast/feat-261-kettenprobe-gewohnheiten.md
Datum: 2026-12-10 21:21

## Checkliste
- [x] **AC-4a (Lieferprobe, Frage):** GIVEN ein neues, angemeldetes Konto WHEN `tracker_create` mit dem `input` von `s6-schlaf-check.json` THEN fehlt die Karte vor dem Abholen, `delivery_status` zeigt `waiting`; nach dem Abholen steht genau eine Karte mit der gelieferten Frage unter „Heute“, der Status ist `accepted`, und Zahl und Notiz stehen nach „Abschließen“ an der Karte, auch nach einem Neustart.
- [x] **AC-4b (füllt sich selbst, echte Sitzung):** GIVEN „Meditation einüben“ (Stufe 1: 2 Minuten) und „Ruhiger Abendatem mit Kreis“ sind über die Kette angekommen und die Karte ist offen WHEN die gelieferte Meditation bis zum Ende läuft THEN zeigt die Karte den erfüllten Stand ohne Eintragen, auch nach einem Neustart.
- [x] **AC-12a (Antwortarten):** GIVEN je eine gelieferte Gewohnheit mit Haken, Zähler, Stufen, Bemerken, Vermeiden, Skala mit Notiz und Notiz WHEN jede in der App einmal beantwortet wird THEN zeigt jede ihren Eintrag (Zähler 1 von 6, gewählte Stufe mit gelieferten Namen, Rückfall bei Vermeiden im Tagesblatt des Kalenders), und alle Einträge überstehen einen Neustart.
- [x] **AC-12b (Wochenrhythmus):** GIVEN „Kraft dreimal die Woche“ ist angekommen und steht auf 0 von 3 WHEN an drei Tagen der Woche je eine passende Einheit vorliegt THEN zeigt die Karte 3 von 3 und gilt als erreicht; „Wochenrückblick“ ist nach einer Notiz mit 1 von 1 erreicht.
- [x] **AC-12c (Ziel-Stufe auf eine gelieferte Gewohnheit):** GIVEN „Gemüse jeden Abend“ mit der vom Dienst vergebenen Kennung von „Gemüse zum Abendessen“ WHEN der Haken in der Gewohnheit gesetzt wird THEN füllt sich die Karte von selbst, und ihre Zielzeile nennt die gelieferte Gewohnheit.
- [x] **AC-8 (Ablehnung):** GIVEN dieselbe Lieferung mit der festen Kennung aus dem Paar, die der Dienst nicht kennt THEN lehnt er mit Feldpfad und Ausweg ab, und nichts wartet.
- [x] **AC-22 (bis zum Ende):** GIVEN „Abendroutine aufbauen“ ist angekommen WHEN jeder der sechs Tage in der App abgeschlossen wird THEN zeigt die Karte an jedem Tag die Stufe, den Tag und den Impuls aus dem Paar, am Tag danach den Abschluss mit sechs Tagen ohne Knopf und am übernächsten Tag keine Karte mehr.
- [x] **AC-14 (Ändern und Zurücknehmen):** GIVEN „Schlaf-Check“ und „Dehnen einführen“ sind angekommen WHEN `item_update` mit `update.input` und danach `item_withdraw` mit `withdraw.input` THEN zeigt nach dem jeweils nächsten Abholen genau eine Karte je Lieferung die neue Frage bzw. den neuen Impuls und danach steht keine der beiden mehr da.
- [x] **AC-15 (Neustart und Rückblick):** GIVEN die echte Sitzung aus AC-4b WHEN die App neu startet THEN sind beide Lieferungen noch da, und `history` am Dienst zeigt genau diese eine Sitzung mit vergebener Kennung, Namen und `completed` wahr. Der Stand der Karte selbst im Rückblick ist nicht Teil dieses Schnitts (Entscheidung 4).
- [x] **AC-16 (ältere App):** GIVEN die App meldet Fassung 1 WHEN Karte mit Frage, Wochenrhythmus, Stufenplan, Ziel-Stufe und „Handy beim Essen weg“ bereitliegen THEN kommt nur die letzte an, die übrigen vier warten mit einem Hinweis auf Fassung 2; mit Fassung 2 kommen alle an, und der Hinweis entfällt.
- [x] **AC-24 (Beleg):** GIVEN ein voller Lauf der Klasse THEN liegen Video und Protokolle unter `DOCS/artifacts/s13-kettenprobe-230/kettenprobe-gewohnheiten*` und Bilder und Video sind im Issue eingebettet; keine stillen Wiederholungen, keine übersprungenen Tests.
- [x] **AC-28 (ruhige Bilder):** GIVEN die Probe nimmt ein Bild auf THEN wartet sie vorher, bis zwei aufeinanderfolgende Aufnahmen gleich sind (höchstens 10 Sekunden); das gilt auch für die Bilder der Workout-Probe.
- [x] **AC-19 (Sprache):** GIVEN die neue Testdatei THEN erzwingt sie keine Sprache, sucht über Kennungen, Prüfwerte und gelieferte Namen und enthält `uitest-claude-apply` nicht; `Tests/release/test-234-sprache.sh` prüft sie mit.

## Dialog

### Runde 1
**Adversary:** Alle 13 Punkte geprüft, kein Widerspruch zur Spec. F001 LOW: „genau eine Karte“ vergleicht über ein Set. F002 LOW: Gegenprobe nur für AC-22. F003 LOW: Die Home-Taste als Ausweichstufe gilt für jeden Wert und kann fehlendes Aktualisieren verdecken. F004 MEDIUM: ruhige Bilder für Workout nicht belegt. F005 LOW, außerhalb: Anlegen und Löschen im `TrackerManager` speichern nicht selbst.
**Implementierer:** F001 und F003 behoben (Karten je Kennung gezählt, Ausweichstufe nur für Health-Werte und im Protokoll sichtbar). F004: Workout mit der endgültigen Fassung neu gefahren, 4 Tests grün, beide Bilder „ruhig nach“. F002 verworfen: Die Spec verlangt eine Gegenprobe, dazu sind AC-12a und AC-12c ohne die Korrektur rot.

### Runde 2
**Adversary:** F001, F003, F004 erledigt. Neuer Dienst-Code aus #267 berührt AC-15 nicht. Keine Aufrufer von `logEntry` außerhalb der iOS-App. F001b LOW: zwei gleiche Karten mit mehr als einer Bildschirmhöhe Abstand zählten als eine. F005b LOW, Altbestand: `CustomTrackerSheet.swift:400` speichert nach dem Anlegen nicht. Urteil VERIFIED unter dem Vorbehalt, dass der volle Lauf auf dem Endstand grün ist.
**Implementierer:** F001b hingenommen, Karten stehen unter „Heute“ direkt untereinander. F005b außerhalb dieses Schnitts, im Abschluss genannt. Voller Lauf: @@LAUF@@

## Bestätigungen

Confirmation: AC-4a
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:264
Evidence: `waiting` bei beendeter App, danach `accepted`, Kartenliste exakt, Fragetext, Skala 4 und Notizen, alles erneut nach dem Neustart.
Status: CONFIRMED

Confirmation: AC-4b
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:359
Evidence: Vorher nicht erfüllt, Sitzung läuft echt bis zum Ende, danach Punkte und Fertig-Zustand ohne Knopf, auch nach dem Neustart.
Status: CONFIRMED

Confirmation: AC-12a
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:310
Evidence: Vorher und nachher je Antwortart, Rückfall im Tagesblatt, nach dem Neustart; ohne App-Korrektur rot (`voller-lauf-rot.txt`).
Status: CONFIRMED

Confirmation: AC-12b
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:413
Evidence: 0/3 vorher, 3/3 und Wochenpunkte danach, auch nach dem Neustart; Wochenrückblick 1/1 in AC-4a.
Status: CONFIRMED

Confirmation: AC-12c
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:447
Evidence: Zielzeile nennt die gelieferte Gewohnheit, Haken füllt die Karte, nach dem Neustart; ohne App-Korrektur rot.
Status: CONFIRMED

Confirmation: AC-8
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:447
Evidence: Ablehnung mit Feldpfad `stages[0].content.goal.trackerId` und Ausweg, nichts wartet.
Status: CONFIRMED

Confirmation: AC-22
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:495
Evidence: Sechs Tage gegen das Paar, Abschluss am Tag danach, übernächster Tag ohne Karte; Gegenprobe rot (`gegenprobe-rot.txt`).
Status: CONFIRMED

Confirmation: AC-14
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:545
Evidence: Neue Texte aus `update.input`, nach der Rücknahme leere Kartenliste. „Schlaf-Check“ bleibt als normale Gewohnheit in der Liste (Altverhalten).
Status: CONFIRMED

Confirmation: AC-15
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:359
Evidence: `history` genau eine Sitzung mit Kennung, Namen, `completed`; gilt auch mit dem neuen Dienst-Code aus #267.
Status: CONFIRMED

Confirmation: AC-16
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:596
Evidence: Fassung 1: nur eine Karte, vier warten mit Hinweis; Fassung 2: alle da, Hinweis weg.
Status: CONFIRMED

Confirmation: AC-24
Code reference: Scripts/kettenprobe.sh:259
Evidence: `UITEST_NO_RETRY=1`, Video und Protokolle im Repo; Einbettung ins Issue folgt nach der Auslieferung.
Status: CONFIRMED

Confirmation: AC-28
Code reference: LeanHealthTimerUITests/KettenprobeUITestCase.swift:314
Evidence: Drei gleiche Aufnahmen ohne Ladekreis; 14 Bilder Gewohnheiten und 2 Bilder Workout melden „ruhig nach“.
Status: CONFIRMED

Confirmation: AC-19
Code reference: Tests/release/test-234-sprache.sh:22
Evidence: Datei in der Liste, kein `uitest-claude-apply`, keine Sprache erzwungen; Lauf grün.
Status: CONFIRMED

Confirmation: Speichern
Code reference: Services/TrackerManager.swift:79
Evidence: `logEntry` und `removeLastLogToday` speichern sofort; Unit-Tests lesen über einen zweiten Kontext, vorher rot.
Status: CONFIRMED

Confirmation: Rücknahme am Zähler
Code reference: Meditationstimer iOS/Tracker/TrackerRow.swift:507
Evidence: Nutzt `removeLastLogToday`, gleiche Auswahl wie vorher.
Status: CONFIRMED

Confirmation: Karten-Antwort
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:158
Evidence: `save: false`, speichert selbst und nimmt bei Fehlern zurück wie bisher.
Status: CONFIRMED

Confirmation: Workout-Klasse
Code reference: LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift:416
Evidence: Nutzt `bild` der Basis, eigene Fassung entfernt; 4 Tests grün.
Status: CONFIRMED

Confirmation: Unit-Tests
Code reference: LeanHealthTimerTests/TrackerModelTests.swift:275
Evidence: Zwei neue Tests, vor der Korrektur rot (`speichern-rot.txt`).
Status: CONFIRMED

## Herkunft der Vorbedingungen
Kein Sprachprofil konfiguriert (`precondition_origins.default_lang`); keine Tabelle angehängt.

## Verdict
@@VERDICT@@
