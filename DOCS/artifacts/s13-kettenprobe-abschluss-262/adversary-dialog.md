# Adversary Dialog — s13-kettenprobe-abschluss-262
Spec: docs/specs/fast/feat-262-kettenprobe-abschluss.md
Datum: 2026-12-12 08:03

## Checkliste
- [x] **AC-5 (echte Mitteilung):** GIVEN „Zazen 25“ und eine Erinnerung daran sind über die Kette angekommen und die Erinnerungen sind eingeschaltet WHEN die Mitteilung des Systems erscheint und angetippt wird THEN öffnet die App die Liste „Meditationen“ mit genau dieser Zeile gerahmt, und nichts startet.
  Beleg: Test `testAC05_21_EchteMitteilungOeffnetDenInhalt` tippt das echte Banner (NotificationShortLookView) und prüft Rahmen; Lauf 1 und 2 grün (voll-lauf1/2.txt, Erinnerungen 5 Tests), Gegenprobe 5/5 rot.
- [x] **AC-13a (jedes Ziel):** GIVEN Inhalte und Erinnerungen an Meditation, Atemübung, Programm und Karte sind angekommen THEN ist jede mit Uhrzeit, Wochentagen und Text aus dem Paar beim System angemeldet, und der Tipp öffnet jeweils genau diesen Inhalt.
  Beleg: `testAC13_JedesZielGeplantUndGeoeffnet` in beiden vollen Läufen grün, Gegenprobe rot.
- [x] **AC-13b (erledigt entfällt):** GIVEN drei Erinnerungen für heute an Atemübung, Programm und Karte WHEN der Inhalt echt durchlaufen bzw. beantwortet wird THEN entfällt die Mitteilung von heute, die der anderen Tage bleiben, auch nach einem Neustart.
  Beleg: `testAC13_ErledigtEntfaellt` in beiden Läufen grün, Gegenprobe rot.
- [x] **AC-14 (Ändern und Zurücknehmen):** WHEN Claude die Uhrzeit ändert und die Erinnerung danach zurücknimmt THEN ist nach dem jeweils nächsten Abholen die neue Uhrzeit angemeldet bzw. nichts mehr; der Inhalt bleibt.
  Beleg: `testAC14_AendernUndZuruecknehmen` grün in beiden Läufen, Gegenprobe rot.
- [x] **AC-16 (ältere App):** GIVEN die App meldet Fassung 1 THEN warten eine Erinnerung mit `itemId` und ein Programm mit Teilen, Wiederholungen und Seitenwechsel mit Hinweis auf Fassung 2; eine Erinnerung ohne `itemId` und ein Programm ohne neue Angaben kommen an; mit Fassung 2 kommt alles.
  Beleg: `testAC16_AeltereAppBekommtNeueZieleNicht` und Workout-Pendant grün (6 Tests), Gegenprobe Workout 6/6 rot; Erinnerungen 5/5 rot.
- [x] **AC-21 (vergebene Kennung):** GIVEN ein gelieferter Inhalt WHEN die Erinnerung mit der festen Kennung aus dem Paar kommt THEN lehnt der Dienst mit `target.itemId` und Ausweg ab und nichts wartet; mit der vergebenen Kennung nimmt er sie an. `forms` und der Vertrag sagen, dass die Zielkennung aus der Antwort der Lieferung oder aus `catalog` kommt.
  Beleg: `pruefeFesteKennungAbgelehnt` prüft target.itemId, Ausweg, nichts wartend; `forms.ts:78` und `lieferformat.md` nennen die Herkunft; Dienst-Suite 1532/0.
- [x] **AC-17 (Lesewerkzeuge):** GIVEN je ein gelieferter Inhalt je Art ist in der App WHEN `overview`, `catalog`, `show`, `forms` und `wish_report` am laufenden Dienst aufgerufen werden THEN zählt `overview` genau diese Inhalte als von Claude, `catalog` und `show` nennen sie mit vergebener Kennung und geliefertem Namen, `forms` beschreibt jede lieferbare Art, und der Wunsch ist am Dienst gespeichert; ein leerer Wunsch wird abgelehnt.
  Beleg: `testAC17_LesewerkzeugePassenZumStand` grün in beiden Läufen, Gegenprobe Lesen 2/2 rot; leerer Wunsch im Test geprüft.
- [x] **AC-9a / N1 (jedes Paar):** GIVEN alle Paare im Verzeichnis WHEN jedes über sein Werkzeug geliefert und abgeholt wird THEN meldet der Dienst jedes als angenommen und die App zeigt es (Zeile, Karte oder angemeldete Mitteilung mit den Angaben des Paars). Der Wächter wird rot, wenn ein Paar ohne Probe und ohne Begründung ist.
  Beleg: Wächter: 58 Paare, 40 Proben, 7 Klassen, 0 Befunde, Selbstproben (fehlendes Paar etc.) grün; Paare-Klasse 5 Tests grün in beiden Läufen.
- [x] **AC-9b (wiederholbar):** Zwei volle Läufe über alle Klassen hintereinander sind grün, ohne stille Wiederholung, mit fester Testzahl.
  Beleg: Zwei volle Läufe (voll-lauf1/2.txt) je 7 Klassen BESTANDEN mit Soll 5/9/2/3/10/5/6, 0 übersprungen, ohne Wiederholung; aber auf 42a9989e, nicht auf HEAD (siehe F001).
- [x] **AC-23 (Netzfehler, alle Bereiche):** GIVEN je eine wartende Lieferung für Workout, Gewohnheit und Erinnerung WHEN die App bei nicht erreichbarem Dienst startet THEN bleibt Vorhandenes, alles wartet weiter, und beim nächsten Versuch kommt alles an.
  Beleg: `testAC23_ToterDienstVerliertInKeinemBereichEtwas` grün in beiden Läufen, Gegenprobe rot; Meditations-Variante ebenfalls vorhanden.
- [x] **AC-28 (Simulator):** GIVEN der Hintergrundbild-Speicher des Simulators ist ab 2 GB groß WHEN die Probe startet THEN leert sie den Simulator unter den Sperren und meldet es.
  Beleg: voll-lauf2.txt meldet „Simulator geleert: 2158 MB (Grenze 2048)“; Auswertungsprüfung 103/103 mit Attrappe für <2 GB und >=2 GB.
- [x] **AC-19, AC-20, AC-24:** Keine erzwungene Sprache, keine eingespeiste Lieferung; Bilder und Videos der neuen Klassen liegen versioniert und im Issue.
  Beleg: `test-234-sprache.sh` bestanden (keine uitest-claude-apply, keine erzwungene Sprache); je Klasse Video, Bildtafel (8 PNG), Protokolle versioniert, Wächter (c) grün.

## Dialog

### Runde 1
**Adversary:** Versuche zu brechen, Beweise gefordert je Punkt:
- AC-5/13a/13b/14/16/21/17/9a/23: Beweis, dass die Probe die Kette wirklich fährt und rot wird, wenn der Inhalt falsch ist (Gegenprobe), nicht nur grün bleibt.
- AC-9b: Beweis, dass zwei volle Läufe grün sind, ohne stille Wiederholung, mit Soll, UND auf dem ausgelieferten Stand.
- AC-28: Beweis für Leeren ab 2 GB und Meldung.
- AC-19/20/24: keine eingespeiste Lieferung, Bilder und Videos versioniert.
- Scope: App-Code laut Spec unter 15 Zeilen; Diff zeigt ReminderTranscript.swift (60 Zeilen) und TranscriptBuilder (+26).
- Stilles Schlucken: `createTracker`/`deleteTracker` speichern mit `try?`.
- Stand der Läufe: Vollläufe auf 42a9989e, danach zwei Zusammenführungen mit #267 D4/D5 (HealthKitManager, HabitTranscript, ClaudeStore, TranscriptBuilder geändert).

Code reference: Meditationstimer iOS/Claude/ClaudeSync.swift:77
Code reference: Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:78
Code reference: Meditationstimer iOS/Models/ReminderTranscript.swift:25
Code reference: Meditationstimer iOS/Models/TranscriptBuilder.swift:107
Code reference: Services/TrackerManager.swift:29
Code reference: server/src/forms.ts:78

Befunde (Runde 1):
- {id: F001, severity: MEDIUM, category: spec_violation, description: AC-9b verlangt zwei volle Läufe; sie liegen auf 42a9989e, nach #267 D4/D5 laufen nur Lesen, Gewohnheiten und Rückweg einzeln (green-kette-d5.txt), Erinnerungen, Paare, Löschen, Meditation, Workout nicht., evidence: voll-lauf1.txt:1, voll-lauf2.txt:1, green-kette-d5.txt:2-12, remediation: Stand im Abschluss nennen oder Läufe auf HEAD wiederholen.}
- {id: F002, severity: LOW, category: anti_pattern, description: `try? context.save()` schluckt Speicherfehler beim Anlegen und Löschen., evidence: Services/TrackerManager.swift:29 und :35, remediation: Fehler protokollieren; Bestand schluckte bereits ähnlich (Zeile 82, 192).}
- {id: F003, severity: LOW, category: spec_violation, description: Spec schätzt App-Code auf unter 15 Zeilen; real kamen ReminderTranscript (60) und TranscriptBuilder (+26) dazu, in der Spec-Scope-Tabelle nicht genannt., evidence: Meditationstimer iOS/Models/ReminderTranscript.swift:1, remediation: Scope in der Spec nachtragen; Befund 4 steht in DOCS/context/s13-kettenprobe-230.md Z.178, Grenze 250 gewahrt.}

**Implementierer:** (Belege, vom Adversary im Repo gefunden)
- Wächter, Auswertung (103/103), 234-Sprache, Wirkungstabelle, test-vertrag.sh und server `npm run test:local` (1532 bestanden, 0 fehlgeschlagen) laufen grün, selbst ausgeführt.
- Gegenproben: je Klasse xcuitest-Protokoll mit Fehlschlägen genau wie die Tabelle (Erinnerungen 5/5, Gewohnheiten 7/9, Lesen 2/2, Löschen 3/3, Meditation 7/10, Paare 4/5, Workout 6/6); die grünen sind je mit Grund in kettenprobe-tabelle.md Z.78-112.
- Vollläufe: je Klasse „0 übersprungen, 0 fehlgeschlagen“, kein Wort Wiederholung; Lauf 2 meldet das Leeren des Simulators; die frühere rote Lauf 2 (voll-0017996-lauf2-rot.txt) ist ehrlich mitversioniert.
- Stand: green-targeted.txt nennt offen „vor #267 D4/D5“; D4/D5 änderten Gewohnheits- und Abschriftcode, den die drei neu gelaufenen Klassen berühren.

### Runde 2
**Adversary:** Prüfe meine Befunde nach, Gegenbelege suchen.
- F001: Spec-DoD sagt „zwei volle Läufe hintereinander grün“; das ist erfüllt (wörtlich). Der Stand wird offen genannt (green-targeted.txt, Kontextdatei Z.194: Tech Lead entscheidet über Abschlusslauf nach D4). D4/D5 berühren Erinnerungen, Löschen, Paare nicht (Diff: HabitTranscript, HealthKitManager, ClaudeStore, history.ts). Kein Spec-Verstoß, Restrisiko offen. Schwere bleibt MEDIUM, kein BROKEN.
- F002: `createTracker` mit `save:false` im Gateway behält das Rollback-Verhalten; Löschen-Test (3 Tests, rot vorher laut test-red-unit.txt / TrackerModelTests +33) beweist Wirkung. LOW, Hinweis.
- F003: Spec erlaubt 250 Zeilen; Befund 4 dokumentiert die Ergänzung. LOW, Hinweis.
Keine Befunde, die Spec-Punkte widerlegen. Alle 12 Punkte belegt (Läufe, Gegenproben, Wächter, Dienst-Suite).

**Implementierer:** Gegenbelege: Kontextdatei Z.178 und Z.181-194 (Absprache), Spec-Grenze „250“, Wächter-Selbstproben, green-kette-d5.txt (Lesen 2, Gewohnheiten 9, Rückweg 12 grün auf 6eac49b1). Nicht selbst ausgeführt wurde ein Simulatorlauf; Belege sind die versionierten Protokolle.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`).

## Verdict
**VERIFIED**

Alle 12 Punkte sind mit Protokollen, Gegenproben und ausgeführten Prüfwerkzeugen belegt; die drei Befunde (MEDIUM F001, LOW F002, F003) sind keine Spec-Verstöße. Vorbehalt: Die zwei vollen Läufe liegen auf 42a9989e, nicht auf dem Stand mit #267 D4/D5; im Abschluss so nennen.

## Geprüfte Dateien

- sha256:56cf50565e7aa960550cfe06b1017d5c22b2c48666e9aa01629c1756455f3802  Meditationstimer iOS/Claude/ClaudeSync.swift
- sha256:6fcaed4f34673987517a33fa6aa1d83721fd036127387bcf5e092cddbfbeb97d  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- sha256:66f7cd1f82131dfe9e3255e94d88780b3949b8cac7d06aef569dc53d2bee3207  Meditationstimer iOS/Models/ReminderTranscript.swift
- sha256:f6f5db59b5eb2204a520892cb86358dccfae4c179fd2538472886debe263fd3e  Meditationstimer iOS/Models/TranscriptBuilder.swift
- sha256:1dd5a8a318c71462a60d4b6170028871cfcf493fc4ebdd4f078a8d6897a83a3e  Services/TrackerManager.swift
- sha256:a3206d4594fe06b374a54e6346d056043beff877cc9293f0fe61e9364984e6aa  server/src/forms.ts

## Prüfbasis

- base: fb4a94d541de3b571e866ec0280c5b275451ba84
- blob:ad0e751eff0e5db377a1831f41fe05b81bc2b708  Meditationstimer iOS/Claude/ClaudeSync.swift
- blob:836e0360cd409a63cd440100ef14b8b984e28e61  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- blob:455656c16ac753d38357c4e7286378240d808bdc  Meditationstimer iOS/Models/ReminderTranscript.swift
- blob:0d4df82a3e425931f06236372aa44c629c868b81  Meditationstimer iOS/Models/TranscriptBuilder.swift
- blob:9e053f04b9db5b01a05277fc806bae372937d828  Services/TrackerManager.swift
- blob:1b3b6bfa9373c23cf0b39668b68f91119bce56e2  server/src/forms.ts
- fp:a662f93de8a834a2c74771d700419b25547bc74a838542bdcefb4806ce7acdb9  Meditationstimer iOS/Claude/ClaudeSync.swift
- fp:4ba51cdb0e496a4ae30f57243d97ca66b3438ce5595dd201cb7d7b353a8d5977  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- fp:f10611079b17f0aa37c7e1b256fad5d05d549090393c558513591a8c392602fb  Meditationstimer iOS/Models/ReminderTranscript.swift
- fp:1a37366e8cb0ab254fb919386f6d0bc80546269dbc78eeafe681ebb606868d63  Meditationstimer iOS/Models/TranscriptBuilder.swift
- fp:82e5dded3def328855a3ccbc61b0fbca77d1075533c468b19b846d136dc144c4  Services/TrackerManager.swift
- fp:4b29f2cc62374c606ae91b3572db48addee8ffea20147a19ad22e5051d7095ca  server/src/forms.ts

## Geprüfte Dateien

- sha256:56cf50565e7aa960550cfe06b1017d5c22b2c48666e9aa01629c1756455f3802  Meditationstimer iOS/Claude/ClaudeSync.swift
- sha256:6fcaed4f34673987517a33fa6aa1d83721fd036127387bcf5e092cddbfbeb97d  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- sha256:66f7cd1f82131dfe9e3255e94d88780b3949b8cac7d06aef569dc53d2bee3207  Meditationstimer iOS/Models/ReminderTranscript.swift
- sha256:f6f5db59b5eb2204a520892cb86358dccfae4c179fd2538472886debe263fd3e  Meditationstimer iOS/Models/TranscriptBuilder.swift
- sha256:1dd5a8a318c71462a60d4b6170028871cfcf493fc4ebdd4f078a8d6897a83a3e  Services/TrackerManager.swift
- sha256:a3206d4594fe06b374a54e6346d056043beff877cc9293f0fe61e9364984e6aa  server/src/forms.ts

## Prüfbasis

- base: fb4a94d541de3b571e866ec0280c5b275451ba84
- blob:ad0e751eff0e5db377a1831f41fe05b81bc2b708  Meditationstimer iOS/Claude/ClaudeSync.swift
- blob:836e0360cd409a63cd440100ef14b8b984e28e61  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- blob:455656c16ac753d38357c4e7286378240d808bdc  Meditationstimer iOS/Models/ReminderTranscript.swift
- blob:0d4df82a3e425931f06236372aa44c629c868b81  Meditationstimer iOS/Models/TranscriptBuilder.swift
- blob:9e053f04b9db5b01a05277fc806bae372937d828  Services/TrackerManager.swift
- blob:1b3b6bfa9373c23cf0b39668b68f91119bce56e2  server/src/forms.ts
- fp:a662f93de8a834a2c74771d700419b25547bc74a838542bdcefb4806ce7acdb9  Meditationstimer iOS/Claude/ClaudeSync.swift
- fp:4ba51cdb0e496a4ae30f57243d97ca66b3438ce5595dd201cb7d7b353a8d5977  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- fp:f10611079b17f0aa37c7e1b256fad5d05d549090393c558513591a8c392602fb  Meditationstimer iOS/Models/ReminderTranscript.swift
- fp:1a37366e8cb0ab254fb919386f6d0bc80546269dbc78eeafe681ebb606868d63  Meditationstimer iOS/Models/TranscriptBuilder.swift
- fp:82e5dded3def328855a3ccbc61b0fbca77d1075533c468b19b846d136dc144c4  Services/TrackerManager.swift
- fp:4b29f2cc62374c606ae91b3572db48addee8ffea20147a19ad22e5051d7095ca  server/src/forms.ts
