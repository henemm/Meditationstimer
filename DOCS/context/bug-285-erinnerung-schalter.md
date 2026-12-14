# Context: bug-285-erinnerung-schalter

## Request Summary
Issue #285 (Fund der Kettenprobe #262/S13): Nach frischer Installation ist der Hauptschalter
„Enable Smart Reminders" gesperrt, bis alle Rechte da sind; nach dem Mitteilungsrecht fragt die App aber
erst, wenn der Schalter umgelegt wird. Henne-Ei: Neuinstallierte kämen nie zu Erinnerungen.
Fertig, wenn: UI-Test auf frischem Simulator legt den Schalter um, die Rechtefrage erscheint, danach ist
eine Erinnerung angemeldet. Erster Schritt laut Issue: auf frischem Simulator ohne `uitest-notifications-diag`
nachstellen; bestätigt es sich nicht → schließen.

## Bereich (Ziel vor Ticket)
Bereich Gewohnheiten/Erinnerungen, Baustein „Erinnerung" (Epic #160 nicht betroffen, Ticket außerhalb).
Kein Umbau, sondern Fehlerbehebung eines bestehenden Ablaufs.

## Related Files
| File | Relevance |
|------|-----------|
| `Meditationstimer iOS/SmartRemindersView.swift:57-66` | Toggle `.disabled(!allPermissionsGranted)`; `onChange` → `requestNotificationPermissions()` erst nach Umlegen |
| `Meditationstimer iOS/SmartRemindersView.swift:259-288` | `checkAllPermissions()`: Mitteilungen `.authorized` UND Hintergrundaktualisierung `.available` UND HealthKit Mindfulness `.sharingAuthorized`; schaltet Schalter bei fehlenden Rechten zwangsweise aus |
| `Meditationstimer iOS/SmartRemindersView.swift:291-303` | `requestNotificationPermissions()`: Mitteilungsrecht + HealthKit anfragen, dann neu prüfen — einzige Stelle in der App, die das Mitteilungsrecht holt (Release) |
| `Meditationstimer iOS/SmartRemindersView.swift:130` | Liste nur sichtbar bei Schalter an UND allen Rechten (oder `uitest-reminders-list`) |
| `Meditationstimer iOS/SmartReminderEngine.swift:241-244` | R13: Claude-Erinnerungen werden nur geplant, wenn `smartRemindersEnabled` an ist → ohne Schalter keine Claude-Erinnerung |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift:118-124` | DEBUG `uitest-notifications-diag` holt das Mitteilungsrecht beim Start — verdeckt den Fehler in allen bisherigen Proben |
| `Services/BackgroundNotifier.swift:29-38` | Würde beim Start fragen, hat aber keinen Aufrufer (toter Code) |
| `Services/NotificationHelper.swift:14-20` | Wrapper um `requestAuthorization` |
| `Services/HealthKitManager.swift:86` | HealthKit-Anfrage (wird auch von Meditation/Workout/Kalender geholt) |
| `Meditationstimer iOS/SettingsSheet.swift:196`, `Tracker/TrackerEditorSheet.swift:181` | Einstiege in die Erinnerungsansicht |

## Existing Patterns
- UI-Tests umgehen die Rechte bisher per `uitest-reminders-list` (setzt Schalter an, Liste trotz Sperre) bzw.
  `uitest-notifications-diag` (holt Recht beim Start, Diagnose-Element `reminder.diag.pending`).
- `Scripts/uitest-neuer-simulator.sh` = frischer Simulator je Durchlauf (nur dort echte Erstabfragen).
- `HealthSheetHelper.swift` bedient Health-Blätter; System-Alert für Mitteilungen über Springboard
  (Muster „OK/Nicht erlauben/Don't Allow" in mehreren Tests).

## Dependencies
- Upstream: UNUserNotificationCenter (Status `.notDetermined` → nur `requestAuthorization` zeigt die Frage),
  UIApplication.backgroundRefreshStatus, HealthKit-Status.
- Downstream: Planung aller Claude-Erinnerungen (R13) hängt am Schalter; eigene Erinnerungen nicht.

## Historie
Sperre `.disabled(!allPermissionsGranted)` stammt aus der ersten Fassung (Okt. 2025, a5f05c82/55a9d6f3);
das Mitteilungsrecht wurde nie anderswo geholt (BackgroundNotifier ohne Aufrufer). Wahrscheinlich nie
funktioniert, nur verdeckt (Entwicklergeräte hatten das Recht längst).

## Risiken
- Logik „alle drei Rechte nötig" ist streng: Hintergrundaktualisierung und HealthKit-Lesen kann der Nutzer
  nicht per Frage geben, nur Mitteilungen (`notDetermined`). Fix muss mindestens das Holen des
  Mitteilungsrechts bei `notDetermined` ermöglichen.
- HealthKit-Status `sharingAuthorized` prüft Schreibrecht, nicht Lesen — Nebenbefund, nicht Teil des Tickets.
- Zwangsausschalten in `checkAllPermissions()` könnte nach der Anfrage sofort wieder ausschalten, wenn
  Hintergrund/Health fehlen.
- Nachstellen braucht frischen Simulator (Mitteilungs-Erstabfrage).

## Analysis

### Nachgestellt (2026-12-14, frischer Simulator `issue285-frisch`, Wegwerf-Kopie)
Wegwerf-UI-Test ohne `uitest-notifications-diag`/`uitest-reminders-list`, Start mit `enable-testing uitest-reset-store`,
Health-Startblatt abgelehnt: Schalter `isEnabled=false`, Wert 0; Antippen → keine Systemfrage (`notificationAlert=false`).
Rechteliste: Mitteilungen ✕, Hintergrund ✓, HealthKit ✕. Bild: `DOCS/artifacts/bug-285-erinnerung-schalter/heute-frisch.png`.
„Einstellungen öffnen“ hilft bei `notDetermined` nicht (iOS zeigt den Mitteilungs-Eintrag erst nach einer Anfrage).

### Root Cause
`SmartRemindersView.swift:58` `.disabled(!allPermissionsGranted)` sperrt den Schalter; die einzige Anfrage des
Mitteilungsrechts in der Release-App ist `requestNotificationPermissions()` (:291) im `onChange` des Schalters (:60) →
unerreichbar. Andere Wege geprüft und tot: `BackgroundNotifier.start()` ohne Aufrufer, `NotificationHelper` in
`ContentView.swift:47` nie aufgerufen, Watch fragt nur auf der Uhr, Claude-Lieferungen fragen nicht, kein Onboarding.
Verstärkend: `checkAllPermissions()` (:259-289) schaltet bei JEDEM fehlenden der drei Rechte zwangsweise aus (:284),
auch direkt nach einer Zusage zu Mitteilungen, wenn Health abgelehnt ist. `requestNotificationPermissions()` fragt
Mitteilungen und Health in einem `do` – Ablehnung der Mitteilungen überspringt Health und die Neuprüfung.

### Fakten zur Engine
`SmartReminderEngine.scheduleNotifications()` (:442) plant rein lokal, ohne Health-/Hintergrund-Prüfung; R13 (:241)
hängt nur am Schalter. Ohne Health entfällt nur die Absage bei „heute erledigt“, die Erinnerung selbst kommt.
Health-Prüfung `.sharingAuthorized` ist das Schreibrecht (Beschriftung „Read“ irreführend; Leserecht verrät iOS nicht).

### Varianten
| | A: Schalter frei, nur Mitteilungen Pflicht | B: Sperre bleibt + Knopf „Mitteilungen erlauben“ | C: Frage beim App-Start |
|---|---|---|---|
| Behebt #285 | ja, auch bei abgelehntem Health | nur wenn Health erteilt | nein (Health sperrt weiter) |
| Risiko | gering | mittel | mittel, Frage ohne Anlass |
| Scope | 1 App-Datei, ~30 Zeilen + xcstrings | 1 Datei ~20 Zeilen | 1–2 Dateien ~10 Zeilen |
Empfehlung A: `.disabled` weg; Einschalten fragt bei `notDetermined`; Zwangsausschalten nur bei `.denied`;
`.authorized`/`.provisional`/`.ephemeral` = erteilt; Health/Hintergrund nur Hinweis (neuer Banner-Text); Anfrage
entkoppeln (Mitteilungen, Health getrennt per `try?`), danach immer Neuprüfung und `scheduleNotifications()`.
Alternative B kippt keine ADR; ADR-Bezug: keiner (außerhalb Epic #160).

### Entwurf
`DOCS/artifacts/bug-285-erinnerung-schalter/entwurf.html` (+ `entwurf-hell.png`, `entwurf-dunkel.png`).
Neue Texte (A): Titel „Hinweise zu Berechtigungen“ / “Permission notes”; Unterzeile „Erinnerungen brauchen nur
Mitteilungen. Mit Health und Hintergrundaktualisierung entfallen sie, wenn du schon geübt hast.“

### Test (fertig, wenn)
Neuer UI-Test auf frischem Simulator (`Scripts/uitest-neuer-simulator.sh`), ohne Umgehungs-Startargumente:
Schalter `isEnabled`, Antippen → Systemfrage → Erlauben → Schalter bleibt an; danach Claude-Erinnerung über
`uitest-claude-apply` geliefert und in `reminder.diag.pending` angemeldet. Bestehende UI-Tests mit
`uitest-reminders-list` bleiben gültig.

### PO-Entscheidung (2026-12-14)
Variante A gewählt (AskUserQuestion). B und C verworfen. Texte siehe Issue-Kommentar.
