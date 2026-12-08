# Kontext: S12 Schnitt 4 – Erinnerung hält die Systemgrenze von 64 ein (#246)

Issue #246 · Epic #160 · Nachbesserung zu #243, #238, #178 · Abhängigkeit #243 geschlossen.

## Problem

`SmartReminderEngine.expandedRequests` (`Meditationstimer iOS/SmartReminderEngine.swift:506-526`) begrenzt nur die
Leiterstufen (K = clamp(⌊(60 − R)/n⌋, 1, 52)). Woche 1 (`plannedRequests`, je Erinnerung und Wochentag eine Anfrage)
wird nie gekürzt: Sechs tägliche Claude-Erinnerungen plus vier eigene tägliche ergeben 70 Anfragen, mit zehn eigenen 112.
Das 6er-Limit gilt nur für Claude (`Models/ClaudeApply.swift:342-347`, `REMINDER_LIMIT`), eigene Erinnerungen sind
unbegrenzt. `testKFormula` (R = 59, n = 7) erwartet selbst 66 Anfragen. Prüfernotiz F002 aus #243 nennt genau das.

## Betroffene Stellen (nur Erinnerung)

| Datei | Rolle |
|---|---|
| `Meditationstimer iOS/SmartReminderEngine.swift` | `scheduleNotifications` (Z. 376-412), `expandedRequests` (Z. 506-526), `plannedRequests`, `identifiersToRemove` |
| `Meditationstimer iOS/SmartRemindersView.swift` | DEBUG-Diagnose `reminder.diag.pending` (liest echte angemeldete Anfragen) |
| `LeanHealthTimerTests/ReminderLeiterTests.swift` | `testKFormula` (Altgrenze 66), `testSixClaudePlusOwnDailyAllDoneStaysWithinBudget` |
| `LeanHealthTimerUITests/ReminderLieferungUITests.swift` | `testSixDailyClaudeRemindersStayWithinBudget` (echte Planung, Diagnose) |
| `DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md` | Z. 66, 118, 170 („wird nie überschritten“, Altgrenze) |
| `DOCS/vertrag/lieferformat.md` | Z. 184-185 (Leiter, Budget, Altgrenze, Grenze 6) |
| `DOCS/artifacts/s10c-erinnerung-dauerhaft/adversary-dialog.md` | F001 (Sommerzeit 02:00-03:00), F002 (R > 60) |

## Weitere Mitteilungen der iPhone-App

- `NotificationHelper.schedulePhaseEndNotification` wird in der iPhone-App nicht aufgerufen (nur Watch, `Meditationstimer Watch App/ContentView.swift:146/152`); `ContentView` (iOS) hält nur die Instanz.
- `BackgroundNotifier.schedule` hat keinen Aufrufer.
- Die Begründung der Reserve 4 („Phasenende während einer Sitzung“) in Spec #243 und Vertrag stimmt damit nicht mit dem Code überein (AC-2).

## Echter Weg für „heute erledigt“ (D4)

- Claude-Erinnerungen mit Ziel: Tagebuch-Sitzung (`uitest-seed-session` mit `UITEST_SEED_ITEM`) → `isDoneToday`.
- Eigene Erinnerungen ohne Ziel: Typ-Abgleich `cancelMatchingReminders` nach Health-Schreiben (`Services/HealthKitManager.swift:167` Achtsamkeit, `:227` Workout) → Storno → Einmal-Anfrage über `stopped`.
- Eigene Erinnerungen entstehen nur über den Editor der Erinnerungsliste (kein Startargument zum Anlegen).

## Ähnliche Lösungen

- #243 Leiter als eigene reine Schicht nach `plannedRequests` (gleiches Muster für eine Kürzung nach Vorrang).
- Diagnose-Zeilen `next=<ISO>` liefern die nächste Auslösung je Anfrage; Grundlage für „nähere vor fernerer“.

## Risiken

- Kürzen ändert erwartete Zahlen bestehender Tests (`testKFormula` Altgrenze 66 → höchstens 60).
- Gekürzte Anfragen müssen beim nächsten Neuplanen entfernt werden (`identifiersToRemove` deckt das ab).
- Verhalten von iOS selbst bei > 64 erst in S14 (#241) am Gerät.
- Geteilter Simulator: Sperren `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` vor jedem Lauf.

## Analysis

### Ziel vor Ticket (ADR 0002)

- Bereich: übergreifend, Baustein „Erinnerung“ des Rahmens (dient Meditation, Workout und Gewohnheiten).
- Was die App schon kann: je Erinnerung und Wochentag planen, heute erledigt → Folgewoche, Leiter bis 52 Wochen (#238, #243).
- Echter Unterschied: Die Gesamtzahl der an iOS übergebenen Anfragen ist heute nicht begrenzt (Woche 1 nie gekürzt). Das ist kein Einzelfall, sondern eine fehlende Eigenschaft des Bausteins: Mitteilungen gehen bei vielen eigenen Erinnerungen still verloren.
- Von Claude lieferbar: ja (Lieferprobe: Paar „sechs täglich“ aus dem Vertrag, plus eigene Erinnerungen über den Editor); keine neue Angabe im Lieferformat, nur korrigierte Grenzangaben.

### Recherche iOS (Quellen)

- Apple-Ingenieur im Entwicklerforum: 64 gleichzeitig anstehende Anfragen je App, kein Weg darum herum (developer.apple.com/forums/thread/811171).
- Welche Anfragen iOS bei Überschreitung behält, ist widersprüchlich belegt („die nächsten 64“ vs. „die zuletzt angelegten“, thread/765490; Flutter-Bericht: gar keine). Folgerung: Die App darf sich nicht auf iOS verlassen und muss selbst kappen, nächste Auslösung zuerst.
- Wiederholende Anfrage zählt als eine, gleich wie oft sie auslöst.

### Root Cause

`SmartReminderEngine.expandedRequests` (Z. 508-526) begrenzt nur die Leiter (Woche 2..K). Woche 1 aus `plannedRequests` (je Erinnerung × Wochentag) geht ungekürzt an iOS: 16 tägliche Erinnerungen = 112 Anfragen; bei R + n > 60 klemmt K auf 1, und die Summe überschreitet 64 (F002 aus #243).

### Ansatz (Empfehlung)

Neue reine Schicht nach `expandedRequests`: **Kappung auf 60 nach fester Vorrangregel „nähere Auslösung zuerst“** (wiederholend: nächste Auslösung ab jetzt; einmalig/Leiter: `oneShotDate`; Gleichstand: wiederholend vor einmalig, dann bisherige Reihenfolge). Da wiederholende Anfragen immer innerhalb von sieben Tagen auslösen und Einmal-Anfragen frühestens nach sieben, ergibt diese eine Regel automatisch „wiederholend vor Leiter, nähere vor fernerer“ (AC-1). `scheduleNotifications` übergibt nur das Ergebnis; `identifiersToRemove` entfernt Gekapptes beim nächsten Planen (bestehend). Leiterformel K bleibt unverändert (keine Verschiebung der Stufenverteilung, bestehende Tests der Leiter bleiben gültig); die Kappung greift nur, wenn Woche 1 selbst schon über 60 liegt.

Budget 60 bleibt als Sicherheitsabstand zur Systemgrenze; die Begründung „Phasenende“ wird in Spec #243 und Vertrag gestrichen, weil die iPhone-App sonst keine Mitteilungen plant (`NotificationHelper.schedulePhaseEndNotification` nur Watch, `BackgroundNotifier` ohne Aufrufer).

Alternativen:
- B: Grenze 64 statt 60 (kein Abstand). Kippt, wenn S14 (#241) am Gerät zeigt, dass iOS exakt 64 zuverlässig hält; heute kein Gewinn, aber Risiko bei künftigen Mitteilungen.
- C: Tägliche, nicht erledigte Erinnerungen als eine tägliche Anfrage statt sieben (spart bis 6 je Erinnerung). Ändert das Kennungsschema aus #238 (ADR-relevant: Kennung je Wochentag) und alle Diagnose-Tests; deutlich größer. Als Folgeoptimierung denkbar, nicht nötig für AC-1.
- D: Grenze für eigene Erinnerungen im Editor: verletzt „keine neue Oberfläche, kein Hinweis“.

### Testweg (D4)

- Unit (rot zuerst): sechs Claude- + vier bzw. zehn eigene tägliche, alle heute erledigt → Kappung ≤ 60, Vorrang geprüft (alle wiederholenden vor jeder Leiterstufe, Auslösungen der behaltenen ≤ jeder gekappten); `testKFormula` Fall R=59: Ergebnis 60 statt 66.
- UI (echte Planung über `reminder.diag.pending`): Paar „sechs täglich“ geliefert, eigene Erinnerungen über den Editor angelegt (Voreinstellung alle Wochentage), Claude-Erinnerungen per `UITEST_SEED_ITEM` erledigt, eigene Achtsamkeit per `uitest-seed-session` (Health-Schreiben → `cancelMatchingReminders`) erledigt; Diagnose zählt ≤ 60. Dafür fehlen Kennungen am Hinzufügen-Knopf und an den Textfeldern des Editors (D9: keine Suche über festen Text) → `reminder.add`, `reminder.editor.title`, `reminder.editor.message`.

### Betroffene Dateien

| Datei | Änderung |
|---|---|
| `Meditationstimer iOS/SmartReminderEngine.swift` | MODIFY: neue reine Funktion Kappung, Aufruf in `scheduleNotifications` (~30 Zeilen) |
| `Meditationstimer iOS/SmartRemindersView.swift` | MODIFY: drei Kennungen (~3 Zeilen) |
| `LeanHealthTimerTests/ReminderLeiterTests.swift` | MODIFY: neue Kappungstests, `testKFormula` Altgrenze |
| `LeanHealthTimerUITests/ReminderLieferungUITests.swift` | MODIFY: UI-Test sechs + vier/zehn eigene |
| `DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md`, `DOCS/vertrag/lieferformat.md` | Grenzen und Aussage „endet nach der letzten Stufe“ (AC-2) |

App-Code geschätzt ~35 Zeilen, weit unter 250.

### Prüfernotizen #243

- F001 (Sommerzeit 02:00-03:00): begründete Erledigung — die Ortszeit existiert an diesem einen Tag nicht; iOS selbst verschiebt auch wiederholende Auslösungen dorthin; nur eine Stufe betroffen. Im Abschlusskommentar so vermerkt.
- F002 (R > 60): wird mit diesem Schritt behoben.

### Risiko

Niedrig bis mittel: Logik rein und klein; Risiko liegt im UI-Test (Anlegen über Editor, Health-Freigabe, geteilter Simulator → Sperren je Lauf).

### Strategische Bewertung (Plan, Sonnet) — bestätigt Variante A

| | A Kappung 60 | B Kappung 64 | C täglich = 1 + Kappung | D Grenze im Editor |
|---|---|---|---|---|
| App-Code | 30–45 Z. | 30–45 Z. | 120–180 Z. | 60+ Z. + Oberfläche |
| Garantie ≤ 64 | ja | ja (0 Puffer) | nur mit Kappung | nein (Altbestand) |
| Risiko | niedrig | niedrig–mittel | hoch (Kennungsschema #238) | verletzt Rahmen |

- K bleibt; reine Kappung allein (Leiter bis 52, dann abschneiden) hieße bis 52 × n Zwischenobjekte und mehr Teständerungen.
- Sortierschlüssel (Datum, wiederholend 0 / einmalig 1, Ursprungsindex); `lastScheduledRequests` und `planned` für `identifiersToRemove` aus dem gekappten Ergebnis.
- Diagnose zeigt bei eigenen Erinnerungen `-` statt itemId; Zählen über alle Zeilen.
- Folge für AC-2: Wird bei vielen Erinnerungen eine Einmal-Anfrage gekappt, fehlt die Erinnerung jenes Wochentags bis zum nächsten Öffnen der App; Spec #243 und Vertrag sagen das ausdrücklich.
