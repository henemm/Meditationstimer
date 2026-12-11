# #267 Durchgang 4: selbstfüllende Karten, zweiter Anstoß, Nachholen (Workflow `feat-267-d4-selbstfuellend`)

Spec: `DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md`, Durchgang D4 (AC-1, 2, 3, 9, 10, 16 je Teil D4, dazu AC-20, AC-21). Stand: main 932e7cd, D1 bis D3 ausgeliefert, Dienst im Betrieb auf 9528deb. Vorentscheidungen 12 bis 15: `feat-267-d3-stufenplaene.md`.

## Grenzen (bei jeder Übergabe weitergeben)

- Auto-Modus bis zur Auslieferung, Vorgabe des Tech Lead, keine Freigabe von Henning. Nur #267; #241 nicht starten; keine zusätzliche Sitzung außer einer Übergabe.
- Höchstens 5 App-Dateien und 250 Zeilen; der Hauptkontext schreibt keinen Code.
- Hennings Geräte nicht anfassen. Vor jedem Bau- oder Simulatorlauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen, direkt danach lösen, fremde nie löschen; `Scripts/kettenprobe.sh` nimmt sie selbst. Vorrang auf dem iMac vor #229.
- `Kettenprobe*.swift` im Bestand nicht ändern; kein `uitest-claude-apply` in der Kettenprobe.
- #262 ändert parallel `ClaudeSync` und `TranscriptBuilder` (Feld `reminders`): wer später ausliefert, führt zusammen.
- Die Gegenprüfung von D3 läuft noch: vor der Spec und vor der Auslieferung die Kommentare an #267 lesen.
- **Letzter Schritt:** voller Lauf aller Kettenprobe-Klassen auf dem Stand mit D4 (`Scripts/kettenprobe.sh` ohne Angabe, dazu `RueckwegGewohnheitenUITests/`), Protokoll mit Stand ablegen. Eingangsbedingung von S14 (#241); ersetzt Entscheidung 16 im D3-Kontext.
- Danach: eine Zeile an den Tech Lead (`ssh mbp`, `herdr agent prompt wC:p3Q "…"`), #267 mit Beleg je Kriterium AC-1 bis AC-22 schließen, eigenen Arbeitsbereich w6W zeitversetzt schließen. Antworten an Henning in Alltagssprache.

## Kontext

- **Dienst fertig:** `auto` ist in Vertrag, Prüfung und Rückblick seit D1 fertig; fehlendes `progress` lässt `days` seit D3 weg. D4 ändert den Dienst voraussichtlich nicht.
- **Paar:** `Contracts/transcript/rueckweg/auto.json`; der App-Test nimmt es über `offenBisD4` (`HabitTranscriptTests.swift:37`) aus, ein zweiter Test dort (Zeile 742) verlangt noch, dass `auto` fehlt.
- **App heute:** `HabitTranscript.item` lässt `answer.type == auto` weg. `describe` verlangt `text` und kennt kein Ziel. `ClaudeSync.loadMinutes` lädt nur für Stufenpläne. `TranscriptBuilder.items(window)` reicht keine Minuten durch.
- **Karte `auto`:** immer mit `rhythm`, nie mit `fulfilled` (`ClaudeDelivery.swift:432`); gespeichert steht im Text der Name der Gewohnheit, im Vertrag fehlt `text` ganz.
- **Regel im Reiter:** `WeekRhythm.sourceDays` für die laufende Woche, ganze Woche ab Wochenbeginn, auch vor Ankunft der Karte.
- **Health:** geschrieben wird nur in `HealthKitManager.logMindfulness` und `logWorkout`, immer nach der Meldung des Tagebuchs.
- **Beenden:** `ClaudeStore.endChallenge` meldet `claudeStoreDidChange`; dieselbe Meldung kommt beim Einspielen einer Lieferung, sonst nur aus dem Prüf-Einspieler.

## Analysis

### Type
Feature (Durchgang 4 der Spec #267). Ziel vor Ticket: Bereich Gewohnheiten, Baustein Rückweg. Vorhanden: alles bis auf die selbstfüllende Karte und die zwei Anstöße. Von Claude lieferbar: ja, unverändert.

### Zuschnitt (5 App-Dateien, rund +75/-15)

| Datei | Änderung |
|---|---|
| `Models/HabitTranscript.swift` | Karte `auto`: Beschreibung ohne `text` mit Ziel, Tage und Wochenstand; Bedarf an Minuten bestimmen |
| `Models/TranscriptBuilder.swift` | Minuten an die Gewohnheiten durchreichen |
| `Claude/ClaudeSync.swift` | `loadMinutes` berücksichtigt auch Karten |
| `Services/HealthKitManager.swift` | Meldung nach erfolgreichem Schreiben |
| `Claude/ClaudeSyncTrigger.swift` | beobachtet diese Meldung und `claudeStoreDidChange` |

Abweichung von der Spec: `TrackerTab` und `HabitSourceLoader` bleiben unverändert (die Regel liegt schon gemeinsam in `WeekRhythm.sourceDays`), dafür kommen `TranscriptBuilder` und `ClaudeSync` dazu. Ohne sie kämen die Minuten nicht in der Abschrift an; mit allen sieben wäre die Grenze gerissen.

### Entscheidungen

1. **Eine Regel:** Ein Tag gilt, wenn `WeekRhythm.sourceDays` mit diesem Tag als „heute“ ihn enthält. Kein zweiter Vergleich von Minuten oder Zielen.
2. **Tage:** ab Ankunft der Karte (früherer Zeitpunkt aus Lieferung und Anlage), im Tagefenster, nicht älter als 90 Tage; nur erfüllte Tage, ohne Wert und Notiz.
3. **Wochenstand wie im Reiter:** ganze Woche ab Wochenbeginn, auch Tage vor der Ankunft. So steht bei Claude dieselbe Zahl, die Henning sieht.
4. **Nicht lesbar:** Minuten-Ziel ohne lesbare Minuten oder gelöschte Ziel-Gewohnheit → `progress` fehlt ganz; lesbar und leer → leere Tage und 0. Gewohnheits-Ziele hängen nicht an Health.
5. **Bedarf:** frühester Tag aus Stufenplänen (wie bisher) und Karten mit Minuten-Ziel (Ankunft oder Wochenbeginn, das frühere; höchstens 90 Tage zurück). Ohne Minuten-Ziel keine Abfrage (AC-22). Als Wert bestimmen, kein Datenbank-Objekt über das Laden halten.
6. **Anstoß:** Meldung erst nach erfolgreichem Schreiben. Jede geschriebene Einheit stößt an, auch ohne passende Karte (Minuten stehen sonst nirgends, eine Vorprüfung spart nichts). `claudeStoreDidChange` deckt „Challenge beenden“ ab; ein Durchlauf mit Lieferung zieht genau einen weiteren nach sich, der ohne Lieferung endet. Keine Schleife.
7. **AC-20:** nur ein Test, kein App-Code erwartet. Er kann deshalb vor der Umsetzung schon grün sein; das wird ausgewiesen, mit Gegenprobe im Test.
8. **Kettenprobe, zwei neue Tests:** (a) Karte über das Werkzeug mit Ziel 1 Minute Meditation, echte Stille-Einheit über 60 Sekunden, Rückblick zeigt den Tag und 1 von n ohne Neustart; (b) laufender Stufenplan, „Challenge beenden“, der Plan fehlt binnen 30 Sekunden im Rückblick. Echte Uhr, weil Einheiten mit der echten Uhr geschrieben werden. Vorher Einheiten der Woche löschen und Health erlauben (`uitest-seed-session` mit `UITEST_SEED_RESET=1` ohne Minuten), dann belegen, dass der Rückblick noch leer ist; sonst macht eine Einheit aus einem früheren Lauf den Test falsch grün. Feste Testzahl 8 → 10.

### Alternative (verworfen)
Health selbst beobachten (`HKObserverQuery`) statt einer eigenen Meldung: sähe auch Einheiten anderer Geräte, zählt aber nur app-eigene und bräuchte Hintergrundrechte. Keine ADR betroffen.

### Weitere Dateien (zählen nicht zur App-Grenze)
`HabitTranscriptTests`, `ClaudeSyncTests`, `ClaudeSyncTriggerTests`, `RueckwegGewohnheitenUITests`, `Scripts/kettenprobe.sh` (Testzahl), Goldendatei unter `Contracts/transcript/app-generated/`, `DOCS/vertrag/lieferformat.md:172`, `DOCS/vertrag/wirkungstabelle.md:137`.

### Risiko
Niedrig bis mittel: Anzeige unverändert; jede Einheit löst einen zweiten Abgleich aus (höchstens einer mehr je Einheit).

### Open Questions
- keine (Produkt)

## Nachträge der Gegenprüfung von D3 (Kommentar an #267, 11.12.2026 17:26 UTC, „Einordnung Tech Lead“)

Die Nummern des Tech Lead sind in der Spec teils vergeben, daher:

| Tech Lead | Spec | Inhalt | Durchgang |
|---|---|---|---|
| AC-17 | AC-20 | Nachholen nach Netzfehler, Verhaltenstest; gilt auch beim nächsten Öffnen nach abgelaufener Hintergrundzeit. Nicht noch einmal verschieben | D4 |
| AC-18 | AC-23 | Vorzeitig beendeter Stufenplan steht als abgebrochen mit erreichtem Stand im Rückblick | D5 |
| AC-19 | AC-24 | Rückblick erklärt `goals`, Zählweise von `stage`, „noch nicht begonnen“ gegen „nicht lesbar“ | D4 (nur Dienst) |
| AC-22 | AC-25 | Von der App erzeugte Abschriften mit `trackersFrom` bzw. `trackerDays` als Golddateien über die echte Route | D4 (nur Tests) |
| Kette | AC-26 | „Plan vorbei ohne Erledigung“ und Ziel-Stufe als letzte Stufe; Minuten-Ziel über die Karte aus AC-3 | D4 (nur Tests) |
| Beleg | AC-9 | Voller Lauf aller Klassen am Ende, Rohprotokoll (xcuitest, dienst) je Klasse mit Stand-Zeile im Repo | nach D5 |

Im Abschlusskommentar außerdem nennen: über 50 Gewohnheiten, über 20 Pläne, Einzelfehler ohne Vermerk.

### Neuer Zuschnitt: zwei Auslieferungen
Alles zusammen bräuchte 7 App-Dateien (Grenze 5). Daher **D4** (selbstfüllende Karten, Anstoß nach Health, AC-20, 24, 25, 26) und **D5** (AC-23 samt Anstoß nach „Challenge beenden“), je eigener Workflow-Lauf, je zuerst der Dienst. #267 schließt erst nach D5. Der volle Lauf aller Klassen gehört auf den Stand mit D5.

### Entwurf AC-24 (Dienst)
`history.challenges[]` bekommt ein freiwilliges `goalsMissing: [{stage, reason}]`, nur wenn eine Ziel-Stufe keinen Eintrag in `goals` hat: `notStarted`, wenn ihr erster Tag nach „heute“ des Dienstes liegt, sonst `unknown` (Health nicht lesbar oder Ziel-Gewohnheit gelöscht). `goals` bleibt unverändert. Werkzeugbeschreibung: `stage` zählt ab 0, `of` = vergangene Tage der Stufe mit heute, `goalsMissing` heißt unbekannt oder noch nicht dran, nie „nicht geschafft“.

### Entwurf AC-23 (D5)
- App: „Challenge beenden“ legt den Rahmen mit Datum in eine eigene Liste (eigener Schlüssel in UserDefaults), der Reiter liest sie nie. Die Abschrift führt beide zusammen; ein laufender Plan mit derselben Kennung hat Vorrang. Stand eingefroren am Tag des Beendens; Frist und Höchstzahl wie bei laufenden Plänen, beim Schreiben aufräumen.
- Vertrag: freiwilliges `ended` (Datum) am Stufenplan; Rückblick reicht es weiter, `completed` rechnet mit diesem Tag statt „heute“.
- Datenbanksperre erlaubter Schlüssel am Dienst prüfen (Migration 010 war in D3 genau deshalb nötig).

### Nach der Gegenprüfung der D4-Analyse
Dienst, Regel, Schleifenfreiheit und Kalender bestätigt. Übernommen:
- Die Kettenprobe mit echter Einheit belegt den Anstoß nach Health nicht (das Tagebuch stößt kurz vorher an, die Minuten werden erst danach gelesen); der Beleg ist der Unit-Test mit der Meldung allein.
- Zurücksetzen der Einheiten läuft nebenher: erst Start mit `uitest-seed-session` und `UITEST_SEED_RESET=1`, dann zweiter Start ohne dieses Argument, und „leer“ zählt erst bei einer jüngeren Abschrift. Einheit rund 70 s; `logMeditationAsYogaWorkout` muss aus sein.
- `loadMinutes` endet heute ohne gespeicherten Stufenplan; der Bedarf der Karten braucht die Gewohnheiten vor dem Laden (nur Werte behalten).
- Gelungene Tage einer Ziel-Gewohnheit ab Beginn der Woche des ersten gezeigten Tages rechnen.
- Ziel-Minuten klemmt schon die Vorprüfung am Dienst auf 1 bis 180; die Karte nutzt dieselbe Umrechnung wie die Ziel-Stufe.
- `PhoneMindfulnessReceiver` schreibt Einheiten der Uhr selbst nach Health, ohne Meldung. Das wird benutzt (Uhr schickt Einheiten ans iPhone), kommt als eine Zeile in D5, weil D4 schon 5 Dateien hat. D5-Dateien damit: `ClaudeStore`, `HabitTranscript`, `ClaudeSync`, `ClaudeSyncTrigger`, `PhoneMindfulnessReceiver`.
