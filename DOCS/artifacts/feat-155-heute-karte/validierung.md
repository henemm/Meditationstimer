# Validierung #155 Karte „Heute“ (2026-12-01, Runde 1)

Ergebnis: **FAIL → BROKEN-Pfad** (zwei Abweichungen vom freigegebenen Entwurf, AC-21).

## Bestanden
- Unit-Gesamtsuite (QA-Gate `--run`): 709 Tests, 0 Fehler, 1 übersprungen.
- AC-1..AC-20, AC-24: im Code umgesetzt und durch benannte Tests abgedeckt (Spec-Compliance-Check).
- Umfang: 4 App-Dateien, 248 Zeilen Swift (+11 Katalog, zählt laut openspec.yaml nicht), keine Funktion > 50 Zeilen.
  `Scripts/run-uitests.sh` (+5/-1) = Werkzeugfix „Klasse/“ → ganze Klasse (Projektregel: Umfeldfehler sofort beheben).
- Builds: Watch-App und Widget `BUILD SUCCEEDED`.
- AC-21 Durchlauf (Simulator iPhone 17 Pro, iOS 27.2, dunkel + hell, je Executed 3 tests, 0 failures):
  Karte, Blatt, Erledigt mit Notiz, Notiz ändern, Neustart (Notiz bleibt), Zukunft, ruhiger Abschluss. Kein Absturz.
  Belege: `walk-ac21/*.png`, Testquelle `walk-ac21/WalkthroughAC21UITests.swift.txt`, `walk-ac21/laeufe.txt`.

## Abweichungen vom freigegebenen Entwurf (entwurf.html)
1. Knopf „Abschließen“ auf der Karte: App volle Kartenbreite (`.frame(maxWidth: .infinity)`, ChallengeTodayCard.swift:158);
   Entwurf: kleine linksbündige Kapsel (`.btn{align-self:flex-start; font-size:11px; padding:6px 12px}`).
2. Notiz im Erledigt-Zustand: App nicht kursiv; Entwurf `.note{font-style:italic}` (grau, kursiv).

Beide sind Code-Änderungen → zurück zu `phase6_implement`, Fix per `/50-implement`, eine Adversary-Runde.

## Offen nach dem Fix
- AC-22: vollständige UI-Suite (noch nicht gelaufen; Simulator war durch Nachbarsitzung #65 belegt).
- AC-21 erneut für die beiden geänderten Zustände (a1 Karte offen, a4 Erledigt mit Notiz), dunkel + hell.

## Nebenbefund (nicht #155)
Reihenfolge NoAlc/Stimmung unter der Karte wechselt zwischen Läufen (frischer Speicher je Lauf). Nur gemeldet, kein Ticket.

## Stand nach Fix-Runde (2026-12-01, 23:45 MEZ) — Übergabe an Runde 2
- Fix: Knopf „Abschließen“ kleine Kapsel, Notiz (Erledigt) und Beschreibung (Vor dem Start) kursiv/subheadline. Commit e2b9ccf.
- Adversary Runde 3: VERIFIED (2 Runden, 27 Punkte), Screenshots dunkel+hell aller drei Zustände in `adv-shots/` (per `simctl ui appearance`). Unit 709/0/1 skip (qa_gate --run, 23:4x MEZ).
- Nebenbefund an PO gemeldet (kein Ticket ohne PO-Ja): Titel bricht bei Dynamic Type XXXL im Wort um.
- Offen für /60-validate Runde 2: AC-22 vollständige UI-Suite (nohup + Monitor, Sperrdatei, kein Parallellauf); AC-21-Beleg für die geänderten Zustände = `adv-shots/` (im Bericht verweisen); Spec-Compliance/Scope kurz bestätigen; dann Doku, phase8_complete, Auslieferung (AUTONOMY=auto).
