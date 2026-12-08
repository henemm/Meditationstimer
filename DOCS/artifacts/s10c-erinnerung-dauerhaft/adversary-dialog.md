# Adversary Dialog — s10c-erinnerung-dauerhaft
Spec: DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md
Datum: 2026-12-08 02:16

## Checkliste
- [x] **AC-1 (Leiter, Lieferprobe):** Ist die Erinnerung an einem Wochentag erledigt oder storniert und die Auslösung heute noch bevorstehend, sind die Wochen 1 bis K desselben Wochentags als Einmal-Anfragen geplant (Mo/Mi/Fr, Mo erledigt: Montage in 1, 2, 3 und 8 Wochen). Nachweis rein und am echten Speicher über die Diagnose.
- [x] **AC-2 (Heute entfällt):** Die Mitteilung von heute wird nicht geplant; die Tests aus #238 bleiben grün.
- [x] **AC-3 (Budget):** Bei sechs Claude-Erinnerungen plus eigenen täglichen, alle erledigt, bleibt die Planung bei höchstens 60 Anfragen (höchstens 64 mit Reserve).
- [x] **AC-4 (Zeit stabil, keine Doppelten):** Je Erinnerung und Tag keine doppelte Anfrage, auch über mehrere Wochen, Zeitumstellung (März/Oktober Europe/Berlin) und Jahreswechsel; die Ortszeit bleibt gleich.
- [x] **AC-5 (Ändern, Zurücknehmen, Löschen):** `item_update`, `item_withdraw` und Löschen lassen keine verwaisten `-w<k>`-Anfragen zurück.
- [x] **AC-6 (Vertrag):** `DOCS/vertrag/lieferformat.md` beschreibt Leiter, Budget und Grenzen; `Scripts/test-vertrag.sh` grün.
- [x] **AC-7 (nachgelagert):** Erscheinen auf dem Gerät erst in S14 (#241); die Spec behauptet es nicht. — NACHGELAGERT

## Dialog

### Runde 1
**Adversary:** Versuch, jede AC zu brechen (Diff gegen HEAD, nur zwei App-Dateien, +52/-16 inkl. Doku).

- AC-1: Ladder-Bau in `expandedRequests` (Woche 1 unveraendert, Woche k als Kopie mit `week=k`, Datum `byAdding .weekOfYear k-1` auf `oneShotDate`). Kennung Woche 1 ohne Zusatz, k>=2 `-w<k>`. Unit-Test `testMondayDoneYieldsMondaysInOneTwoThreeAndEightWeeks` laeuft laut unit-leiter-run.txt (22 Tests, 0 Fehler). Mi/Fr bleiben wiederholend, weil nur Anfragen mit `oneShotDate` kopiert werden.
- AC-2: `plannedRequests` unveraendert (Diff beruehrt die Funktion nicht); Heute-Entfall bleibt dort. `ReminderFolgewocheTests` im Gesamtlauf (test-run-output.txt: 1146 Tests, 1 uebersprungen (vorbestehend), 0 Fehler).
- AC-3, Grenzfaelle der Formel: n=0 -> `guard !shots.isEmpty` gibt `planned` zurueck. R>60: (60-70)/3 = -3 (Swift schneidet zu 0 hin), `max(1,min(-3,52))` = 1, `guard k>=2` -> keine Leiter. R=59,n=7 -> 0 -> K=1. R=0,n=1 -> 60 -> 52. R=0,n=7 -> 8. R=0,n=42 -> 1. Gesamtzahl R+n*K <= 60 fuer K>=2 stets (K*n <= 60-R). Division durch 0 unmoeglich (n>=1).
- AC-4: Eigene Probe (Swift-Skript, Europe/Berlin): 20:00 ueber 28.3.2027 bleibt 20:00; 02:30 ueber Oktober (31.10.) bleibt 02:30; Jahreswechsel 27.12.2027 -> 3.1./10.1./17.1.2028 je 20:00. Keine 86400-Sekunden-Rechnung. Doppelte: Kennung eindeutig je (Erinnerung, Wochentag, Woche); Datum je Woche verschieden.
- AC-5: einziges Entfernen ist `identifiersToRemove(pending:planned:)` mit der erweiterten Kennungsliste (SmartReminderEngine.swift:395-404, 529). Kein anderer Ort im App-Code entfernt oder baut `activity-reminder-`-Kennungen (grep). Erinnerung geaendert/zurueckgenommen/geloescht -> Kennung nicht mehr in `planned` -> entfernt. Schrumpfendes K ebenso. UI-Test `testLadderFollowsUpdateWithdrawAndDelete` gruen (ui-lieferung-run.txt).
- Diagnose: Zerlegung `parts.last` mit Praefix "w" und `Int(dropFirst())`: "wednesday" -> Int("ednesday") = nil, also keine Leiterstufe, Wochentag bleibt "wednesday". Korrekt. UUID-Teile beginnen nie mit dem letzten Stueck als "w<Zahl>"-Konflikt, weil das Wochentag-Feld nie mit "w"+Ziffern aufgebaut ist. Reihenfolge: Woche 1 zuerst, dann Woche 2..K je Einmal-Anfrage-Reihenfolge (`flatMap` ueber Wochen aussen, `shots` innen).
- Funktionsgroessen: `expandedRequests` ~20 Zeilen, `scheduleNotifications` ~38 Zeilen, Diagnose-Closure kurz; alle <= 50. App-Code: `Tests/release/test-243-umfang.sh` -> ALLE PRUEFUNGEN BESTANDEN (Diff etwa +36 netto).
- AC-6: `bash Scripts/test-vertrag.sh` selbst ausgefuehrt: Checks bestanden, Exit 0; lieferformat.md Zeile 181 nennt Leiter, 60/64, Formel, 52, Altgrenze, Wiederauffuellen.
- AC-7: Spec nennt Geraetenachweis ausdruecklich nachgelagert (S14 #241), Prueffgrenze im Spec-Abschnitt.

Erste Runde ohne Bruch; wegen frueher Einigkeit zweite, gezielt boesartige Runde.

**Implementierer:** (keine Rueckmeldung, Adversary sieht nur Spec und Code)

### Runde 2
**Adversary:** Gezielte Angriffe.
- Zeitumstellung 02:30 in der Luecke: Basis Sa 21.3.2027 02:30, Woche 1 -> 28.3. wird zu 03:30 (nicht existente Zeit); Woche 2+ kehren auf 02:30 zurueck, weil jeweils von der Basis gerechnet wird, nicht kumulativ. Gilt nur fuer eine Woche, tritt nur bei Erinnerungen zwischen 02:00 und 03:00 Ortszeit auf; dieselbe Systemsemantik hat schon `nextDate(.nextTime)` aus #238. Kein Bruch, LOW.
- Verwaiste Kennungen bei App-Absturz zwischen Entfernen und Anmelden: naechster Lauf raeumt auf (idempotent).
- Paralleles Planen (zwei `scheduleNotifications` hintereinander): beide berechnen dieselbe Liste; `add` mit gleicher Kennung ersetzt. Vorbestehendes Muster.
- Mehr als 60 wiederholende Anfragen (R>60, n>=1): K=1, Gesamt R+n kann ueber 64 liegen; ausdruecklich Altgrenze der Spec (Entscheidung 4), im Vertrag genannt, Ursprung vor #243.
- Diagnose: Leiterzeilen tragen `cancelledToday`, weil die Kennzeichnung an `!trigger.repeats` haengt; Spec-Format erlaubt das, UI-Tests werten Woche 1 ueber `+w`-Filter aus. Kein Fehler, nur Hinweis.
- `week`-Default 1 bei `schedule(_:for:)`: `PlannedReminderRequest` Kopie behaelt `cancelledToday`/`title`/`body`; Kennung und Datum je Woche unterschiedlich, kein Aliasing.
- Veralteter Beleg? Quelltexte zuletzt 01:17 geaendert, Unit-Lauf 01:17:46, UI-Laeufe 02:05/02:14, Gesamtlauf 02:15: alle nach der letzten Quelltextaenderung.

**Implementierer:** (keine Rueckmeldung)

## Findings

```
Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:516
  Description: Wochenrechnung per Calendar.date(byAdding: .weekOfYear) liefert fuer eine Erinnerung zwischen 02:00 und 03:00 am Umstellungstag (Maerz) in dieser einen Woche 03:30 statt 02:30; folgende Wochen sind wieder korrekt (je von der Basis gerechnet).
  Spec requirement: AC-4 - Ortszeit bleibt ueber Zeitumstellung gleich
  Conflict: Nur fuer nicht existierende Ortszeit in einer Woche; Systemsemantik, nicht vermeidbar ohne Sonderlogik.
  Remediation: Keine noetig; ggf. in S14 am Geraet beobachten.
```
```
Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:512
  Description: Bei R>60 wiederholenden Anfragen bleibt K=1; Gesamtzahl kann 64 uebersteigen.
  Spec requirement: AC-3 / Entscheidung 4 - Altgrenze ausserhalb des Scopes
  Conflict: Im Spec und Vertrag benannt; kein Verstoss.
  Remediation: Eigenes Ticket, falls je relevant (ab ca. 10 taeglichen Erinnerungen).
```

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Manuell geprueft: Neues Feld `PlannedReminderRequest.week` wird nur in `expandedRequests` (Code reference: Meditationstimer iOS/SmartReminderEngine.swift:516) auf k>=2 gesetzt, Bedingung: `oneShotDate != nil` und K>=2; Test fuer diesen Weg: `ReminderLeiterTests.testMondayDoneYieldsMondaysInOneTwoThreeAndEightWeeks`. `lastScheduledRequests` wird nur in `scheduleNotifications` (Zeile 395) gesetzt, Test: `ReminderLeiterTests` Engine-Seam-Test und UI `testDoneTodayBuildsLadderOfFollowingWeeks`.

## Code references (Abdeckung)

Code reference: Meditationstimer iOS/SmartReminderEngine.swift:508
Code reference: Meditationstimer iOS/SmartRemindersView.swift:608

## Confirmations

- AC-1 CONFIRMED: Code reference: Meditationstimer iOS/SmartReminderEngine.swift:508
- AC-2 CONFIRMED: Code reference: Meditationstimer iOS/SmartReminderEngine.swift:392
- AC-3 CONFIRMED: Code reference: Meditationstimer iOS/SmartReminderEngine.swift:512
- AC-4 CONFIRMED: Code reference: Meditationstimer iOS/SmartReminderEngine.swift:516
- AC-5 CONFIRMED: Code reference: Meditationstimer iOS/SmartReminderEngine.swift:529
- AC-6 CONFIRMED: Scripts/test-vertrag.sh Exit 0, DOCS/vertrag/lieferformat.md:181
- AC-7 NACHGELAGERT, in Spec benannt
- Diagnose: Code reference: Meditationstimer iOS/SmartRemindersView.swift:609

## Verdict

**VERIFIED**

Tests: 1146 ausgefuehrt, 0 Fehler, 1 uebersprungen (vorbestehend, Gesamtlauf test-run-output.txt); Unit-Leiter 22/0; UI-Laeufe gruen.

## Geprüfte Dateien

- sha256:b42421c47ea294fd8d11797bf298784a7be80c5f8d1ec270c45e87aa0b833ebd  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:389a29ef38dfabe4cc3e3278882d91186627fc644a6f71242d0009fb652d2c20  Meditationstimer iOS/SmartRemindersView.swift

## Prüfbasis

- base: 48145156499f1f87fcfbcb7608eb6c464fe18a52
- blob:6775704aa26cc80989183a808b1e93303921d285  Meditationstimer iOS/SmartReminderEngine.swift
- blob:f267050d9fcb6ce9ecf9f7d9339c9c5e8340bd68  Meditationstimer iOS/SmartRemindersView.swift
- fp:2d1746ee8b77afc11cdd9985cea78be061c36d53c935962158562290f3212bcb  Meditationstimer iOS/SmartReminderEngine.swift
- fp:abbaf8aeb2fc7b37fd9a385f41050dbfbedbab7f07c3c5e23bff91de213e87a8  Meditationstimer iOS/SmartRemindersView.swift

## Geprüfte Dateien

- sha256:b42421c47ea294fd8d11797bf298784a7be80c5f8d1ec270c45e87aa0b833ebd  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:389a29ef38dfabe4cc3e3278882d91186627fc644a6f71242d0009fb652d2c20  Meditationstimer iOS/SmartRemindersView.swift

## Prüfbasis

- base: 48145156499f1f87fcfbcb7608eb6c464fe18a52
- blob:6775704aa26cc80989183a808b1e93303921d285  Meditationstimer iOS/SmartReminderEngine.swift
- blob:f267050d9fcb6ce9ecf9f7d9339c9c5e8340bd68  Meditationstimer iOS/SmartRemindersView.swift
- fp:2d1746ee8b77afc11cdd9985cea78be061c36d53c935962158562290f3212bcb  Meditationstimer iOS/SmartReminderEngine.swift
- fp:abbaf8aeb2fc7b37fd9a385f41050dbfbedbab7f07c3c5e23bff91de213e87a8  Meditationstimer iOS/SmartRemindersView.swift
