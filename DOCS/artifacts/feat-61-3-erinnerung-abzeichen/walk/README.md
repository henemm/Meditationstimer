# AC-13 Durchlauf (#61, Runde 61-3), Simulator iPhone 17 Pro, iOS 27.2

Stand: 2026-12-01. Wegwerf-Kopie des Commits bf2ac71 (git archive), Walk-UI-Test `Walk613UITests` nur in der Kopie, nichts im Worktree-Code geaendert.

## Ablauf (je Lauf)
1. Start mit Lieferung (Programm, Atemuebung, Erinnerung mit Ziel) und Disk-Store.
   Startargumente: `enable-testing uitest-disk-store uitest-reset-store uitest-reminders-list uitest-claude-apply -AppleLanguages (de) -AppleLocale de_DE`, Env `UITEST_CLAUDE_DELIVERY`.
2. Einstellungen, Smart Reminders, neue eigene Erinnerung, Aktivitaet Workout, Ziel = geliefertes Programm, Speichern.
3. App beenden, Neustart mit `uitest-disk-store uitest-reminders-list uitest-reminder-tap`, `UITEST_REMINDER_TARGET={"type":"workout","id":"<programId>"}`: Tab Workout, Programm mit blauem Rahmen (`reminder.highlight.<id>`).
4. Erneuter Neustart ohne Tipp: gespeicherte Erinnerung oeffnen, Ziel steht noch im Editor.

## Ergebnis
- Hell: `Executed 1 test, with 0 failures`, TEST SUCCEEDED (`hell-0` bis `hell-4`).
- Dunkel: `Executed 1 test, with 0 failures`, TEST SUCCEEDED (`dunkel-0` bis `dunkel-4`).

## Hinweis Dunkelmodus
Dunkel wurde in der Wegwerf-Kopie per `.preferredColorScheme(.dark)` an der Wurzel-View (Meditationstimer_iOSApp.swift) erzwungen, weil `simctl ui appearance`, `XCUIDevice.appearance` und `-AppleInterfaceStyle Dark` unter xcodebuild wirkungslos blieben. Repo-Code unveraendert.

## Hinweise zu den Bildern
- `*-1-editor-ziel`: Tastatur verdeckt den unteren Teil, das Ziel steht lesbar in der Zeile "Beim Antippen oeffnen"; voll sichtbar in `*-4-editor-nach-neustart`.
- Auf der Programmzeile steht "von Claude": Altbestand, wird in #149 entfernt, nicht Teil von 61-3.
