---
entity_id: feat-281-sperren-huelle
type: feature
created: 2026-12-12
updated: 2026-12-12
status: draft
workflow: feat-281-sperren-huelle
issue: 281
---

# Mini-Spec: Hüllskript für die rechnerweiten Sperren (#281, aus #229 Runde 5)

Von Claude lieferbar: nicht betroffen (Test-Werkzeug, keine Änderung an der App).

## Problem

Schwere Läufe (xcodebuild, Simulator) dürfen auf einem Rechner nie parallel laufen, auch nicht projektübergreifend. Dafür gibt es zwei Sperrordner, `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock`. `kettenprobe.sh`, `uitest-neuer-simulator.sh` und `probe-auftraege.sh` nehmen und lösen sie selbst; Einzelläufe (`xcodebuild test`, `run-uitests.sh`, `qa_gate.py --run`) werden dagegen von Hand eingerahmt. Am 2026-12-12 hat ein Developer-Agent dabei nur seinen Besitzer-Unterordner gelöscht, nicht den Sperrordner: Die Sperren lagen 03:58–04:09 MEZ leer, #267 wartete 27 Minuten.

## Lösung

Neues Skript `Scripts/mit-sperren.sh <befehl> [argumente …]`:

1. Nimmt nacheinander beide Sperren (`mkdir`), jeweils sofort mit Besitzer-Unterordner `${SPERR_BESITZER:-feat-229.$$}`. Ist eine Sperre belegt, wartet es (Takt `SPERR_TAKT`, Vorgabe 15 s) und meldet einmal, worauf es wartet. Fremde Sperren werden nie verändert.
2. Führt den Befehl als Kindprozess aus und gibt dessen Rückgabewert weiter.
3. Gibt auf jedem Weg (Ende, Fehler, `INT`, `TERM`, `HUP`) genau das frei, was es selbst angelegt hat: erst den eigenen Unterordner, dann den Sperrordner. Bei einem Signal an das Hüllskript wird zuerst der Kindprozess beendet; Rückgabewert dann 128 + Signalnummer.
4. Verschachtelter Aufruf (Hüllskript im Hüllskript, erkennbar an `MIT_SPERREN_AKTIV`) bricht sofort mit Rückgabewert 2 ab, statt auf sich selbst zu warten. Skripte, die die Sperren selbst nehmen (`kettenprobe.sh`, `uitest-neuer-simulator.sh`, `probe-auftraege.sh`), werden nicht eingehüllt; das steht im Kopf des Skripts und in der CLAUDE.md.
5. Sperrpfade für Prüfungen überschreibbar: `SPERRE_HEAVY`, `SPERRE_LOOSE`.

Prüfung `Tests/release/test-281-sperren.sh` mit Wegwerf-Sperrpfaden im Temp-Ordner, ohne Simulator.

Doku: CLAUDE.md (Abschnitt XCUITest) nennt das Skript; Memory „rechnerweite Sperren“ sagt, Agenten-Aufträge nennen nur noch `Scripts/mit-sperren.sh`.

**Alternative (verworfen):** `run-uitests.sh` nimmt die zwei Sperren selbst. Das deckt `xcodebuild test` (Unit) und `qa_gate.py --run` nicht ab, und der Fehler entstand gerade bei Läufen außerhalb dieses Skripts. Kippen würde das, wenn alle Läufe nur noch über `run-uitests.sh` gingen.

## Acceptance Criteria

- **AC-1:** Given beide Sperren frei / When `mit-sperren.sh` einen Befehl ausführt / Then liegen während des Laufs beide Sperrordner mit dem eigenen Besitzer-Unterordner vor, und nach dem Ende existiert keiner der beiden Sperrordner mehr; Rückgabewert 0.
- **AC-2:** Given beide Sperren frei / When der Befehl mit Rückgabewert 3 endet oder nicht gefunden wird / Then gibt das Hüllskript 3 bzw. 127 zurück, und beide Sperrordner sind danach weg.
- **AC-3:** Given ein laufender Befehl unter dem Hüllskript / When das Hüllskript `TERM`, `INT` oder `HUP` erhält / Then ist der Kindprozess danach beendet, beide Sperrordner sind weg, und der Rückgabewert ist 143, 130 bzw. 129.
- **AC-4:** Given eine fremde Sperre mit fremdem Besitzer-Unterordner / When das Hüllskript startet / Then führt es den Befehl nicht aus, solange die fremde Sperre liegt, und lässt sie samt Unterordner unverändert; nach ihrer Freigabe nimmt es die Sperre, führt den Befehl aus und gibt wieder frei.
- **AC-5:** Given eine fremde Sperre, auf die das Hüllskript wartet / When es währenddessen `TERM` erhält / Then bleibt die fremde Sperre samt Unterordner unverändert, die schon genommene eigene Sperre ist weg, und der Befehl lief nie.
- **AC-6:** Given ein Aufruf innerhalb eines laufenden Hüllskripts / When ein zweites `mit-sperren.sh` startet / Then bricht es sofort mit Rückgabewert 2 ab, ohne zu warten, und der äußere Lauf hält seine Sperren unverändert.
- **AC-7:** Given das Hüllskript ohne Befehl / When es aufgerufen wird / Then meldet es den Aufruf und endet mit 2, ohne eine Sperre zu nehmen.

## Was darf sich nicht ändern

- Die Sperr-Logik in `kettenprobe.sh`, `uitest-neuer-simulator.sh`, `probe-auftraege.sh` und `run-uitests.sh` bleibt unverändert.
- Keine Änderung an der App.

## Scope

- Neu: `Scripts/mit-sperren.sh` (etwa 50 Zeilen Werkzeug, kein App-Code)
- Neu: `Tests/release/test-281-sperren.sh` (Prüfung)
- Geändert: `CLAUDE.md` (eine Zeile im Abschnitt XCUITest)

## Test Plan

- `Tests/release/test-281-sperren.sh` prüft AC-1 bis AC-7 mit Wegwerf-Sperrpfaden (`SPERRE_HEAVY`, `SPERRE_LOOSE` im Temp-Ordner), kurzem `SPERR_TAKT` und ohne Simulator; zuerst rot (Skript fehlt), dann grün.
- Danach ein echter Einsatz: ein kurzer Unit-Testlauf unter `Scripts/mit-sperren.sh`, anschließend sind `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` nicht von diesem Lauf belegt.

## Definition of Done

- AC-1 bis AC-7 grün in `Tests/release/test-281-sperren.sh`, rot vor der Umsetzung belegt.
- Echter Einsatz mit den echten Sperrpfaden ohne liegengebliebene Ordner.
- CLAUDE.md und Memory nennen das Skript; Kommentar an #281 und #229.
