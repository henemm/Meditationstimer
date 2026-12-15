# Adversary Dialog — bug-285-erinnerung-schalter
Spec: DOCS/specs/bugfix/erinnerung-schalter-neuinstallation.md
Datum: 2026-12-15 19:19

## Checkliste
- [x] **AC-1:** Given frisch installierte App ohne Mitteilungsrecht (Status `notDetermined`) und ohne Health-Recht, When die Erinnerungsansicht geöffnet wird, Then ist der Schalter „Smart Reminders“ bedienbar (`isEnabled == true`) und steht auf aus.
- [x] **AC-2:** Given AC-1, When der Schalter angetippt wird, Then erscheint die Systemfrage für Mitteilungen; nach „Erlauben“ bleibt der Schalter an (Wert 1), obwohl Health und Hintergrundaktualisierung nicht erteilt sind.
- [x] **AC-3:** Given der Schalter ist an und Mitteilungen sind erlaubt, When die Ansicht neu geprüft wird (Neuöffnen, Rückkehr in den Vordergrund), Then bleibt der Schalter an und die Liste „Reminders“ ist sichtbar, auch bei abgelehntem Health.
- [x] **AC-4:** Given Mitteilungen `notDetermined` und der Schalter wird eingeschaltet, When der Nutzer in der Systemfrage „Nicht erlauben“ wählt, Then geht der Schalter wieder aus (Wert 0) und die Neuprüfung läuft trotzdem.
- [x] **AC-5:** Given Mitteilungen sind systemweit abgelehnt (`.denied`) und der Schalter war an, When die Rechte geprüft werden, Then wird der Schalter ausgeschaltet; bei erteilt (`.authorized`, `.provisional`, `.ephemeral`) wird nie ausgeschaltet.
- [x] **AC-6:** Given Mitteilungen erlaubt und Health abgelehnt, When die Ansicht erscheint, Then bleibt der Schalter an und der Hinweis-Banner mit dem neuen Titel „Hinweise zu Berechtigungen“ ist sichtbar (kein Sperrtext „Missing Permissions“).
- [x] **AC-7:** Given Schalter an und Mitteilungen erlaubt, When eine Claude-Erinnerung (R13, `uitest-claude-apply`, Beispiel aus `Contracts/deliveries/`) geliefert ist, Then ist sie beim System angemeldet und in `reminder.diag.pending` sichtbar.
- [x] **AC-8:** Given Mitteilungen werden in der Systemfrage abgelehnt, When die Anfragen laufen, Then wird die Health-Anfrage trotzdem gestellt bzw. nicht übersprungen und die Neuprüfung sowie `scheduleNotifications()` laufen genau wie bei Zusage (Anfragen entkoppelt, je `try?`).
- [x] **AC-9:** Given die reine Bewertung des Mitteilungsstatus, When sie mit `.notDetermined`, `.denied`, `.authorized`, `.provisional`, `.ephemeral` aufgerufen wird, Then liefert sie `askable`, `denied`, `granted`, `granted`, `granted`.
- [x] **AC-10:** Given die bestehenden UI-Tests mit `uitest-reminders-list` und `uitest-notifications-diag`, When sie nach dem Fix laufen, Then bleiben sie grün und unverändert gültig.
- [x] **AC-11:** Given Schalter gespeichert an, Mitteilungsrecht `notDetermined` (z. B. Sicherung auf neuem iPhone), When die Erinnerungsansicht geöffnet wird, Then stellt sie die Systemfrage selbst; nach „Erlauben“ bleibt der Schalter an und die Liste „Reminders“ ist sichtbar.

## Dialog

### Runde 1
**Adversary:** Diff gelesen (SmartRemindersView, NotificationAccess, Localizable.xcstrings, beide Testdateien) und green-targeted.txt/green-verlauf.txt gegengeprueft. Pruefung je AC auf Scheinbeweise.
Code reference: Meditationstimer iOS/SmartRemindersView.swift:58 (`.disabled` entfernt, Kennung `reminders.enableToggle`), :72 (Banner nur Hinweis), :131 (Liste an Mitteilungen gebunden), :295 (Ausschalten nur bei `.denied`), :303 (`requestAll` mit echten Schritten); Stand 644315fd.
Code reference: Meditationstimer iOS/Models/NotificationAccess.swift:13 (evaluate: notDetermined->askable, denied->denied, Rest->granted), :24 (requestAll: je `try?`, feste Reihenfolge).
Code reference: Meditationstimer iOS/Localizable.xcstrings:410 (Schluessel "Permission notes" und Unterzeile, DE und EN, translated, manual).
- AC-1/AC-2: Test testSchalterFreiUndFrageErscheint prueft isEnabled, Wert "0", Alert mit genau 2 Knoepfen, danach Wert "1" bei abgelehntem Health. Traegt die Aussage; Fehlschlaege in green-verlauf (Zeile 40) belegen, dass der Test vor dem Fix wirklich rot war.
- AC-3: Test oeffnet die Seite neu und sucht die Listenueberschrift "Reminders" ueber UITestCatalog. Luecke: Rueckkehr in den Vordergrund (scenePhase :181) wird nirgends getestet, nur Neuoeffnen.
- AC-4: Test erwartet Wert "0" und isEnabled. Luecke: "Neuprüfung läuft trotzdem" ist per UI nur indirekt belegt (Schalter geht aus, kann nur die Neuprüfung tun) und per Unit mit Fake-Schritten.
- AC-5: Unit-Tests test_nurDeniedErzwingtAusschalten / test_nurNotDeterminedFragt sind tautologisch (vergleichen evaluate() mit dem Status selbst); die View-Verdrahtung (:289 `access == .denied`) pruefen nur der UI-Test AC-4 (denied -> aus). "Erteilt -> nie aus" ist per UI nur indirekt (AC-2/AC-3 bleiben an), `.provisional`/`.ephemeral` nur in der Tabelle.
- AC-6: Banner-Titel ueber Katalog, Screenshot adversary-screenshot.png zeigt "Hinweise zu Berechtigungen", Schalter an, Health rot. Kein Sperrtext. Alte Schluessel "Missing Permissions" bleiben ungenutzt im Katalog (kosmetisch).
- AC-7: Beweis ist nur ueber Neustart mit `uitest-notifications-diag` (von der Spec so vorgesehen); Schritt 3 meldet die Anfrage neu und plant neu, also belegt der Test nicht allein die Planung zur Schaltzeit. Zusatzargument `uitest-reminders-list` im Neustart (Spec nannte nur diag) schaltet nur die Ausschalt-Sperre :289 und Liste frei; der Wert "1" kommt aus UserDefaults von Schritt 2.
- AC-8: Unit-Tests mit Fake-Schritten (5 Faelle) tragen die Reihenfolge. UI: `dismissHealthSheetIfAny()` nach der Antwort ohne Assertion, dass das Blatt erscheint; die echte Verdrahtung (:307 health-Closure) ist nicht per Test belegt.
- AC-9: test_evaluate_tabelle deckt alle fuenf Status; Implementierung :13 entspricht.
- AC-10: ReminderListUITests (5) und ReminderLieferungUITests (25) gruen im Endstand; die Dateien sind seit dem RED-Commit unveraendert (git diff leer). Nicht gelaufen: KarteLoeschenErinnerungUITests, LoeschenRueckfrageUITests, Kettenprobe (nutzen dieselben Startargumente), spec fordert nur "mindestens die Erinnerungs-Klassen".
**Implementierer (aus den Unterlagen):** Beleg green-targeted.txt Zeilen 1-71; Anpassungen der UI-Tests (inneren Schalter antippen, Zeile statt Zahnrad) fuegen nur Pruefungen hinzu oder korrigieren Bedienwege, kein Assert wurde entfernt (git diff 0e47fdb7..HEAD).

### Runde 2
**Adversary:** Angriff auf die Antworten.
- Nebenlaeufigkeit: schnelles An/Aus/An startet mehrere `requestAll`-Tasks (:300); zweite `requestAuthorization` wird vom System eingereiht, Health-Blatt koennte doppelt erscheinen. Kein Test, aber kein Datenverlust: refresh setzt den Schalter nur bei `.denied` aus. Ausschalten waehrend offener Frage: Ergebnis "erlauben" laesst den Schalter aus (korrekt). LOW.
- Reihenfolge: Neupruefung kommt erst nach der Health-Anfrage. Bei Ablehnung der Mitteilungen bleibt der Schalter sichtbar an, bis das Health-Blatt beantwortet ist. Beleg: green-verlauf.txt Zeile 107 (AC-4 zunaechst rot, erst gruen nach `dismissHealthSheetIfAny()` im Test). Das folgt der Spec (Reihenfolge Mitteilungen, Health, Neupruefung), der Test umgeht es aber; die Liste bleibt dabei verborgen (:131 verlangt erteilt). LOW, Geschmack/Beleg.
- Altbestand: gespeichertes `smartRemindersEnabled == true` bei `notDetermined` wird nicht mehr ausgeschaltet und nirgends erfragt (nur Einschalten fragt). Im echten Betrieb unwahrscheinlich: die alte App erzwang aus bei fehlendem Recht, und eine Neuinstallation leert UserDefaults. Bei `.denied` schaltet refresh aus (:289). Nebenwirkung auf R13: SmartReminderEngine.swift:243 plant bei an auch ohne Health; das ist laut Spec gewollt.
- Rueckkehr in den Vordergrund: :181 ruft die Neupruefung; Wechsel in die iOS-Einstellungen mit Entziehen -> `.denied` -> aus (:289); Wieder-Erlauben schaltet nicht selbst an, nur Liste/Haken. Nicht getestet, Code folgt Spec.
- Uebersetzungen: DE und EN fuer beide neuen Schluessel vorhanden, sourceLanguage en, Schluessel = englischer Text; Screenshot DE korrekt. Fusszeile bleibt unveraendert (Spec erlaubt). Das Wurzel-`Localizable.xcstrings` (anderes Ziel) unberuehrt, View liegt nur im iOS-Ziel.
- Andere Nutzer der Werte: `allPermissionsGranted` kommt nur in SmartRemindersView vor (grep ueber alle Swift-Dateien); Textverweise nur in Docs. `UITestCatalog` liest den iOS-Katalog.
- Abgeschwaechte Tests: Diff der UITests fuegt Listenpruefung (AC-3) hinzu und aendert nur Bedienwege; Unit-Tests unveraendert seit RED. Keine Abschwaechung gefunden. AC-7-Neustart nutzt `uitest-reminders-list` zusaetzlich (siehe Runde 1), nicht abschwaechend.
**Implementierer:** keine Gegenbelege noetig; Befunde sind Beleglücken, kein Spec-Verstoss.

### Runde 3
**Adversary:** Neue Belege geprueft (App-Code laut git diff 9bc284d2 unveraendert; geaendert nur die UI-Testdatei, rein additiv, 20 Zeilen).
Code reference: LeanHealthTimerUITests/ErinnerungSchalterNeuinstallationUITests.swift:157 (neuer Block: Home, Warten auf Hintergrund, activate, Schalter "1", 5 s lang nicht "0", Listenkopf sichtbar).
- F001 geschlossen: Der Test erzwingt echten Wechsel Hintergrund -> Vordergrund (Zustandspruefung), also feuert scenePhase `.active` (SmartRemindersView.swift:181), und prueft Wert, 5 s Stabilitaet und Liste. Lauf 19:27 in green-nachtrag.txt: 1 Test, 0 Fehler. Nur additiv, nichts abgeschwaecht. Restvorbehalt: Health bleibt dabei im selben Zustand; ein Entziehen des Mitteilungsrechts in den iOS-Einstellungen ist weiterhin ungetestet (kein AC verlangt es per UI).
- F005 teilweise geschlossen: KarteLoeschenErinnerungUITests (1 Test) und LoeschenRueckfrageUITests (9 Tests) gruen in green-nachtrag.txt. KettenprobeErinnerungenUITests nicht belegt, bleibt offen (LOW).
- F002 / AC-8: health-frage-nach-ablehnung.png (4 Einzelbilder, alle 13:36): Banner zeigt Mitteilungen rot, danach das echte System-Blatt "Health-Zugriff" fuer die App. Das belegt das Verhalten gegen den echten Code (Health-Anfrage nach abgelehnter Mitteilungsfrage), allerdings aus einem Video eines frueheren Laufs (Zeitstempel 13:33/13:36, laut Koordinator gleicher App-Code), nicht aus einer Assertion. Verhalten: geschlossen. Test-Assertion fehlt weiterhin (`dismissHealthSheetIfAny()` ohne Pruefung, nur Rest-LOW). Die NotificationAccessTests-Tautologie fuer AC-5 (:44) bleibt unveraendert, ist aber durch den UI-Test AC-4 gedeckt: geschlossen.
- F003 offen, bewusst Spec-konform (Neustart-Weg).
- F004 geteilt:
  - Schnelles Umschalten, ungenutzte Altschluessel: offen, LOW.
  - "Gespeichert an, aber notDetermined" jetzt neu bewertet, siehe F006.
- F006 MEDIUM, edge_case, Spec-Luecke (kein Verstoss gegen den Wortlaut eines AC, aber gegen die Purpose): Wiederherstellung auf ein neues iPhone aus dem Backup stellt App-Einstellungen (UserDefaults, damit `smartRemindersEnabled == true`) wieder her, nicht aber Mitteilungs- und Health-Rechte (beide zuruecksetzt, Status `notDetermined`). Code reference: Meditationstimer iOS/SmartRemindersView.swift:289 schaltet nur bei `.denied` aus, `.askable` wird nicht behandelt; die einzige Anfrage haengt am Wechsel des Schalters auf an (:60-63 -> :300). Folge: Schalter steht an, Liste bleibt verborgen (:131 verlangt erteilt), Banner mit "Einstellungen oeffnen" hilft bei `notDetermined` nicht (so die Spec selbst, Abschnitt Problem), die Engine plant lokal ohne Recht (Meldungen kommen nicht). Der Nutzer muss von selbst aus- und wieder einschalten; nichts weist darauf hin. Das ist genau die Henne-Ei-Lage der Purpose ("kommen so nie zu Erinnerungen"), nur in einer neuen Variante, und eine Verschlechterung gegenueber dem Altverhalten, das bei fehlendem Recht ausschaltete (konsistenter Zustand). Kein AC deckt den Fall ab (AC-5 nur `.denied`, AC-2 nur Einschalten); es ist daher ein nicht geregelter Randfall, kein Verstoss gegen einen AC-Satz. Test: keiner. Ich kann das nicht beschoenigen: wer die Purpose liest, erwartet, dass dieser Nutzer zu Erinnerungen kommt. Abhilfe (mit Vorsicht): bei Erscheinen und Vordergrund, wenn Schalter an und `.askable`, die Anfrage `requestNotificationPermissions()` anstossen oder den Schalter ausschalten; Ausschalten in refresh waere gefaehrlich, weil refresh waehrend der offenen Systemfrage (scenePhase inaktiv/aktiv) laeuft und den Schalter aus AC-2 sonst sofort wieder ausschaltet. Entscheidung PO/Tech Lead: als Randfall mit Ticket akzeptieren oder jetzt fixen und Test (UI-Start mit `-smartRemindersEnabled YES` auf frischem Simulator) ergaenzen.
**Implementierer:** (Koordinator) Belege nachgeliefert; F006 zur Bewertung.

### Runde 4
**Adversary:** Neue Stelle angegriffen (git diff 9bc284d2 644315fd, 11 Zeilen App-Code).
Code reference: Meditationstimer iOS/SmartRemindersView.swift:179 (onAppear: `wasOn` vor der Prüfung, bei `wasOn && smartRemindersEnabled && access == .askable` wird `requestNotificationPermissions()` gerufen, :183).
Code reference: Meditationstimer iOS/Models/NotificationAccess.swift:14 (evaluate unveraendert, `.askable` Ausloeser), :23 (requestAll unveraendert).
Code reference: Meditationstimer iOS/Localizable.xcstrings:410 (Permission notes, DE/EN translated; nach Merge von main weiter vorhanden, JSON gueltig, 847 Schluessel).
- AC-11 belegt: testGespeichertAnOhneRechtFragtBeimOeffnen (UI-Test :124) tippt bewusst nicht auf den Schalter, erwartet die Systemfrage, Wert "1" und Listenkopf. RED vor der Änderung (test-red-ac11.txt: "Systemfrage ... erscheint nicht"), grün auf 644315fd (green-targeted.txt Zeile 16-19). Der Test unterscheidet also wirklich. Grenze (vom Koordinator benannt): `-smartRemindersEnabled YES` überlagert UserDefaults; das ist für "gespeichert an" ein gültiger Stellvertreter für das Verhalten der View, belegt aber nicht den echten Backup-Weg und nicht "Nicht erlauben" auf diesem Weg. Der Ablehnen-Weg läuft durch denselben `requestAll`-Code wie AC-4 (:303), dort per UI belegt; per eigenem Test auf diesem Weg: nicht belegt (LOW).
- Doppelfrage: `wasOn` ist nur bei vorab gespeichert an gesetzt; Umschalten von aus auf an fragt allein über onChange (:60), nicht zusätzlich über onAppear. Schaltet der Nutzer während der laufenden Prüfung aus, verhindert `smartRemindersEnabled` im Bedingungstest die Frage (:183). Rest: erneutes onAppear, solange die Systemfrage noch offen ist (Status bleibt `notDetermined`), startet ein zweites `requestNotificationPermissions()`; das System reiht ein, die Health-Anfrage könnte doppelt anstehen. Nicht getestet, kein Datenschaden, LOW.
- Mehrfaches onAppear / Editor-Blatt: das Editor-Blatt (.sheet) löst onAppear der darunterliegenden Seite nicht erneut aus; die Seite hat keine tiefere Navigation. Erneutes Öffnen nach Erlauben: Status erteilt, keine Frage (testHealthAbgelehnt... öffnet neu, grün). Nach "Nicht erlauben": Status `.denied`, Schalter aus, keine Wiederholung. Keine Schleife: die Frage kommt pro Erscheinen höchstens einmal, auch wenn die Anfrage keinen Dialog zeigt.
- scenePhase: erster `.active`-Wechsel ruft nur `checkAllPermissions` (frägt nicht); Rückkehr aus der Systemfrage sieht bereits erteilt/verweigert. Kein Doppelweg.
- UI-Tests mit freigeschalteter Liste: `wasOn` enthält `!listUnlockedForUITest` (:180), daher keine neue Systemfrage in allen Klassen mit `uitest-reminders-list`. Klassen ohne dieses Argument, aber mit gespeichert-an (KarteLoeschen, LoeschenRueckfrage) nutzen `uitest-notifications-diag` (Recht beim Start geholt) und liefen grün.
- Fünf neue Beleglaeufe auf 644315fd (green-targeted.txt): Unit 8/8, alle fünf UI-Methoden, ReminderList, KarteLoeschen, LoeschenRueckfrage, ReminderLieferung, Kettenprobe 5/5 (0 übersprungen). Damit sind F001 (Vordergrund, auch in testHealthAbgelehnt...), F005 insgesamt geschlossen.
- F006 geschlossen: Code und Test tragen es. Spec-Satz "kein Frage-beim-Start (Variante C)" (Scope-Grenzen, Spec Zeile 185) bleibt stehen; AC-11 fragt beim Öffnen der Seite, nicht beim App-Start, und nur bei gespeichert an, kein Widerspruch, aber der Satz sollte zur Klarheit angepasst werden (LOW, Doku).
- Merge von main (#287): geändert von main her sind SmartReminder.swift (nur Kartenbedingungstext `target == .card`), weitere Katalogschluessel (u. a. "there is no entry for that day yet", DE und EN vorhanden), ReminderListUITests (ein neuer Test), Atem-/Kette-UITests, ReminderKartenTextTests. `git diff 644315fd HEAD` für SmartRemindersView.swift und NotificationAccess.swift ist leer, die #285-Schluessel sind erhalten. Keine Überschneidung, kein Konflikt gefunden. NICHT belegt: Tests auf dem zusammengeführten Stand liefen noch nicht (green-targeted.txt ist auf 644315fd); der Koordinator muss Unit und ReminderListUITests dort abwarten.
**Implementierer:** (Koordinator) AC-11, Test, Komplettlauf nachgeliefert.

## Befunde (Stand Runde 4)
Spec-Verstoesse gegen einen AC-Wortlaut: keine.
- F001 geschlossen. F002 geschlossen (Rest-LOW: keine Assertion auf das Health-Blatt). F005 geschlossen (Kettenprobe 5/5).
- F006 geschlossen (AC-11 mit Code und rot/grün-Test). Rest LOW: Ablehnen auf dem AC-11-Weg nicht eigens getestet; mögliche zweite Anfrage bei erneutem onAppear während offener Frage.
- F003 offen, LOW (AC-7 belegt Planung über Neustart mit Diagnose, spec-konform).
- F004 offen, LOW (schnelles Umschalten ungetestet; ungenutzte alte Katalogschluessel "Missing Permissions" und Unterzeile).
- F007 offen, LOW, Doku: Spec-Scope-Satz zu Variante C neben AC-11 abstimmen.
- F008 offen, Beleglücke: Tests auf dem zusammengeführten Stand fehlen (nicht als belegt gewertet).

## Herkunft der Vorbedingungen
- Mitteilungsstatus `notDetermined`: entsteht bei frischer Installation und ebenso nach Wiederherstellung auf ein neues Geraet (Rechte werden nicht mit zurueckgespielt); Release-Weg der Anfrage ist nur der Schalter (SmartRemindersView.swift:60-63 -> :300). Test: testSchalterFreiUndFrageErscheint (frisch); Wiederherstellung mit gespeichertem "an": testGespeichertAnOhneRechtFragtBeimOeffnen (AC-11, Stellvertreter per Startargument).
- Mitteilungsstatus `denied`: Nutzer tippt "Nicht erlauben" oder entzieht das Recht in den iOS-Einstellungen; Pruefung bei onAppear/Vordergrund (:177-185). Test: testAblehnenSchaltetAus; Entziehen: keiner.
- Health nicht erteilt: Health-Startblatt abgelehnt oder Health-Anfrage nach der Mitteilungsfrage abgelehnt. Test: testHealthAbgelehntSchalterBleibtAnMitHinweis.
- `smartRemindersEnabled == true`: schreibt der Schalter (AppStorage) und ein Backup-Restore; Test per Startargument `-smartRemindersEnabled YES` nur in Altklassen mit gesetztem Recht oder Listenfreigabe.

## Verdict
**VERIFIED**
Begruendung: AC-1 bis AC-11 belegt auf 644315fd (Unit 8/8, alle UI-Methoden, Altklassen inkl. Kettenprobe 5/5). Vorbehalt: Lauf auf dem zusammengeführten Stand (Merge von main, #287) steht aus; geprüft wurde nur per Diff, dass es keine Überschneidung gibt. Vor dem Merge diesen Lauf abwarten. Offene Reste nur LOW (F003, F004, F007, F008).

## Geprüfte Dateien

- sha256:87b42d6e6e264e3d090414976fbaef90777f828d7128f4545acfc5c42a3ba9a4  LeanHealthTimerUITests/ErinnerungSchalterNeuinstallationUITests.swift
- sha256:e067104ab74763da189755224e9fbf5aeba5e87fc714d1d90788521c8599f359  Meditationstimer iOS/Localizable.xcstrings
- sha256:93a9a72352914d4194d7bb9ddf3a97a89fc2a0fe081ccdd0bd93f0bfaac5cb13  Meditationstimer iOS/Models/NotificationAccess.swift
- sha256:37189535551d9a94c4789711b330ca75c8465a7cc4a7936bb06fed77d287c229  Meditationstimer iOS/SmartRemindersView.swift

## Prüfbasis

- base: 0c97341b99564fd69e0e79ebeaa0052839a3f0f9
- blob:8dccf916faff692a6233ff3dc97f9b694e2bd383  LeanHealthTimerUITests/ErinnerungSchalterNeuinstallationUITests.swift
- blob:42a366bdefd87fbf479e436de2b9da0fbdd995ec  Meditationstimer iOS/Localizable.xcstrings
- blob:1e27e8e71e1215b69e2edf1a10bde77fc72d92e6  Meditationstimer iOS/Models/NotificationAccess.swift
- blob:287001f0ab85e225d50bb77a83d51214d218635f  Meditationstimer iOS/SmartRemindersView.swift
- fp:0f7a33ebf93ab870ea8f181673a6d4c91e46613720b6f2be275ac87a48ef2931  LeanHealthTimerUITests/ErinnerungSchalterNeuinstallationUITests.swift
- fp:46b8fdfe8b153a7b48e54aa4b723a1394b684da01641d64b2ab0724b8bfb6c01  Meditationstimer iOS/Localizable.xcstrings
- fp:9ccd18d0d753a7b16d1676d3c55c90b9f4c813a236ec25dc5fb6afeec41170be  Meditationstimer iOS/Models/NotificationAccess.swift
- fp:5528af4328e16f51df3c3cb1094c6cd403f475fe3ca7267e057f8533582333e2  Meditationstimer iOS/SmartRemindersView.swift
