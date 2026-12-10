# Adversary Dialog — s13-kettenprobe-gewohnheiten-261
Spec: docs/specs/fast/feat-261-kettenprobe-gewohnheiten.md
Datum: 2026-12-10 21:21

## Checkliste
- [ ] **AC-4a (Lieferprobe, Frage):** GIVEN ein neues, angemeldetes Konto WHEN `tracker_create` mit dem `input` von `s6-schlaf-check.json` THEN fehlt die Karte vor dem Abholen, `delivery_status` zeigt `waiting`; nach dem Abholen steht genau eine Karte mit der gelieferten Frage unter „Heute“, der Status ist `accepted`, und Zahl und Notiz stehen nach „Abschließen“ an der Karte, auch nach einem Neustart.
- [ ] **AC-4b (füllt sich selbst, echte Sitzung):** GIVEN „Meditation einüben“ (Stufe 1: 2 Minuten) und „Ruhiger Abendatem mit Kreis“ sind über die Kette angekommen und die Karte ist offen WHEN die gelieferte Meditation bis zum Ende läuft THEN zeigt die Karte den erfüllten Stand ohne Eintragen, auch nach einem Neustart.
- [ ] **AC-12a (Antwortarten):** GIVEN je eine gelieferte Gewohnheit mit Haken, Zähler, Stufen, Bemerken, Vermeiden, Skala mit Notiz und Notiz WHEN jede in der App einmal beantwortet wird THEN zeigt jede ihren Eintrag (Zähler 1 von 6, gewählte Stufe mit gelieferten Namen, Rückfall bei Vermeiden im Tagesblatt des Kalenders), und alle Einträge überstehen einen Neustart.
- [ ] **AC-12b (Wochenrhythmus):** GIVEN „Kraft dreimal die Woche“ ist angekommen und steht auf 0 von 3 WHEN an drei Tagen der Woche je eine passende Einheit vorliegt THEN zeigt die Karte 3 von 3 und gilt als erreicht; „Wochenrückblick“ ist nach einer Notiz mit 1 von 1 erreicht.
- [ ] **AC-12c (Ziel-Stufe auf eine gelieferte Gewohnheit):** GIVEN „Gemüse jeden Abend“ mit der vom Dienst vergebenen Kennung von „Gemüse zum Abendessen“ WHEN der Haken in der Gewohnheit gesetzt wird THEN füllt sich die Karte von selbst, und ihre Zielzeile nennt die gelieferte Gewohnheit.
- [ ] **AC-8 (Ablehnung):** GIVEN dieselbe Lieferung mit der festen Kennung aus dem Paar, die der Dienst nicht kennt THEN lehnt er mit Feldpfad und Ausweg ab, und nichts wartet.
- [ ] **AC-22 (bis zum Ende):** GIVEN „Abendroutine aufbauen“ ist angekommen WHEN jeder der sechs Tage in der App abgeschlossen wird THEN zeigt die Karte an jedem Tag die Stufe, den Tag und den Impuls aus dem Paar, am Tag danach den Abschluss mit sechs Tagen ohne Knopf und am übernächsten Tag keine Karte mehr.
- [ ] **AC-14 (Ändern und Zurücknehmen):** GIVEN „Schlaf-Check“ und „Dehnen einführen“ sind angekommen WHEN `item_update` mit `update.input` und danach `item_withdraw` mit `withdraw.input` THEN zeigt nach dem jeweils nächsten Abholen genau eine Karte je Lieferung die neue Frage bzw. den neuen Impuls und danach steht keine der beiden mehr da.
- [ ] **AC-15 (Neustart und Rückblick):** GIVEN die echte Sitzung aus AC-4b WHEN die App neu startet THEN sind beide Lieferungen noch da, und `history` am Dienst zeigt genau diese eine Sitzung mit vergebener Kennung, Namen und `completed` wahr. Der Stand der Karte selbst im Rückblick ist nicht Teil dieses Schnitts (Entscheidung 4).
- [ ] **AC-16 (ältere App):** GIVEN die App meldet Fassung 1 WHEN Karte mit Frage, Wochenrhythmus, Stufenplan, Ziel-Stufe und „Handy beim Essen weg“ bereitliegen THEN kommt nur die letzte an, die übrigen vier warten mit einem Hinweis auf Fassung 2; mit Fassung 2 kommen alle an, und der Hinweis entfällt.
- [ ] **AC-24 (Beleg):** GIVEN ein voller Lauf der Klasse THEN liegen Video und Protokolle unter `DOCS/artifacts/s13-kettenprobe-230/kettenprobe-gewohnheiten*` und Bilder und Video sind im Issue eingebettet; keine stillen Wiederholungen, keine übersprungenen Tests.
- [ ] **AC-28 (ruhige Bilder):** GIVEN die Probe nimmt ein Bild auf THEN wartet sie vorher, bis zwei aufeinanderfolgende Aufnahmen gleich sind (höchstens 10 Sekunden); das gilt auch für die Bilder der Workout-Probe.
- [ ] **AC-19 (Sprache):** GIVEN die neue Testdatei THEN erzwingt sie keine Sprache, sucht über Kennungen, Prüfwerte und gelieferte Namen und enthält `uitest-claude-apply` nicht; `Tests/release/test-234-sprache.sh` prüft sie mit.

## Dialog

### Runde 1
**Adversary:**
**Implementierer:**

### Runde 2
**Adversary:**
**Implementierer:**

## Herkunft der Vorbedingungen

<!-- vom Prüfer auszufüllen, siehe `precondition_origins.py` -->

## Verdict
