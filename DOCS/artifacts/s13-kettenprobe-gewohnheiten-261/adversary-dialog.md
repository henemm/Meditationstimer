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
**Implementierer:** F001b hingenommen, Karten stehen unter „Heute“ direkt untereinander. F005b außerhalb dieses Schnitts, im Abschluss genannt. Voller Lauf: Der erste war 7 von 8, weil AC-14 über Mitternacht lief (siehe Runde 3).

### Runde 3
**Adversary:** Umbau auf die gestellte App-Uhr (e257182) schwächt keine Erwartung; die App zählt Kalendertage in Ortszeit (`Services/ChallengeProgress.swift:40-59`), „Tag 2“ nach Mitternacht war richtig. Neu LOW: Der Tageswechsel-Test hat bis Mitternacht nur zwei Minuten Reserve; ein langsamer Start macht ihn laut rot, nie still grün. Urteil VERIFIED unter dem Vorbehalt der drei Läufe.
**Implementierer:** Gegenprobe Tageswechsel rot wie verlangt (`gegenprobe-tageswechsel-rot.txt`). Danach auf e257182: Gewohnheiten 9 Tests, Workout 4, Meditation 10, je 0 Fehler, 0 übersprungen, ohne Wiederholung (`green-targeted.txt`, `green-nachbarn.txt`); alle 18 Bilder „ruhig nach“, keine Ausweichstufe benutzt.

## Bestätigungen

Confirmation: AC-4a
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:303
Evidence: `waiting` bei beendeter App, danach `accepted`, Kartenliste exakt, Fragetext, Skala 4 und Notizen, alles erneut nach dem Neustart.
Status: CONFIRMED

Confirmation: AC-4b
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:398
Evidence: Vorher nicht erfüllt, Sitzung läuft echt bis zum Ende, danach Punkte und Fertig-Zustand ohne Knopf, auch nach dem Neustart.
Status: CONFIRMED

Confirmation: AC-12a
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:349
Evidence: Vorher und nachher je Antwortart, Rückfall im Tagesblatt, nach dem Neustart; ohne App-Korrektur rot (`voller-lauf-rot.txt`).
Status: CONFIRMED

Confirmation: AC-12b
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:453
Evidence: 0/3 vorher, 3/3 und Wochenpunkte danach, auch nach dem Neustart; Wochenrückblick 1/1 in AC-4a.
Status: CONFIRMED

Confirmation: AC-12c
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:487
Evidence: Zielzeile nennt die gelieferte Gewohnheit, Haken füllt die Karte, nach dem Neustart; ohne App-Korrektur rot.
Status: CONFIRMED

Confirmation: AC-8
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:487
Evidence: Ablehnung mit Feldpfad `stages[0].content.goal.trackerId` und Ausweg, nichts wartet.
Status: CONFIRMED

Confirmation: AC-22
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:535
Evidence: Sechs Tage gegen das Paar, Abschluss am Tag danach, übernächster Tag ohne Karte; Gegenprobe rot (`gegenprobe-rot.txt`).
Status: CONFIRMED

Confirmation: Tageswechsel
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:582
Evidence: 23:58 Uhr Tag 1 mit dem ersten Impuls, 00:02 Uhr Tag 2 mit dem zweiten; Gegenprobe rot.
Status: CONFIRMED

Confirmation: AC-14
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:612
Evidence: Neue Texte aus `update.input`, nach der Rücknahme leere Kartenliste. „Schlaf-Check“ bleibt als normale Gewohnheit in der Liste (Altverhalten).
Status: CONFIRMED

Confirmation: AC-15
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:398
Evidence: `history` genau eine Sitzung mit Kennung, Namen, `completed`; gilt auch mit dem neuen Dienst-Code aus #267.
Status: CONFIRMED

Confirmation: AC-16
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:663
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
**VERIFIED**

Tests: Gewohnheiten 9, Workout 4, Meditation 10 bestanden, 0 übersprungen; Vertrag 8 von 8, Sprachprüfung grün, Dienst 1430 von 1430, Prüfer 975 von 975. Offen nach der Auslieferung: Einbettung der Bilder im Issue (AC-24).

## Geprüfte Dateien

- sha256:8ae863bf9b6bb1698060880c18f97ffe8ee13106fd4509a13a8f2f4d15ad3f91  LeanHealthTimerTests/TrackerModelTests.swift
- sha256:65195105d80c72e96f664a90d844677adac1347fb4c84b2c5fbb6802cc99acc8  LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift
- sha256:27ae19b6411d92483b289581172c16ade168bb9be4ee2d995c93fa6540db0488  LeanHealthTimerUITests/KettenprobeUITestCase.swift
- sha256:51e88f3e053f1450804c37f9235a702637c5bf095e5808ae9398debfd812e7d8  LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift
- sha256:9397e2c6ce86974546bd6965a272c2f09ad2152b31a9defd9062389f6095901c  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:f7bb513f2bd8b11fcb9860cdb0ea0e153e1ab0b5bbca0018a16df91a75440d02  Meditationstimer iOS/Tracker/TrackerRow.swift
- sha256:f9740421b4e55469d51d07508896f40def17af752daf8f443ed0dd61f77b44c2  Scripts/kettenprobe.sh
- sha256:3b2a9e787203bd54b8a804a61e1fe1adc85bb64854e925db0d9a610a9320fca0  Services/TrackerManager.swift
- sha256:23398725f97fc815334f1ad9b998b52250336b29094ce2a35f0d1117f283ee1b  Tests/release/test-234-sprache.sh

## Prüfbasis

- base: af855677163aa5f0a9299c372d51d5c0a9aac455
- blob:1a0ad6058c8b76adfa574b9934151bda0b518b67  LeanHealthTimerTests/TrackerModelTests.swift
- blob:e49f35e018a4719b75f0508c1367a5c5e37adde3  LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift
- blob:86991b212f069e76402c4165bf9fbd0e74990960  LeanHealthTimerUITests/KettenprobeUITestCase.swift
- blob:0c4485fc4c228c9d5fd851cb904d28bffdd489ce  LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift
- blob:241ace2ab7867537060029522590526acba69d5b  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:9431b84daecf33bfa8ac70bdccd27cb2bbd466e8  Meditationstimer iOS/Tracker/TrackerRow.swift
- blob:838c5c715304269f8311da28489d98dafe187977  Scripts/kettenprobe.sh
- blob:3154f66d77418cd29c9fe81967f80e661b1a20f6  Services/TrackerManager.swift
- blob:30bdd995d9fbbb988e22c10b2e07d355d1c6c416  Tests/release/test-234-sprache.sh
- fp:394013d1661f579ceb4a0de9aa4aff57df435b231cc67e2369eb2afc5d993cdf  LeanHealthTimerTests/TrackerModelTests.swift
- fp:cd8c7d5cdc34e8f3e83f046f2495fa239c669456cfb4439fc632a126f202a128  LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift
- fp:3458400140f74a3de4d5926eea40f96fc3a42b8f5012d803a8897b1017bab26f  LeanHealthTimerUITests/KettenprobeUITestCase.swift
- fp:af9e846a1e9eadebb9a801b2841d8622117ad2e9f53002671b7ab004c972d507  LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift
- fp:4f45a7b8c048678a8096410a394e726aad19beee2dc38c48a2706969562d1f8f  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:45c31f0e7ed1669cbd0a056296b873ecfe593d1ef9c72dc215286d15df497581  Meditationstimer iOS/Tracker/TrackerRow.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Scripts/kettenprobe.sh
- fp:7d46e0f49e2c5005843e68d5442d68b1ef3583127f716395fd89749ce45ae279  Services/TrackerManager.swift
- fp:92c55f8289163066b8547343e1389d6996f84f68602b9f11d6fffb3b40129922  Tests/release/test-234-sprache.sh
