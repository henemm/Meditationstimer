# Adversary Dialog — feat-336-datenschutz-manifest
Spec: docs/specs/fast/feat-336-datenschutz-manifest.md
Datum: 2026-12-20 20:37

## Checkliste
- [x] **AC-1:** Given die drei Manifeste / When die Release-Prüfung sie liest / Then sind sie gültig, nennen kein Tracking, die App genau die sechs Datentypen aus der Tabelle (verknüpft, Zweck App Functionality) und App und Watch für UserDefaults den Grund CA92.1.
- [x] **AC-2:** Given der Quelltext von App, Widget und Watch / When die Release-Prüfung ihn nach Schnittstellen aus Apples Liste durchsucht / Then hat jede gefundene im Manifest ihres Ziels einen Grund, und ein Manifest nennt keine, die der Code nicht benutzt.
- [x] **AC-3:** Given ein fertiges Archiv / When `Scripts/testflight-upload.sh` es vor dem Hochladen prüft / Then bricht es ab, wenn in der App, im Widget oder in einer enthaltenen Watch-App das Manifest fehlt oder vom Quellstand abweicht; mit nachgebauten Archiven für beide Fälle getestet.
- [x] **AC-4:** Given die Build-Nummer 8 und `HHClaudeEnabled = true` / When der Bau archiviert und hochgeladen wird / Then meldet das Werkzeug den Upload von 3.2.1 (8) als erfolgreich, und der Beleg (Manifeste im Archiv, Schalter an, Watch-App enthalten ja oder nein) steht im Issue.
- [x] **AC-5:** Given die Vorlage für die Store-Angaben / When die Release-Prüfung sie mit dem Manifest der App vergleicht / Then nennt sie genau dieselben Datentypen mit denselben Angaben zu Verknüpfung, Tracking und Zweck, und je Datentyp den passenden Absatz, der im Datenschutztext wörtlich als Überschrift vorkommt.
- [x] **AC-6:** Given der erfolgreiche Upload / When die freigegebenen Absätze „Deine Zustimmung“ und „Zustimmung widerrufen“ online gestellt sind / Then besteht `DATENSCHUTZ_LIVE=1 Tests/release/test-335-datenschutztext.sh` für beide Sprachen; vor dem Upload ändert sich die Website nicht.

## Dialog

### Runde 1
**Adversary:** Statisch geprüft, Gesamtlauf `Tests/release/test-336-datenschutz-manifest.sh`: 72 Prüfungen, 72 bestanden, 0 fehlgeschlagen; `test-testflight-config.sh`: 22/22. Keine xcodebuild-, Simulator- oder Netzaufrufe.

- AC-1: Alle drei Manifeste gelesen. App: NSPrivacyTracking false, TrackingDomains leer, genau sechs Datentypen (UserID, DeviceID, Health, Fitness, OtherUserContent, OtherDiagnosticData), je Linked true, Tracking false, Zweck nur AppFunctionality, UserDefaults mit CA92.1. Watch: keine Daten, UserDefaults CA92.1. Widget: keine Daten, keine APIs. PROVEN.
- AC-2: Symbolsuche (nur Code, ohne Kommentare/Strings) arbeitet je Ziel mit den Quellen laut Projektdatei (synchronisierte Ordner samt Ausnahmen). Eigene Gegenprobe: `grep` über alle Swift-Quellen außerhalb Tests auf FileTimestamp-, SystemBootTime-, DiskSpace-, ActiveKeyboards-Symbole einschließlich Varianten, die die Prüfung nicht führt (contentModificationDate, systemFileNumber, volumeAvailableCapacity, NSFile*, NSURL*Key, clock_gettime, mach_continuous_time, fileSize): 0 Treffer. ProcessInfo kommt nur mit environment/arguments vor, nicht mit systemUptime. UserDefaults/AppStorage: 26 Dateien App, 1 Watch (ContentView), 0 Widget, 0 Services. Keine Swift-Pakete (kein XCRemoteSwiftPackageReference), keine anderen .xcprivacy. PROVEN.
- AC-3: Eigene nachgebaute Archive (Kopie des Skripts in der Ablage): ok, ok mit Schrägstrich, App-Manifest binär umgewandelt (gleicher Inhalt, wird akzeptiert), Watch-Manifest fehlt, Widget-Manifest leer, Widget fehlt ganz, zwei Watch-Apps davon eine ohne Manifest, Archiv existiert nicht, NSPrivacyTracking 0 statt false: jeweils Abbruch mit Exit 1 und klarer Meldung, ok-Fall Exit 0. Aufruf im Upload-Skript steht nach HHClaudeEnabled-Prüfung und vor -exportArchive, set -e greift. PROVEN (für nachgebaute Archive; echtes Archiv unter AC-4).
- AC-5: Vorlage hat dieselben sechs Typen mit ja/nein/App Functionality wie das App-Manifest; die Absatz-Überschriften kommen wörtlich in Abschnitt 4 von `entwurf-de.md` vor. PROVEN, mit F002.
- Inhalt: Der Code sendet über `ServiceClient` nur: `auth/apple` (identityToken, nonce, code; `requestedScopes = []`), logout, delete, claim mit `X-Device`, result, `app/transcript`. Die Abschrift (`TranscriptBuilder`) enthält Übungen, Programme, Atemübungen, Lieferungen, Verlauf 90 Tage, Serien; dazu Erinnerungen und Gewohnheiten (`HabitTranscript`). Keine Standort-, Kontakt-, Kauf-, Absturz- oder Nutzungsdaten, keine Werte aus HealthKit. Die sechs Typen decken das ab; ein fehlender Typ ist nicht erkennbar. Netzcode steht nur in `ClaudeWiring.swift` und `ServiceClient.swift` (beide nur im App-Ziel); Widget und Watch haben keinen Netzcode: Aussage belegt.
- Begründungspflichtige Schnittstellen nach Apples Liste: außer UserDefaults keine im Code. Belegt.

**Implementierer:**

### Runde 2
**Adversary:** Widerlegungsversuche.
- Schreibweise-Lücken der Symbolsuche: In der Praxis ohne Folgen (0 Treffer, siehe oben), aber die Suche kennt nur die Schlüsselform (`contentModificationDateKey`), nicht die Eigenschaft `contentModificationDate` (F003, LOW).
- Manifest-Gleichheit über plistlib: Bool gegen Zahl, Binär gegen XML korrekt unterschieden bzw. gleichgesetzt. Kein Befund.
- Das Manifest gelangt nur durch den synchronisierten Ordner ins Bündel; ob Xcode es wirklich ins Archiv legt, belegt allein AC-4. Offen.
- Wünsche: Der Datenschutztext sagt, Claude hinterlässt den Wunsch; die App sendet ihn nicht (`wish` kommt im App-Code nicht vor). Die Angabe Other User Content wird dennoch durch Notizen/Programme/Erinnerungen in der Abschrift getragen; kein Fehler, nur Begründung ungenau (F001, LOW).
- Der Vergleich in AC-5 läuft gegen den Entwurf unter `DOCS/artifacts/docs-335-datenschutztext/entwurf-de.md`, nicht gegen die veröffentlichte Seite oder die englische Fassung (F002, LOW). Die Seite wird erst mit AC-6 live verglichen.
- Zusätzlich offen und nicht bewertet: Watch-App im echten Archiv (Spec räumt selbst ein, vermutlich nicht enthalten).

**Implementierer:**

### Runde 3
**Adversary:** Nachbesserung 5f190622 und Belege geprüft.
- F001: Beleg in `DOCS/store/datenschutzangaben.md` berichtigt (Wünsche meldet Claude per `wish_report`, nicht die App; Absatz steht der Erklärung wegen in der Tabelle). Angabe Other User Content unverändert. Behoben.
- F003: SYMBOLE um `contentModificationDate`, `fileCreationDate`, `volumeAvailableCapacity`, `volumeAvailableCapacityForImportantUsage`, `volumeAvailableCapacityForOpportunisticUsage`, `volumeTotalCapacity` erweitert, dazu Gegenprobe mit Probedatei je Name. Nichts entfernt oder abgeschwächt (Diff nur Ergänzungen). `test-336-datenschutz-manifest.sh` selbst ausgeführt: 74 Prüfungen, 74 bestanden, 0 fehlgeschlagen. Behoben.
- AC-4: `git diff 2b1b3613 HEAD --stat` zeigt nur CLAUDE.md, `DOCS/store/datenschutzangaben.md`, `Tests/release/test-336-datenschutz-manifest.sh`; kein App-, Widget-, Watch- oder Projektinhalt. `upload-macbook.txt`: Stand 2b1b3613, Archiv Exit 0, Archivprüfung Exit 0, 3.2.1 (8), HHClaudeEnabled=true, beide Manifeste im Archiv und gleich dem Quellstand, Watch-App nein, Upload Exit 0 ("Upload succeeded"). Letzter Issue-Kommentar (2026-12-20 21:00 UTC) enthält denselben Beleg. Der Beleg ist ein Protokoll des Implementierers, nicht von mir wiederholbar (kein Upload erlaubt); in sich stimmig. PROVEN.
- AC-6: `DATENSCHUTZ_LIVE=1 Tests/release/test-335-datenschutztext.sh` selbst ausgeführt: 0 FAIL, beide Sprachen OK. Absatzüberschriften der Store-Vorlage stehen wörtlich auf https://www.henemm.com/privacy-policy/ (Anmeldung, Kennung dieser Installation, Angaben zu deiner Gesundheit, Deine Einheiten der letzten 90 Tage, Deine Serien, Die Abschrift, Lieferungen und Wünsche, Server-Protokolle: alle gefunden); englische Entsprechungen auf /privacy-policy-en/ vorhanden (Sign-in, Identifier of this installation, Information about your health, Your sessions, Your streaks, The transcript, Deliveries and wishes, Server logs, Your consent, Withdrawing your consent). F002 erledigt. PROVEN.
- Dateien im Arbeitsbaum: nichts geändert (nur untracked .claude-Hilfsdateien).

**Implementierer:**

## Befunde

- F001 (Status: BEHOBEN, Runde 3) severity LOW, category spec_violation (Begründung), description: `DOCS/store/datenschutzangaben.md` führt "Wünsche (Tabelle wishes)" als Beleg für Other User Content an; die App sendet keine Wünsche, sie kommen von Claude. evidence: kein "wish" in `Meditationstimer iOS/**/*.swift`; `ServiceClient.swift` hat keinen Wunsch-Endpunkt. remediation: Beleg streichen oder als "vom Dienst gespeichert, nicht von der App gesendet" kennzeichnen; die Angabe selbst bleibt richtig.
- F002 (Status: BEHOBEN, Runde 3) severity LOW, category edge_case, description: AC-5-Prüfung vergleicht mit dem Entwurf, nicht mit Live-Seite und englischem Text. evidence: `Tests/release/test-336-datenschutz-manifest.sh` Konstante ENTWURF. remediation: nach AC-6 einmal gegen die Live-Seite (DE und EN) prüfen.
- F003 (Status: BEHOBEN, Runde 3) severity LOW, category edge_case, description: SYMBOLE-Liste führt nur Schlüsselnamen, nicht Eigenschaften wie `contentModificationDate`, `volumeAvailableCapacity`. evidence: `Tests/release/test-336-datenschutz-manifest.sh` Abschnitt SYMBOLE. remediation: Namen ergänzen; im Code derzeit 0 Treffer, also kein akuter Mangel.

## Code-Belege
Code reference: Meditationstimer iOS/PrivacyInfo.xcprivacy:1
Code reference: Meditationstimer Watch App/PrivacyInfo.xcprivacy:1
Code reference: MeditationstimerWidget/PrivacyInfo.xcprivacy:1
Code reference: Scripts/pruefe-datenschutz-archiv.sh:23
Code reference: Scripts/testflight-upload.sh:38
Code reference: Tests/release/test-336-datenschutz-manifest.sh:1
Code reference: Tests/release/test-testflight-config.sh:12
Code reference: Meditationstimer.xcodeproj/project.pbxproj:1030
Code reference: DOCS/store/datenschutzangaben.md:12
Code reference: DOCS/specs/fast/feat-336-datenschutz-manifest.md:1
Code reference: DOCS/briefings/feat-336-datenschutz-manifest.md:1
Code reference: CLAUDE.md:1
Code reference: Meditationstimer iOS/Claude/ServiceClient.swift:41
Code reference: Meditationstimer iOS/Models/TranscriptBuilder.swift:96

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

AC-1 bis AC-6 belegt: 74/74 Prüfungen, Live-Prüfung ohne FAIL, Upload 3.2.1 (8) belegt und seither kein App-Inhalt geändert, Überschriften der Store-Vorlage live in DE und EN. F001 bis F003 (alle LOW) behoben, nichts abgeschwächt. Einschränkung: Der Uploadbeleg ist ein Protokoll, keine von mir wiederholte Handlung.

## Geprüfte Dateien

- sha256:2fc43e1ef1032919936afc5a2a3e210d85df009cf70577e4cf3260e1d1d60e6a  CLAUDE.md
- sha256:334afdb86989e0ff30c54157587842a50848c57c88760de290f8487ef1f54ee1  DOCS/briefings/feat-336-datenschutz-manifest.md
- sha256:fbcbf4dc94902fd2438cb038359b9cdfa5d3e6812abb4b3ed1541a1b9a3b844d  DOCS/specs/fast/feat-336-datenschutz-manifest.md
- sha256:5b222acd81955914c1e6d41741b655d2476dc635fd099b0fa0e754d30a02b6ba  DOCS/store/datenschutzangaben.md
- sha256:a331d51864743ebe4e00dd22360b4a538b6b3ac26a6b3eb54094e60a36959a12  Meditationstimer Watch App/PrivacyInfo.xcprivacy
- sha256:35fe30dc1e125291da56c31efee8f9d96b9410e918cbb8919004072b8b3fa58e  Meditationstimer iOS/Claude/ServiceClient.swift
- sha256:00c72a44f43c6c295c44e47db5a86ac6107fc51589549a08127289c6c36f393c  Meditationstimer iOS/Models/TranscriptBuilder.swift
- sha256:bb784536cd09e5a1526cb4b885066c0d8353ff0d1cd22902bafff499d1d23a70  Meditationstimer iOS/PrivacyInfo.xcprivacy
- sha256:7b3a647861e0146ee46efde537328b1323e4f2d5cafe945634400fcb3f158866  Meditationstimer.xcodeproj/project.pbxproj
- sha256:521eb6ef8430773e5c010e1838fe9dd8fa5d62b7b76d1cea8d7d8daadcb144e2  MeditationstimerWidget/PrivacyInfo.xcprivacy
- sha256:30c9e8cea4a50a46552f2a8522ee5d878ed49008a726dc5ed387ef3d46dbd546  Scripts/pruefe-datenschutz-archiv.sh
- sha256:5890d695531678d998b65d0a6ac875e6a465308dfed67a343352e1b4008d855e  Scripts/testflight-upload.sh
- sha256:9ce876e0e809e8758d60a3b0938e270e2a6d797e202f487664dd636580ad2788  Tests/release/test-336-datenschutz-manifest.sh
- sha256:364aae849aa47b51463467c884837077a46291e98d0fead62e65616cc2a6b751  Tests/release/test-testflight-config.sh

## Prüfbasis

- base: d157c90904fd0d97029de41f2efbb4214041d602
- blob:12135b756657c15f7f7fc1998e0fac294ea926ef  CLAUDE.md
- blob:6a8d35558a42cf58db4c0265887d874d57bcf065  DOCS/briefings/feat-336-datenschutz-manifest.md
- blob:237ff5b84d90965c1a197e2d7f96260f3f1c8057  DOCS/specs/fast/feat-336-datenschutz-manifest.md
- blob:dbf5d82aeabc6b4475b1e2383317db0155d03632  DOCS/store/datenschutzangaben.md
- blob:5704beda8f6061dddefc74c325dba37bc5fdce4f  Meditationstimer Watch App/PrivacyInfo.xcprivacy
- blob:f3dfe5869a10e954f8109a983be5a258e7f2845c  Meditationstimer iOS/Claude/ServiceClient.swift
- blob:1e2ee1550e0de04328b45ca3dc7fc9a369a37b01  Meditationstimer iOS/Models/TranscriptBuilder.swift
- blob:f314c03c4eb3169a6de5dcf9a93a527d6f09da6f  Meditationstimer iOS/PrivacyInfo.xcprivacy
- blob:08cacf3276865d6bea079cfc9f6deed6893bc33b  Meditationstimer.xcodeproj/project.pbxproj
- blob:e08a130bce319577ff33577af8aa04e4ff1b87c2  MeditationstimerWidget/PrivacyInfo.xcprivacy
- blob:6405a8135d302329661db1de3d2962929ece80d6  Scripts/pruefe-datenschutz-archiv.sh
- blob:b44ce363aa48169d8fa147d98bac268fb78ae2f6  Scripts/testflight-upload.sh
- blob:b69d81e4973ca273da88a5674e277da464e73d0e  Tests/release/test-336-datenschutz-manifest.sh
- blob:026d35cf71a375b4d86b475dc803ee300362f616  Tests/release/test-testflight-config.sh
- fp:0b1275718a18fee04a548d77cd15bfc4ef6c2c07ca9180809d252b9e83f510fe  CLAUDE.md
- fp:fc9ecb9ffe867dfbe95dc663f94334ab8177c2ef89c54fd0482d4a7843f543a8  DOCS/briefings/feat-336-datenschutz-manifest.md
- fp:5bd0b2ed62fa8cd54380e1812a4f9f27401ea14f9053021323e9748bbd54d85f  DOCS/specs/fast/feat-336-datenschutz-manifest.md
- fp:9c0736b60a06c867319ab913ce64154f2c21e5ff402957cc2a4dce3e13d83064  DOCS/store/datenschutzangaben.md
- fp:6149bed0845653dbd0af37b6ab24499c87886172a248f009d1a2722693a36ade  Meditationstimer Watch App/PrivacyInfo.xcprivacy
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Claude/ServiceClient.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Models/TranscriptBuilder.swift
- fp:59ab5892b7ec2bd7b53256fa5058a962a7442eb7e20966b1ad2df2e6b8f042b9  Meditationstimer iOS/PrivacyInfo.xcprivacy
- fp:751a6dca494a029ce1d6e2a216b4e35df8d2939569b908acf6d23cc1e87e18fa  Meditationstimer.xcodeproj/project.pbxproj
- fp:41150e20ca63200257054a074d7f08eeb220823bbd904b67d775440f7095b29c  MeditationstimerWidget/PrivacyInfo.xcprivacy
- fp:3c4fea56fdfa77fc2b7e03ea2d78d4f387c08a784553896a37464aeeebd83558  Scripts/pruefe-datenschutz-archiv.sh
- fp:0b40b800ab9902f1928b10308b5a970e44d470f1fb9a90383a244e70c55b9c7b  Scripts/testflight-upload.sh
- fp:d5c42766c8ea3bb834b48c59ad051f4164cfdbe08bfcab0fe905c4e2a89443ec  Tests/release/test-336-datenschutz-manifest.sh
- fp:438119e27e9b0b7c2eefe8a0a588e75e6b294c49dbe6584b5b1b4cbb256d253b  Tests/release/test-testflight-config.sh

## Geprüfte Dateien

- sha256:2fc43e1ef1032919936afc5a2a3e210d85df009cf70577e4cf3260e1d1d60e6a  CLAUDE.md
- sha256:334afdb86989e0ff30c54157587842a50848c57c88760de290f8487ef1f54ee1  DOCS/briefings/feat-336-datenschutz-manifest.md
- sha256:fbcbf4dc94902fd2438cb038359b9cdfa5d3e6812abb4b3ed1541a1b9a3b844d  DOCS/specs/fast/feat-336-datenschutz-manifest.md
- sha256:5b222acd81955914c1e6d41741b655d2476dc635fd099b0fa0e754d30a02b6ba  DOCS/store/datenschutzangaben.md
- sha256:a331d51864743ebe4e00dd22360b4a538b6b3ac26a6b3eb54094e60a36959a12  Meditationstimer Watch App/PrivacyInfo.xcprivacy
- sha256:35fe30dc1e125291da56c31efee8f9d96b9410e918cbb8919004072b8b3fa58e  Meditationstimer iOS/Claude/ServiceClient.swift
- sha256:00c72a44f43c6c295c44e47db5a86ac6107fc51589549a08127289c6c36f393c  Meditationstimer iOS/Models/TranscriptBuilder.swift
- sha256:bb784536cd09e5a1526cb4b885066c0d8353ff0d1cd22902bafff499d1d23a70  Meditationstimer iOS/PrivacyInfo.xcprivacy
- sha256:7b3a647861e0146ee46efde537328b1323e4f2d5cafe945634400fcb3f158866  Meditationstimer.xcodeproj/project.pbxproj
- sha256:521eb6ef8430773e5c010e1838fe9dd8fa5d62b7b76d1cea8d7d8daadcb144e2  MeditationstimerWidget/PrivacyInfo.xcprivacy
- sha256:30c9e8cea4a50a46552f2a8522ee5d878ed49008a726dc5ed387ef3d46dbd546  Scripts/pruefe-datenschutz-archiv.sh
- sha256:5890d695531678d998b65d0a6ac875e6a465308dfed67a343352e1b4008d855e  Scripts/testflight-upload.sh
- sha256:9ce876e0e809e8758d60a3b0938e270e2a6d797e202f487664dd636580ad2788  Tests/release/test-336-datenschutz-manifest.sh
- sha256:364aae849aa47b51463467c884837077a46291e98d0fead62e65616cc2a6b751  Tests/release/test-testflight-config.sh

## Prüfbasis

- base: d157c90904fd0d97029de41f2efbb4214041d602
- blob:12135b756657c15f7f7fc1998e0fac294ea926ef  CLAUDE.md
- blob:6a8d35558a42cf58db4c0265887d874d57bcf065  DOCS/briefings/feat-336-datenschutz-manifest.md
- blob:237ff5b84d90965c1a197e2d7f96260f3f1c8057  DOCS/specs/fast/feat-336-datenschutz-manifest.md
- blob:dbf5d82aeabc6b4475b1e2383317db0155d03632  DOCS/store/datenschutzangaben.md
- blob:5704beda8f6061dddefc74c325dba37bc5fdce4f  Meditationstimer Watch App/PrivacyInfo.xcprivacy
- blob:f3dfe5869a10e954f8109a983be5a258e7f2845c  Meditationstimer iOS/Claude/ServiceClient.swift
- blob:1e2ee1550e0de04328b45ca3dc7fc9a369a37b01  Meditationstimer iOS/Models/TranscriptBuilder.swift
- blob:f314c03c4eb3169a6de5dcf9a93a527d6f09da6f  Meditationstimer iOS/PrivacyInfo.xcprivacy
- blob:08cacf3276865d6bea079cfc9f6deed6893bc33b  Meditationstimer.xcodeproj/project.pbxproj
- blob:e08a130bce319577ff33577af8aa04e4ff1b87c2  MeditationstimerWidget/PrivacyInfo.xcprivacy
- blob:6405a8135d302329661db1de3d2962929ece80d6  Scripts/pruefe-datenschutz-archiv.sh
- blob:b44ce363aa48169d8fa147d98bac268fb78ae2f6  Scripts/testflight-upload.sh
- blob:b69d81e4973ca273da88a5674e277da464e73d0e  Tests/release/test-336-datenschutz-manifest.sh
- blob:026d35cf71a375b4d86b475dc803ee300362f616  Tests/release/test-testflight-config.sh
- fp:0b1275718a18fee04a548d77cd15bfc4ef6c2c07ca9180809d252b9e83f510fe  CLAUDE.md
- fp:fc9ecb9ffe867dfbe95dc663f94334ab8177c2ef89c54fd0482d4a7843f543a8  DOCS/briefings/feat-336-datenschutz-manifest.md
- fp:5bd0b2ed62fa8cd54380e1812a4f9f27401ea14f9053021323e9748bbd54d85f  DOCS/specs/fast/feat-336-datenschutz-manifest.md
- fp:9c0736b60a06c867319ab913ce64154f2c21e5ff402957cc2a4dce3e13d83064  DOCS/store/datenschutzangaben.md
- fp:6149bed0845653dbd0af37b6ab24499c87886172a248f009d1a2722693a36ade  Meditationstimer Watch App/PrivacyInfo.xcprivacy
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Claude/ServiceClient.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Models/TranscriptBuilder.swift
- fp:59ab5892b7ec2bd7b53256fa5058a962a7442eb7e20966b1ad2df2e6b8f042b9  Meditationstimer iOS/PrivacyInfo.xcprivacy
- fp:751a6dca494a029ce1d6e2a216b4e35df8d2939569b908acf6d23cc1e87e18fa  Meditationstimer.xcodeproj/project.pbxproj
- fp:41150e20ca63200257054a074d7f08eeb220823bbd904b67d775440f7095b29c  MeditationstimerWidget/PrivacyInfo.xcprivacy
- fp:3c4fea56fdfa77fc2b7e03ea2d78d4f387c08a784553896a37464aeeebd83558  Scripts/pruefe-datenschutz-archiv.sh
- fp:0b40b800ab9902f1928b10308b5a970e44d470f1fb9a90383a244e70c55b9c7b  Scripts/testflight-upload.sh
- fp:d5c42766c8ea3bb834b48c59ad051f4164cfdbe08bfcab0fe905c4e2a89443ec  Tests/release/test-336-datenschutz-manifest.sh
- fp:438119e27e9b0b7c2eefe8a0a588e75e6b294c49dbe6584b5b1b4cbb256d253b  Tests/release/test-testflight-config.sh
