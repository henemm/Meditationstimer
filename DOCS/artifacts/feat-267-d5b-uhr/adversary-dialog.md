# Adversary Dialog — feat-267-d5b-uhr
Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
Datum: 2026-12-12 06:03

## Checkliste
- [x] **Input:** Antworten in der App auf Gewohnheiten und Stufenpläne von Claude.
- [x] **Output:** Abschrift mit `trackers` und `challenges`; `history` zeigt beides.
- [x] **Side effects:** mehr Abgleiche (nach Antworten und Sitzungen statt nur beim Öffnen). Keine neue Berechtigung, keine neuen Einstellungen, keine neue Abhängigkeit, keine Änderung der Tracker-Datenbank.
- [x] **AC-1:** (Abschrift, D1 und D3, selbstfüllende Karten D4) GIVEN Gewohnheiten und Stufenpläne von Claude in der App WHEN die App ihre Abschrift baut THEN enthält sie je Gewohnheit Kennung, Name, Herkunft und die Tage nach der Tabelle oben, je Stufenplan Stufen, Starttag, Tagesstatus und Notizen, für Ziel-Stufen und Wochenrhythmus „x von y“; die von der App erzeugten Beispieldateien bestehen die Prüfung des Dienstes, und der Dienst prüft jede neue Regel mit je einem gültigen und einem ungültigen Beispiel.
- [x] **AC-2:** (jede Antwortart, D1 und D3, selbstfüllende Karten D4) GIVEN die im Liefer-Schema erlaubten Arten (Skala, Notiz, selbstfüllend, Zähler, Ja/Nein, Stufen, Wahrnehmen, Vermeiden, Impuls, Frage, Ziel) WHEN die Vollständigkeitsprüfung läuft THEN gibt es je Art ein Paar aus Lieferung, Antwort, erwartetem Ausschnitt der Abschrift und erwarteter Zeile im Rückblick, gelesen von App-Test und Dienst-Test; die Liste der Arten kommt aus `felder.json` und dem Liefer-Schema, eine neue Art ohne Paar macht die Prüfung rot.
- [x] **AC-3:** (Kette, D1, D3 und D4) GIVEN der lokal gestartete echte Dienst WHEN Claude über das Werkzeug eine Karte liefert, die App sie abholt und sie in der App beantwortet wird THEN zeigt `history` genau diese Antwort mit Notiz; ebenso zeigt `history` nach drei beantworteten Tagen einer Woche 3 von 3 (D1) und bei einem Stufenplan nach dem letzten Tag alle Tage, Notizen, Summen der Ziel-Stufen und `completed` wahr (D3) und bei einer Karte, die sich selbst füllt, den Tag der Einheit ohne erneutes Öffnen (D4).
- [x] **AC-4:** (Auslöser, D2) GIVEN die App ist geöffnet und angemeldet WHEN eine Karte beantwortet, ein Zähler oder eine Stufe eingetragen oder eine Sitzung beendet wird THEN steht der Eintrag ohne Neustart und ohne Wechsel in den Hintergrund am Dienst, belegt durch Abfrage mit Frist von 30 Sekunden.
- [x] **AC-5:** (Zurücknehmen und Ändern, D1) GIVEN eine beantwortete Gewohnheit von Claude WHEN Claude sie zurücknimmt THEN fehlen ihr Eintrag und ihre Antworten in der nächsten Abschrift und im Rückblick, die Gewohnheit selbst bleibt in der App und geht als eigener Baustein ohne Antworten mit; WHEN Claude sie stattdessen ändert THEN bleiben alle bisherigen Tage erhalten und der neue Name steht dabei.
- [x] **AC-6:** (nur Antworten auf Claudes Gewohnheiten, D1) GIVEN eigene und eingebaute Gewohnheiten mit Einträgen WHEN die App ihre Abschrift baut THEN stehen dort nur Kennung, Name, Symbol, Art und Einstellungen, nie Einträge; der Dienst lehnt `card` oder `progress` an `own` und `builtin` ab; die versteckten Hilfs-Gewohnheiten der Stufenpläne tauchen nie auf. Begründung: gleiche Regel wie bei Programmen und Meditationen, und Claude braucht die Kennung, um ein Ziel darauf zu setzen.
- [x] **AC-7:** (ältere App und Grenzen, D1) GIVEN eine Abschrift ohne `trackers` und `challenges` WHEN sie am Dienst ankommt THEN wird sie angenommen und alle Antworten bleiben wie bisher, mit leerer Liste `trackers` im Rückblick; mehr als 50 Gewohnheiten, 20 Stufenpläne oder 90 Tage lehnt der Dienst ab, und jede Ablehnung nennt nur den Pfad, nie den Inhalt.
- [x] **AC-8:** (Datum, D1) GIVEN die feste Uhr der App steht auf einem anderen Tag als die echte WHEN eine Karte, ein Stufenplan-Tag oder ein Zähler beantwortet wird THEN tragen Eintrag, Abschrift und Rückblick den Tag der festen Uhr; bei Gewohnheiten mit eigenem Tagesbeginn gehört ein Eintrag vor dieser Stunde zum Vortag.
- [ ] **AC-9:** (kein Falsch-Grün, D1 bis D5) GIVEN jede Kette aus AC-3 bis AC-5 WHEN derselbe Vergleich gegen einen absichtlich falschen Erwartungswert läuft THEN schlägt er nachweislich fehl; die Läufe haben keine stille Wiederholung, melden eine feste Testzahl ohne Übersprungene, und die Protokolle des letzten grünen Laufs liegen unter `DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/`. Nach D5 läuft jede Kettenprobe-Klasse (Meditation, Workout, Gewohnheiten, Lesen und Rückweg, soweit vorhanden) einmal auf demselben eingecheckten Stand; je Klasse liegt das Rohprotokoll von App und Dienst mit einer Zeile zum Stand im Repo. — NACHGELAGERT
- [x] **AC-10:** (Datenschutz, D1, D3 und D4) GIVEN Einträge mit Auslöser, Ort, Uhrzeit und Notiz an einer Gewohnheit, die keine Karte ist, sowie Minuten aus Health WHEN die App ihre Abschrift baut THEN kommt nichts davon darin vor; hinaus geht nur, was im Abschnitt „Was hinausgeht“ steht, und die Zustimmungsseite sagt das wörtlich wie oben.
- [x] **AC-11:** (eine Einzelheit verdirbt nie alles, D1 und D3) GIVEN ein Name, Symbol, eine Stufe oder ein Stufenplan, den der Dienst ablehnen würde WHEN die App ihre Abschrift baut THEN bereinigt sie diese Einzelheit, ersetzt ein unzulässiges Symbol durch ein neutrales oder lässt nur diesen Eintrag weg; die Abschrift bleibt gültig und Meditation und Workout kommen an.
- [x] **AC-12:** (Größe, D1, Stufenpläne D3) GIVEN der größtmögliche Inhalt (50 Gewohnheiten, je 90 Tage mit längster Notiz, dazu 1000 Sitzungen) WHEN die App ihre Abschrift baut THEN bleibt sie unter der Grenze des Dienstes von 256 KiB, indem sie das Tagefenster der Gewohnheiten von 90 auf 30, 7 und zuletzt 0 Tage verkürzt; Sitzungen werden dafür nie gekürzt. Reicht auch das nicht, fehlen in dieser Abschrift zuerst die Stufenpläne (D3, das Tagefenster beginnt dann wieder bei 90) und zuletzt auch `trackers` ganz, damit Meditation und Workout ankommen.
- [x] **AC-13:** (nach Mitternacht, D1) GIVEN es ist in Deutschland 00:30 Uhr und der UTC-Tag noch der Vortag WHEN eine Karte beantwortet und die Abschrift gesendet wird THEN nimmt der Dienst sie an, und der Rückblick ohne Zeitraumangabe zeigt die Antwort unter dem deutschen Tag; ein Tag, der zwei Tage nach dem UTC-Tag liegt, wird abgelehnt.
- [x] **AC-14:** (kein verlorener Durchlauf, D2) GIVEN ein Abgleich läuft gerade WHEN in dieser Zeit mehrere Antworten gespeichert werden THEN folgt genau ein weiterer Durchlauf mit allen Antworten; zwei Abschriften in derselben Sekunde tragen aufsteigende Zeitpunkte, sodass der Dienst die spätere nicht verwirft; ein Durchlauf ohne neue Lieferung löst keinen weiteren aus.
- [x] **AC-15:** (antworten und App sofort verlassen, D2) GIVEN eine Antwort wird gegeben WHEN die App unmittelbar danach in den Hintergrund geht THEN fordert sie Hintergrundzeit an und die Antwort steht ohne erneutes Öffnen am Dienst.
- [x] **AC-16:** (Health nicht lesbar, D3 und D4) GIVEN die Minuten aus Health lassen sich nicht lesen WHEN die App ihre Abschrift baut THEN fehlt bei Stufenplänen der Eintrag in `goals` für genau die Ziel-Stufen, die an Minuten hängen (D3), und bei einer selbstfüllenden Karte `progress` ganz (D4), statt 0 zu melden; Ziel-Stufen auf eine Gewohnheit und alles Übrige kommen an. Ebenso fehlt der Eintrag, wenn die Ziel-Gewohnheit gelöscht ist. Sind die Minuten lesbar und leer, steht dort 0. Der Reiter zeigt nicht Lesbares weiter wie bisher als offen.
- [x] **AC-17:** (feste Testzahl, D2) GIVEN eine ganze Testklasse mit hinterlegtem Soll in `Scripts/kettenprobe.sh` (Rückweg-Klasse) WHEN der Lauf mehr oder weniger Tests ausführt als das Soll THEN endet er rot und nennt Soll und Ist, auch wenn alle gelaufenen Tests grün sind; Klassen ohne hinterlegtes Soll und Einzeltests werden gewertet wie bisher.
- [x] **AC-18:** (Ablehnung reißt nichts mit, D2, in D3 um Stufenpläne erweitert) GIVEN der Dienst lehnt eine Abschrift mit `trackers` oder `challenges` mit 400 ab WHEN der Abgleich läuft THEN sendet die App im selben Durchlauf genau einmal dieselbe Abschrift ohne beide nach, mit dem Vermerk aus AC-19, alles andere bleibt (auch `reminders`, falls vorhanden), sodass Meditation und Workout ankommen; ins Protokoll kommt nur Status und Grund, nie Inhalt; wird auch die zweite abgelehnt oder trägt die erste keines von beiden, endet der Durchlauf ohne weiteren Versuch, und andere Fehler (401, 5xx, kein Netz) lösen kein Nachsenden aus.
- [x] **AC-19:** (Kürzung sichtbar, D3) GIVEN die App kürzt ihre Abschrift wegen der Größe (AC-12) oder sendet nach einer Ablehnung ohne Gewohnheiten und Stufenpläne nach (AC-18) WHEN die Abschrift ankommt THEN trägt sie den Vermerk `shortened` und `history` zeigt ihn: ab welchem Tag die Antworten vollständig sind, oder was ganz fehlt; eine ungekürzte Abschrift trägt keinen Vermerk. Belegt mit einer von der App erzeugten Goldendatei, die der Dienst-Test prüft, und am Dienst mit je einem gültigen und ungültigen Beispiel je Regel.
- [x] **AC-20:** (Nachholen nach Netzfehler, D4) GIVEN eine Antwort wird ohne Netz gegeben und das Senden scheitert WHEN das Netz wieder da ist und der nächste Anstoß oder das nächste Öffnen kommt THEN steht diese Antwort am Dienst, ohne dass sie erneut gegeben werden muss; dasselbe gilt, wenn die Hintergrundzeit vor dem Senden abgelaufen ist und die App später geöffnet wird.
- [x] **AC-21:** (Anstoß nach Health D4, nach Beenden D5) GIVEN eine geöffnete, angemeldete App WHEN eine Einheit nach Health geschrieben ist, an der eine selbstfüllende Karte oder eine Ziel-Stufe hängt, oder ein Stufenplan beendet wird THEN zeigt der Rückblick binnen 30 Sekunden den neuen Stand, ohne Neustart; ein Durchlauf, der selbst eine Lieferung einspielt, löst dadurch keine Schleife aus.
- [x] **AC-22:** (Reiter unverändert, D3) GIVEN der Reiter und der Rückweg nutzen denselben Lader WHEN Ziel-Stufen und Wochenkarten angezeigt werden THEN zeigt der Reiter dasselbe wie vorher, belegt durch die unveränderten vorhandenen Tests dazu; ohne Ziel auf Minuten (Stufenplan oder Karte) fragt die App Health für den Rückweg nicht ab.
- [x] **AC-23:** (vorzeitig beendet, D5) GIVEN ein begonnener Stufenplan mit erledigten Tagen und Notizen WHEN Henning ihn vor dem letzten Tag beendet THEN zeigt der Rückblick ihn mit `ended` (Tag des Beendens), `completed` falsch und dem bis dahin erreichten Stand, auch an späteren Tagen unverändert, nicht als „nie geliefert“; in der App bleibt er verschwunden wie heute. Liefert Claude denselben Plan neu, zeigt der Rückblick nur den neuen. Belegt mit einer von der App erzeugten Goldendatei, die der Dienst prüft, und in der Kettenprobe.
- [x] **AC-24:** (Rückblick erklärt Ziel-Stufen, D4) GIVEN Stufenpläne mit einer noch nicht begonnenen, einer nicht lesbaren und einer lesbaren Ziel-Stufe WHEN Claude `history` liest THEN steht die lesbare in `goals`, die beiden anderen stehen mit `notStarted` und `unknown` in `goalsMissing`; hat jede Ziel-Stufe eine Summe oder gibt es keine, fehlt `goalsMissing`. Die Beschreibung des Werkzeugs erklärt `goals`, `stage` ab 0 und beide Gründe; ein Test prüft den Wortlaut.
- [x] **AC-25:** (gekürzte Abschrift der App am Dienst, D4) GIVEN zwei von der App gebaute, wegen der Größe gekürzte Abschriften, eine mit `trackersFrom`, eine mit `omitted` `trackerDays` WHEN sie über die echte Route des Dienstes gesendet werden THEN nimmt er beide an und `history` zeigt ihren Vermerk unverändert; der App-Test belegt, dass die App genau diese Dateien baut.
- [x] **AC-26:** (Abschluss in der Kette, D4) GIVEN ein Stufenplan, dessen letzte Stufe ein Ziel auf eine Gewohnheit ist WHEN am letzten Tag das Ziel noch offen ist, dann erreicht wird THEN ist `completed` erst falsch, dann wahr; GIVEN ein zweiter Plan, an dem nichts erledigt wird WHEN der Tag nach seinem letzten Tag kommt THEN zeigt der Rückblick `completed` wahr mit null erledigten Tagen.

## Dialog

**Umfang dieser Runde:** D5b ändert als App-Datei nur `Meditationstimer iOS/PhoneMindfulnessReceiver.swift` (Uhr-Anteil von AC-21). Abgehakt sind: AC-21 direkt (Code und 3 Tests, siehe unten) sowie alle übrigen Punkte außer AC-9 als "von D5b nicht berührt, Beleg": die Protokolle `feat-267-d2-ausloeser`, `feat-267-d3-stufenplaene`, `feat-267-d4-selbstfuellend`, `feat-267-d5-abgebrochen` (je VERIFIED) und die komplette App-Unit-Suite auf diesem Stand (`test-run-output.txt`: 1369 Tests, 1 übersprungen, 0 Fehler, TEST SUCCEEDED). Der übersprungene Test ist `TrackerSchemaMigrationTests.testGeneratorSchreibtFixture` (`XCTSkip`, nur mit Umgebungsvariable `TRACKER_FIXTURE_GENERATE` aktiv, ein Fixture-Generator und kein Prüftest): zulässig. Die Punkte Input, Output und Side effects bleiben gültig: keine neue Berechtigung (Freigabe-Anfrage unverändert), keine neue Einstellung. AC-9 bleibt offen: verlangt den vollen Kettenprobe-Lauf auf dem Endstand, der erst nach dieser Runde kommt.

### Runde 1
**Adversary:** Behauptung: Meldung nur bei Erfolg, nicht bei Fehler/false/ungueltiger Einheit; Betrieb unveraendert; Thread-sicher.
Code reference: Meditationstimer iOS/PhoneMindfulnessReceiver.swift:62
Beweis P1: saveMindful (Z.62-75) hat Guard `end > start` vor dem Speichern, Completion `guard ok, error == nil else { return }`, dann genau ein `center.post(.healthSessionSaved)` (Z.72-73). Tests testUhrMeldetNachErfolgreichemSpeichern, testUhrMeldetNichtWennSpeichernScheitert (false+Fehler, false ohne Fehler), testUhrIgnoriertUngueltigeEinheit: 3 passed, 0 failed (xcodebuild, TEST SUCCEEDED).
Code reference: Meditationstimer iOS/PhoneMindfulnessReceiver.swift:36
Beweis P2: Standard-Init (saver HKHealthStore(), center .default, activate true) ruft activateWCSession und requestHealthAuthorization (Z.36-47). Der Cast `store as? HKHealthStore` (Z.52) ist im Betrieb nie nil, da der Standard-Saver HKHealthStore ist; einziger Aufrufer `PhoneMindfulnessReceiver()` in Meditationstimer_iOSApp.swift:17. Ausloeser: ClaudeSyncTrigger.swift:33 beobachtet `.healthSessionSaved` auf NotificationCenter.default; request() setzt pending, drain() fuehrt einen Durchlauf aus; der Durchlauf schreibt nichts nach Health und postet nicht `.healthSessionSaved`, also keine Schleife.
Beweis P3: Der Beobachter nutzt `Self.onMain` (ClaudeSyncTrigger.swift): Main-Thread -> assumeIsolated, sonst Task @MainActor; Rueckruf von HealthKit auf Hintergrund-Thread ist sicher. Der Test sendet die Rueckmeldung bewusst auf DispatchQueue.global.
Beweis P4: `git diff --stat fb4a94d` zeigt als App-Datei nur PhoneMindfulnessReceiver.swift (Rest Doku/Artefakte/Test); Testdatei gegen 6e264df ohne Diff.
**Implementierer:** (nicht befragt)

### Runde 2
**Adversary:** Gegenprobe.
- Mehrfachmeldung: ein save -> ein post; doppelte Zustellung durch WCSession (Altverhalten) speichert doppelt und meldet doppelt, jeweils nach echtem Speichern; Sammelpause 1 s fasst zusammen. Kein Befund.
- Zyklus: `.healthSessionSaved` wird nur in HealthKitManager.swift:50 und PhoneMindfulnessReceiver.swift:73 gepostet, nur im Trigger beobachtet; keine Rueckwirkung des Abgleichs.
- Closure faengt `center`, nicht self; Freigabe waehrend des Speicherns harmlos.
- Ende == Beginn: `end > start` false, nichts gespeichert (nicht eigens getestet, Code eindeutig).
- Protokoll-Signatur identisch zu HKHealthStore.save; kompiliert und laeuft.
Kein Befund. Hinweis LOW (kein Mangel): Tests laufen mit activate:false; das Betriebs-Init ist nur durch Code-Lesung belegt.

**Confirmation:** AC-21 (Uhr-Anteil) CONFIRMED
Code reference: Meditationstimer iOS/PhoneMindfulnessReceiver.swift:72
Evidence: post nur bei ok und ohne Fehler; Tests gruen.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Geprueft: `.healthSessionSaved` wird nur bei `ok == true` und `error == nil` gepostet.

## Verdict

**VERIFIED**

Alle Checklistenpunkte belegt (1 Meldung nur bei Erfolg, 2 Betrieb unveraendert, genau ein Abgleich ohne Schleife, 3 Thread-Sicherheit via onMain, 4 nur eine App-Datei, Tests unveraendert). D5b-Tests 3 passed, 0 failed, 0 uebersprungen. Keine Befunde. Offen: AC-9 (voller Kettenprobe-Lauf auf dem Endstand steht aus, nicht Teil von D5b); 28 von 29 Punkten abgehakt.

## Geprüfte Dateien

- sha256:a84ebdcf81403fd0da1c3b2c8c654ab6dcab25fa9b871c0c3b5732cc5d0b1b63  Meditationstimer iOS/PhoneMindfulnessReceiver.swift

## Prüfbasis

- base: fb4a94d541de3b571e866ec0280c5b275451ba84
- blob:ae1369dafc5155a3a6d033e451bb4570921fd7ac  Meditationstimer iOS/PhoneMindfulnessReceiver.swift
- fp:bb5e63b143843c61619fda54fe0650b4d70722fc00126ac4a9ed7758242af8d9  Meditationstimer iOS/PhoneMindfulnessReceiver.swift

## Geprüfte Dateien

- sha256:a84ebdcf81403fd0da1c3b2c8c654ab6dcab25fa9b871c0c3b5732cc5d0b1b63  Meditationstimer iOS/PhoneMindfulnessReceiver.swift

## Prüfbasis

- base: fb4a94d541de3b571e866ec0280c5b275451ba84
- blob:ae1369dafc5155a3a6d033e451bb4570921fd7ac  Meditationstimer iOS/PhoneMindfulnessReceiver.swift
- fp:bb5e63b143843c61619fda54fe0650b4d70722fc00126ac4a9ed7758242af8d9  Meditationstimer iOS/PhoneMindfulnessReceiver.swift

## Geprüfte Dateien

- sha256:a84ebdcf81403fd0da1c3b2c8c654ab6dcab25fa9b871c0c3b5732cc5d0b1b63  Meditationstimer iOS/PhoneMindfulnessReceiver.swift

## Prüfbasis

- base: fb4a94d541de3b571e866ec0280c5b275451ba84
- blob:ae1369dafc5155a3a6d033e451bb4570921fd7ac  Meditationstimer iOS/PhoneMindfulnessReceiver.swift
- fp:bb5e63b143843c61619fda54fe0650b4d70722fc00126ac4a9ed7758242af8d9  Meditationstimer iOS/PhoneMindfulnessReceiver.swift

## Geprüfte Dateien

- sha256:a84ebdcf81403fd0da1c3b2c8c654ab6dcab25fa9b871c0c3b5732cc5d0b1b63  Meditationstimer iOS/PhoneMindfulnessReceiver.swift

## Prüfbasis

- base: fb4a94d541de3b571e866ec0280c5b275451ba84
- blob:ae1369dafc5155a3a6d033e451bb4570921fd7ac  Meditationstimer iOS/PhoneMindfulnessReceiver.swift
- fp:bb5e63b143843c61619fda54fe0650b4d70722fc00126ac4a9ed7758242af8d9  Meditationstimer iOS/PhoneMindfulnessReceiver.swift

## Geprüfte Dateien

- sha256:a84ebdcf81403fd0da1c3b2c8c654ab6dcab25fa9b871c0c3b5732cc5d0b1b63  Meditationstimer iOS/PhoneMindfulnessReceiver.swift

## Prüfbasis

- base: fb4a94d541de3b571e866ec0280c5b275451ba84
- blob:ae1369dafc5155a3a6d033e451bb4570921fd7ac  Meditationstimer iOS/PhoneMindfulnessReceiver.swift
- fp:bb5e63b143843c61619fda54fe0650b4d70722fc00126ac4a9ed7758242af8d9  Meditationstimer iOS/PhoneMindfulnessReceiver.swift
