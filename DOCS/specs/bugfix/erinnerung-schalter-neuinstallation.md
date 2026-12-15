---
entity_id: bug-285-erinnerung-schalter
type: bugfix
created: 2026-12-14
updated: 2026-12-14
status: draft
workflow: bug-285-erinnerung-schalter
---

# Fix 285: Erinnerungs-Schalter nach Neuinstallation nicht erreichbar (#285)

## Approval

- [ ] Approved

## Purpose

Nach einer frischen Installation lässt sich der Hauptschalter „Smart Reminders“ nicht einschalten, weil er auf alle
Rechte wartet, das Mitteilungsrecht aber erst beim Umlegen des Schalters erfragt wird. Neuinstallierte Nutzer kommen
so nie zu Erinnerungen, und Erinnerungen von Claude (R13) werden nie geplant. Nach dem Fix reicht das
Mitteilungsrecht; der Schalter ist frei und holt es selbst.

## Source

| Feld | Wert |
|------|------|
| Entity | `bug-285-erinnerung-schalter` |
| Spec-Datei | `DOCS/specs/bugfix/erinnerung-schalter-neuinstallation.md` |
| Kontext und Analyse | `DOCS/context/bug-285-erinnerung-schalter.md` |
| Entwurf | `DOCS/artifacts/bug-285-erinnerung-schalter/entwurf.html` (PO-Entscheidung 2026-12-14: Variante A) |
| Ticket | #285 (Fund der Kettenprobe #262/S13) |
| Bereich | Gewohnheiten/Erinnerungen, außerhalb Epic #160; ein Bugfix, „Von Claude lieferbar“ nicht relevant (Claude-Erinnerungen werden aber erst dadurch nach Neuinstallation wirksam) |

## Problem

Nachgestellt am 2026-12-14 auf frischem Simulator ohne `uitest-notifications-diag` und ohne `uitest-reminders-list`:
Schalter `isEnabled=false`, Wert 0; Antippen zeigt keine Systemfrage. Rechteliste: Mitteilungen fehlt, Hintergrund
ok, Health fehlt. Der Knopf „Einstellungen öffnen“ hilft bei Status `notDetermined` nicht (iOS legt den
Mitteilungs-Eintrag erst nach einer Anfrage an). Bisherige UI-Proben verdeckten den Fehler, weil
`uitest-notifications-diag` (`Meditationstimer_iOSApp.swift:120-124`) das Recht beim Start holt.

## Root Cause

- `SmartRemindersView.swift:58` `.disabled(!allPermissionsGranted)` sperrt den Schalter, bis alle drei Rechte
  (Mitteilungen, Hintergrundaktualisierung, Health) da sind.
- Die einzige Anfrage des Mitteilungsrechts in der Release-App ist `requestNotificationPermissions()` (:291), ausgelöst
  im `onChange` des Schalters (:60-63). Gesperrter Schalter, also nie erreichbar (Henne-Ei). Andere Wege sind tot:
  `BackgroundNotifier.start()` ohne Aufrufer, `NotificationHelper` nie aufgerufen.
- Verstärkend: `checkAllPermissions()` (:259-289) schaltet bei jedem fehlenden der drei Rechte zwangsweise aus (:284),
  auch direkt nach einer Zusage zu Mitteilungen, wenn Health fehlt. `requestNotificationPermissions()` fragt
  Mitteilungen und Health in einem `do`-Block (:294-297); Ablehnung der Mitteilungen überspringt Health und die
  Neuprüfung (:299).
- Fakt zur Engine: `SmartReminderEngine.scheduleNotifications()` (:442) plant lokal ohne Health-/Hintergrund-Prüfung;
  R13 (:241-243) hängt nur am Schalter. Mitteilungen reichen also fachlich.

## Lösung (Variante A)

Alle Änderungen in `SmartRemindersView.swift`:

1. `.disabled(!allPermissionsGranted)` (:58) entfällt; der Schalter ist immer bedienbar.
2. Reine Bewertung des Mitteilungsstatus als kleine, prüfbare Funktion (z. B. `NotificationAccess.evaluate(_ status:)`
   mit Ergebnis `granted` / `askable` / `denied`):
   - `.authorized`, `.provisional`, `.ephemeral` → erteilt
   - `.notDetermined` → fragen
   - `.denied` → verweigert
3. Einschalten (`onChange`, :60): bei `askable` die Systemfrage Mitteilungen auslösen. Danach immer `checkAllPermissions()`
   und `SmartReminderEngine.shared.scheduleNotifications()` (auch bei Ablehnung).
4. `requestNotificationPermissions()` (:291) entkoppelt: Mitteilungen und Health getrennt, je mit `try?`; eine
   Ablehnung überspringt weder die andere Anfrage noch die Neuprüfung. Die Reihenfolge steckt in einer kleinen reinen
   Ablauf-Funktion mit übergebenen Schritten (z. B. `NotificationAccess.requestAll(notifications:health:recheck:reschedule:)`,
   Schritte als `async throws`-Closures), damit AC-8 per Unit-Test belegbar ist; die View reicht die echten Aufrufe hinein.
5. `checkAllPermissions()`: `allPermissionsGranted` heißt nur noch „Mitteilungen erteilt“ (für Liste und Hinweis); Health
   und Hintergrundaktualisierung werden weiter ermittelt, sind aber nur Hinweis. Zwangsausschalten (:284) nur bei
   Mitteilungen `denied`.
6. Der Schalter bekommt die Kennung `reminders.enableToggle` (bisher ohne Kennung).
7. Reminders-Liste (:130) sichtbar, wenn Schalter an und Mitteilungen erteilt (oder `listUnlockedForUITest`).
8. Banner (:71-127): bleibt als Hinweis sichtbar, solange ein Recht fehlt, neuer Titel und neue Unterzeile (siehe
   Nebenwirkungen); die Rechtezeilen bleiben, der Knopf „Einstellungen öffnen“ bleibt.

## Affected Files

- `Meditationstimer iOS/SmartRemindersView.swift` (MODIFY, ca. 30-50 Zeilen)
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY, zwei neue Schlüssel)
- Falls die reine Bewertung in eine eigene Datei kommt: `Meditationstimer iOS/Models/NotificationAccess.swift` (NEW,
  klein); sonst in `SmartRemindersView.swift`
- `LeanHealthTimerUITests/` (NEW, eine Testklasse, siehe Tests) und `LeanHealthTimerTests/` (NEW, kleiner Unit-Test);
  Testcode zählt nicht gegen die Grenze

## Acceptance Criteria

- **AC-1:** Given frisch installierte App ohne Mitteilungsrecht (Status `notDetermined`) und ohne Health-Recht, When die
  Erinnerungsansicht geöffnet wird, Then ist der Schalter „Smart Reminders“ bedienbar (`isEnabled == true`) und steht auf aus.
- **AC-2:** Given AC-1, When der Schalter angetippt wird, Then erscheint die Systemfrage für Mitteilungen; nach „Erlauben“
  bleibt der Schalter an (Wert 1), obwohl Health und Hintergrundaktualisierung nicht erteilt sind.
- **AC-3:** Given der Schalter ist an und Mitteilungen sind erlaubt, When die Ansicht neu geprüft wird (Neuöffnen,
  Rückkehr in den Vordergrund), Then bleibt der Schalter an und die Liste „Reminders“ ist sichtbar, auch bei abgelehntem Health.
- **AC-4:** Given Mitteilungen `notDetermined` und der Schalter wird eingeschaltet, When der Nutzer in der Systemfrage
  „Nicht erlauben“ wählt, Then geht der Schalter wieder aus (Wert 0) und die Neuprüfung läuft trotzdem.
- **AC-5:** Given Mitteilungen sind systemweit abgelehnt (`.denied`) und der Schalter war an, When die Rechte geprüft werden,
  Then wird der Schalter ausgeschaltet; bei erteilt (`.authorized`, `.provisional`, `.ephemeral`) wird nie ausgeschaltet.
- **AC-6:** Given Mitteilungen erlaubt und Health abgelehnt, When die Ansicht erscheint, Then bleibt der Schalter an und
  der Hinweis-Banner mit dem neuen Titel „Hinweise zu Berechtigungen“ ist sichtbar (kein Sperrtext „Missing Permissions“).
- **AC-7:** Given Schalter an und Mitteilungen erlaubt, When eine Claude-Erinnerung (R13, `uitest-claude-apply`, Beispiel
  aus `Contracts/deliveries/`) geliefert ist, Then ist sie beim System angemeldet und in `reminder.diag.pending` sichtbar.
- **AC-8:** Given Mitteilungen werden in der Systemfrage abgelehnt, When die Anfragen laufen, Then wird die Health-Anfrage
  trotzdem gestellt bzw. nicht übersprungen und die Neuprüfung sowie `scheduleNotifications()` laufen genau wie bei Zusage
  (Anfragen entkoppelt, je `try?`).
- **AC-9:** Given die reine Bewertung des Mitteilungsstatus, When sie mit `.notDetermined`, `.denied`, `.authorized`,
  `.provisional`, `.ephemeral` aufgerufen wird, Then liefert sie `askable`, `denied`, `granted`, `granted`, `granted`.
- **AC-10:** Given die bestehenden UI-Tests mit `uitest-reminders-list` und `uitest-notifications-diag`, When sie nach
  dem Fix laufen, Then bleiben sie grün und unverändert gültig.
- **AC-11 (Nachtrag 2026-12-15, Befund F006 der unabhängigen Prüfung):** Given der Schalter ist gespeichert an, aber das
  Mitteilungsrecht ist `notDetermined` (z. B. Einstellungen aus einer Sicherung auf einem neuen iPhone), When die
  Erinnerungsansicht geöffnet wird, Then stellt sie die Systemfrage für Mitteilungen selbst (gleicher Ablauf wie beim
  Einschalten); nach „Erlauben“ bleibt der Schalter an und die Liste „Reminders“ ist sichtbar. Beim bloßen Neuprüfen
  (Rückkehr in den Vordergrund) wird nicht gefragt, und bei `notDetermined` wird nie zwangsweise ausgeschaltet.

## Test Plan

TDD: alle neuen Tests zuerst rot, dann grün. UI-Tests suchen nie über festen Text; Knöpfe und Schalter über
Kennungen (Schalter: neu `reminders.enableToggle`, der Schalter hat bisher keine Kennung; Diagnose `reminder.diag.pending`; Liste `reminders.list`-Kennungen wie im Bestand). Texte (Banner,
Systemfrage) nur über `UITestCatalog.text(<Schlüssel>, …)`.

### Unit (LeanHealthTimerTests)

- [ ] `NotificationAccessTests`: Tabelle aus AC-9 (fünf Status); `.denied` erzwingt Ausschalten, `askable` löst
      Anfrage aus, `granted` nie Ausschalten (AC-5).
- [ ] `NotificationAccessRequestAllTests` (AC-8): Mitteilungs-Schritt wirft bzw. liefert `false` → Health-Schritt,
      Neuprüfung und Neuplanung werden trotzdem je genau einmal aufgerufen; Health-Schritt wirft → Neuprüfung und
      Neuplanung laufen trotzdem; Zusage → alle vier Schritte in der Reihenfolge Mitteilungen, Health, Neuprüfung, Neuplanung.

### UI (LeanHealthTimerUITests, neue Klasse z. B. `ErinnerungSchalterNeuinstallationUITests`)

Lauf auf frischem Simulator über `Scripts/uitest-neuer-simulator.sh Klasse/Methode` (nur dort echte Erstabfragen);
Startargumente `enable-testing uitest-reset-store`, ohne `uitest-notifications-diag` und ohne `uitest-reminders-list`;
Health-Startblatt über `HealthSheetHelper`.

- [ ] `testSchalterFreiUndFrageErscheint` (AC-1, AC-2): Schalter `isEnabled`, Antippen, Systemfrage über Springboard
      („Erlauben“, auch englisch), Schalter bleibt an.
- [ ] `testAblehnenSchaltetAus` (AC-4): „Nicht erlauben“, Schalter Wert 0.
- [ ] `testHealthAbgelehntSchalterBleibtAnMitHinweis` (AC-3, AC-6): Health-Startblatt abgelehnt, Mitteilungen erlaubt,
      Schalter bleibt an, Banner-Titel entspricht `UITestCatalog.text("Permission notes"-Schlüssel)`.
- [ ] `testClaudeErinnerungAngemeldetNachNeuinstallation` (AC-7), Testdesign: `uitest-notifications-diag` holt das
      Recht beim Start (`Meditationstimer_iOSApp.swift:120-124`) und verdeckte den Fehler; im selben Start darf es also
      nicht gesetzt sein. Ablauf: (1) Start mit `enable-testing uitest-reset-store uitest-claude-apply`
      (Beispiellieferung `reminder` aus `Contracts/deliveries/`, `UITEST_CLAUDE_DELIVERY`); (2) Schalter anschalten,
      Systemfrage „Erlauben“; (3) App beenden und neu starten OHNE `uitest-reset-store` (UserDefaults und das
      Systemrecht bleiben), jetzt mit `uitest-notifications-diag` (die Anfrage liefert ohne neue Frage `true` und plant
      neu); (4) `reminder.diag.pending` enthält die Kennung der Lieferung. Der Neustart ist nur das Mittel, die
      Diagnose zu zeigen; die Rechtefrage selbst kam in Schritt 2 aus dem Fix.
- [ ] `testGespeichertAnOhneRechtFragtBeimOeffnen` (AC-11): Start mit `-smartRemindersEnabled YES` (stellt „gespeichert an“
      nach), Seite öffnen, kein Tipp auf den Schalter: Systemfrage erscheint von selbst, nach „Erlauben“ Schalter Wert 1
      und Liste sichtbar. Vor der Änderung rot (`test-red-ac11.txt`).
- [ ] Bestehende Klassen mit `uitest-reminders-list` und `uitest-notifications-diag` laufen unverändert (AC-10),
      mindestens die Erinnerungs-Klassen über `Scripts/mit-sperren.sh ./Scripts/run-uitests.sh Klasse/`.

Jeder Lauf gilt nur mit `Executed N tests`, N >= 1. Danach die App im Simulator als Nutzer durchspielen (Neustand).

## Definition of Done

- Build grün, alle neuen und bestehenden Unit-Tests grün (`Executed N tests`, N >= 1).
- Neue UI-Tests zuerst rot (vor dem Fix), dann grün auf frischem Simulator über `Scripts/uitest-neuer-simulator.sh`;
  bestehende Erinnerungs-UI-Klassen grün (AC-10).
- Ablauf im Simulator als Nutzer durchgespielt (Neuinstallation → Schalter → Frage → Erlauben → Schalter bleibt an),
  Beleg im Workflow-Artefakt.
- Neue Texte DE/EN in `Localizable.xcstrings` übersetzt; Spec, Kontext und Issue #285 aktualisiert; Adversary VERIFIED.

## Nebenwirkungen

- AppStorage: Schlüssel `smartRemindersEnabled` unverändert; keine neuen Schlüssel.
- Info.plist: keine Änderung, keine neuen Berechtigungen; keine neuen Abhängigkeiten.
- Audio-Dateien: keine.
- Neue sichtbare Texte (`Localizable.xcstrings`, DE und EN, `state: translated`, `extractionState: manual`):
  - Banner-Titel: „Hinweise zu Berechtigungen“ / "Permission notes" (ersetzt „Missing Permissions“)
  - Unterzeile: „Erinnerungen brauchen nur Mitteilungen. Mit Health und Hintergrundaktualisierung entfallen sie,
    wenn du schon geübt hast.“ / "Reminders only need notifications. With Health and Background Refresh, they are
    skipped once you have already practiced." (ersetzt „Smart Reminders require all of the following permissions:“)
  - Fußzeile (:123) darf unverändert bleiben; wird ein Text dort geändert, kommt er hier mit DE/EN dazu.
- Schalter ohne Sperre: Einschalten bei fehlendem Health heißt, die Absage „heute schon erledigt“ entfällt nicht
  per Health-Prüfung; nur diese Absage fehlt, die Erinnerung selbst kommt.
- Verhalten: Erinnerungen von Claude (R13) werden nach Neuinstallation erstmals geplant, sobald der Schalter an ist.

## Scope-Grenzen

- Höchstens 4 bis 5 App-Dateien, ±250 Zeilen App-Code; erwartet SmartRemindersView.swift, Localizable.xcstrings und
  evtl. eine kleine reine Hilfsdatei.
- Nicht Teil dieses Tickets: Nebenbefund HealthKit-Prüfung `.sharingAuthorized` (Schreib- statt Leserecht,
  Beschriftung „Read“); kein Umbau der Health-Anfrage; kein Frage-beim-Start der App (Variante C; AC-11 fragt nur beim Öffnen der Erinnerungsseite und nur bei gespeichert eingeschaltetem Schalter) und keine Sperre mit
  Knopf (Variante B, beide vom PO verworfen); keine Änderung an `SmartReminderEngine`, `BackgroundNotifier`
  (toter Code bleibt, kein Drive-by), `NotificationHelper`, Meditation/Workout/Kalender.
- Keine neue Anlege- oder Bearbeiten-Oberfläche.

## Changelog

- 2026-12-14: Initial spec created (PO-Entscheidung Variante A, Issue #285)
- 2026-12-15: AC-11 ergänzt (Schalter gespeichert an, Mitteilungsrecht noch nie erfragt); vorher nicht geregelter Randfall. PO-Entscheidung 2026-12-15: „Beim Öffnen fragen“
