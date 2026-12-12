# Adversary Dialog — feat-281-sperren-huelle
Spec: DOCS/specs/fast/feat-281-sperren-huelle.md
Datum: 2026-12-12 10:42

## Checkliste
- [x] **AC-1:** Given beide Sperren frei / When `mit-sperren.sh` einen Befehl ausführt / Then liegen während des Laufs beide Sperrordner mit dem eigenen Besitzer-Unterordner vor, und nach dem Ende existiert keiner der beiden Sperrordner mehr; Rückgabewert 0.
- [x] **AC-2:** Given beide Sperren frei / When der Befehl mit Rückgabewert 3 endet oder nicht gefunden wird / Then gibt das Hüllskript 3 bzw. 127 zurück, und beide Sperrordner sind danach weg.
- [x] **AC-3:** Given ein laufender Befehl unter dem Hüllskript / When das Hüllskript `TERM`, `INT` oder `HUP` erhält / Then ist der Kindprozess danach beendet, beide Sperrordner sind weg, und der Rückgabewert ist 143, 130 bzw. 129.
- [x] **AC-4:** Given eine fremde Sperre mit fremdem Besitzer-Unterordner / When das Hüllskript startet / Then führt es den Befehl nicht aus, solange die fremde Sperre liegt, und lässt sie samt Unterordner unverändert; nach ihrer Freigabe nimmt es die Sperre, führt den Befehl aus und gibt wieder frei.
- [x] **AC-5:** Given eine fremde Sperre, auf die das Hüllskript wartet / When es währenddessen `TERM` erhält / Then bleibt die fremde Sperre samt Unterordner unverändert, die schon genommene eigene Sperre ist weg, und der Befehl lief nie.
- [x] **AC-6:** Given ein Aufruf innerhalb eines laufenden Hüllskripts / When ein zweites `mit-sperren.sh` startet / Then bricht es sofort mit Rückgabewert 2 ab, ohne zu warten, und der äußere Lauf hält seine Sperren unverändert.
- [x] **AC-7:** Given das Hüllskript ohne Befehl / When es aufgerufen wird / Then meldet es den Aufruf und endet mit 2, ohne eine Sperre zu nehmen.

## Dialog

### Runde 1
**Adversary:** Prüflauf `./Scripts/release-test-lauf.sh Tests/release/test-281-sperren.sh`: 34 OK, 0 FAIL, auch unter `/bin/bash` 3.2.57. Funktion `nimm` 12 Zeilen, alle Funktionen deutlich unter 50. Keine bash-4-Konstrukte (kein `${x,,}`, keine Arrays, `local`/`eval`/`wait` sind 3.2-tauglich).
Code reference: Scripts/mit-sperren.sh:44
Code reference: Scripts/mit-sperren.sh:54
Code reference: Scripts/mit-sperren.sh:61
Code reference: Scripts/mit-sperren.sh:83
Code reference: Tests/release/test-281-sperren.sh:44
Code reference: Tests/release/test-281-sperren.sh:60
Code reference: Tests/release/test-281-sperren.sh:87
Hypothesen: (H1) Stdin des Befehls; (H2) Enkelprozesse nach TERM; (H3) Signal zwischen mkdir und Flag; (H4) Unterordner-mkdir scheitert; (H5) Kind ignoriert TERM; (H6) fremde Sperre ohne Unterordner; (H7) doppelte Freigabe; (H8) INT im Hintergrund ohne Job-Kontrolle.
**Implementierer:** (nicht beteiligt)

### Runde 2
**Adversary:** Nachprüfung durch eigene Experimente (Wegwerfpfade, SPERR_TAKT=0.2, /bin/bash 3.2):
- H1 BESTÄTIGT: `echo hallo | mit-sperren.sh cat` und `mit-sperren.sh cat < datei` geben nichts aus. `"$@" &` ohne Job-Kontrolle setzt stdin des Kindes auf /dev/null.
- H2 BESTÄTIGT: `mit-sperren.sh bash -c 'sleep 41.7; echo x'`, dann TERM an die Hülle: Rückgabewert 143, beide Sperren weg, aber `sleep 41.7` lief verwaist (PPID 1) weiter. Nur das direkte Kind bekommt TERM; Enkel (xcodebuild unter qa_gate.py, Simulator-Helfer) laufen ohne Sperre weiter, genau die Lage, die die Sperre verhindern soll. Die Spec sagt nur "Kindprozess"; Test nutzt `exec sleep`, deckt Enkel nicht ab.
- H3 NICHT REPRODUZIERT: 120 Läufe mit zufälligem TERM-Zeitpunkt, 0 liegengebliebene Sperren. Theoretisch bleibt das Fenster zwischen `mkdir` und `eval "$2=1"` (Zeile 63) offen (Trap läuft zwischen den Befehlen, Flag noch 0: Sperrordner bliebe leer liegen, genau der Fehler vom 2026-12-12). Nicht erzeugbar, daher LOW. Der Unterordner-Zwischenzustand ist unkritisch: Flag ist vorher 1, `rmdir` auf nicht vorhandenen Unterordner ist harmlos.
- H4 BESTÄTIGT: scheitert `mkdir "$1/$BESITZER"` (Test mit SPERR_BESITZER=a/b), meldet mkdir einen Fehler, der Befehl läuft trotzdem (rc 0), Sperre ohne Besitzerkennung. Kein Datenverlust, aber unbemerkt.
- H5 BESTÄTIGT: Kind mit `trap "" TERM` -> Hülle hängt dauerhaft in `wait`, Sperren bleiben gehalten; keine Eskalation auf KILL. Zweites Signal wird ignoriert (Zeile 55).
- H6 OK: fremde Sperre ohne Unterordner: Hülle wartet, meldet "belegt von: " (leer), nach TERM bleibt die fremde Sperre unverändert, eigene (zweite) Sperre nie genommen, 143.
- H7 OK: EXIT-Trap nach `beende` ruft `freigeben` erneut, Flags sind 0, keine Wirkung; nur Eigenes wird je entfernt (rmdir, nie rm -rf, nur bei Flag 1).
- H8 BESTÄTIGT (inhärent): als Hintergrundjob ohne `set -m` gestartet ignoriert die Hülle INT (Shell-Regel), bleibt am Leben. Test setzt deshalb `set -m` (Zeile 10). Im Vordergrund-Einsatz unkritisch.
Weitere Fälle: Rückgabewert-Weitergabe (3, 127, 143/130/129) vom Test belegt; Wartemeldung genau einmal belegt (AC-4); AC-6 äußere Sperren unverändert belegt. Echte Sperren /tmp/heavy-build.lock und /tmp/loose-ends-testlauf.lock nie angefasst (keine Unterordner vorhanden).
Code reference: Scripts/mit-sperren.sh:63
Code reference: Scripts/mit-sperren.sh:71
Code reference: Scripts/mit-sperren.sh:83
Code reference: Tests/release/test-281-sperren.sh:62
**Implementierer:** (nicht beteiligt)

## Befunde

F001
- id: F001
- severity: MEDIUM
- category: spec_violation (Geist von AC-3) / edge_case
- description: Bei Signal wird nur das direkte Kind per TERM beendet; Enkelprozesse überleben, während die Sperren freigegeben werden. Typischer Einsatz `qa_gate.py --run` oder `bash -c "xcodebuild ..."` startet Enkel.
- evidence: Code reference: Scripts/mit-sperren.sh:56 ; Experiment H2 (verwaister sleep nach TERM, Sperren weg, rc 143).
- remediation: Kind in eigener Prozessgruppe starten (`set -m` um den Start, dann `kill -TERM -- -$hg`) oder Nachkommen per `pkill -P` rekursiv beenden; alternativ in der Spec klarstellen, dass nur das direkte Kind gemeint ist, und im Skriptkopf dokumentieren, dass Befehle per `exec` starten sollen. Test mit Enkel ergänzen.

F002
- id: F002
- severity: MEDIUM
- category: regression/edge_case
- description: Der Befehl läuft als Hintergrundjob, daher ist sein Stdin /dev/null; Eingabe per Pipe/Umleitung geht verloren, ohne Fehler.
- evidence: Code reference: Scripts/mit-sperren.sh:83 ; Experiment H1.
- remediation: `"$@" <&0 &` ist in bash 3.2 für Hintergrundjobs wirksam (explizite Umleitung überschreibt das /dev/null) oder Stdin vorher auf Deskriptor sichern; oder Einschränkung im Kopf dokumentieren.

F003
- id: F003
- severity: LOW
- category: edge_case
- description: Kind, das TERM ignoriert, lässt die Hülle ewig in `wait` hängen; Sperren bleiben gehalten, kein KILL nach Frist. Zweites Signal wird ignoriert (trap '').
- evidence: Code reference: Scripts/mit-sperren.sh:56 ; Experiment H5.
- remediation: Nach Frist (z. B. 10 s) `kill -KILL`, oder dokumentieren.

F004
- id: F004
- severity: LOW
- category: edge_case
- description: Scheitert `mkdir "$1/$BESITZER"`, läuft der Befehl trotzdem mit besitzerloser Sperre; keine Prüfung, keine Meldung der Hülle.
- evidence: Code reference: Scripts/mit-sperren.sh:71 ; Experiment H4.
- remediation: Bei Fehlschlag Sperre lösen (flag) und mit 2 abbrechen.

F005
- id: F005
- severity: LOW
- category: edge_case
- description: Theoretisches Fenster zwischen erfolgreichem `mkdir` und `eval "$2=1"`: Ein Signal dazwischen ließe die Sperre ohne Flag leer liegen (der Ursprungsfehler). Nicht reproduzierbar (0 von 120).
- evidence: Code reference: Scripts/mit-sperren.sh:63
- remediation: Flag vor `mkdir` auf "versuche" setzen und in `loese` nur rmdir, wenn der Ordner leer ist (rmdir ist ohnehin sicher gegen Fremdbelegung mit Unterordner, aber nicht gegen fremde leere Sperre); alternativ Signale um die zwei Befehle kurz sperren.

Bewertung: Spec-Wortlaut (AC-1 bis AC-7) ist erfüllt und vom Test belegt; F001 ist die einzige Lücke mit praktischer Wirkung, die Spec fordert aber ausdrücklich nur "Kindprozess".

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

Dialog 1: AMBIGUOUS (F001 bis F004 danach in der Fix-Runde bearbeitet, siehe Dialog 2).

# Dialog 2 (nach Fix-Runde)

## Runde 1
**Adversary:** Prüflauf `./Scripts/release-test-lauf.sh Tests/release/test-281-sperren.sh`: 46 OK, 0 FAIL, auch unter `/bin/bash` 3.2 (46 OK, 0 FAIL). Funktionen: loese 4, freigeben 4, nachfahren 4, lebt_einer 8, beende_baum 9, beende 6, nimm 16 Zeilen, alle unter 50. Keine bash-4-Konstrukte. AC-1 bis AC-7 weiter vom Test belegt (kein Regress). CLAUDE.md Zeile 134 nennt das Skript samt Ausnahmen.
Code reference: Scripts/mit-sperren.sh:49
Code reference: Scripts/mit-sperren.sh:59
Code reference: Scripts/mit-sperren.sh:64
Code reference: Scripts/mit-sperren.sh:73
Code reference: Scripts/mit-sperren.sh:90
Code reference: Scripts/mit-sperren.sh:116
Code reference: Tests/release/test-281-sperren.sh:44
Code reference: Tests/release/test-281-sperren.sh:122
Code reference: Tests/release/test-281-sperren.sh:135
Code reference: Tests/release/test-281-sperren.sh:141
Experimente (Wegwerfpfade, SPERR_TAKT=0.2):
- F001 behoben: Baum mit 3 Ebenen (6 sleep-Prozesse) nach TERM: 0 Überlebende, rc 143, Sperren weg.
- F002 behoben: `echo hallo | mit-sperren.sh cat` gibt hallo; Datei-Umleitung ok; `read` im Kind ok; geschlossenes stdin (`<&-`) liefert "Bad file descriptor" aus dem Befehl, Sperren weg.
- F003 behoben: TERM-taubes Kind wird nach SPERR_FRIST per KILL beendet (Test F003 grün).
- F004 behoben: SPERR_BESITZER=a/b -> Meldung, rc 2, Befehl lief nicht, Sperren weg.
- Kind endet normal (rc 5) mit Enkel, Kind beendet sich selbst per TERM (rc 143), `true` (0), leerer Befehlsname (127): alle ok, Sperren weg.

## Runde 2
**Adversary:** Angriff auf die neuen Teile.
- SPERR_FRIST ungültig, Kind ignoriert TERM: `abc` -> "line 77: abc: unbound variable" (set -u), Hülle bricht in beende_baum ab, rc 0 statt 143, Kind lebt weiter, Sperren frei (F007). `1.5` -> "syntax error: invalid arithmetic operator", rc 143, Kind lebt weiter, Sperren frei (F007). `-3`, `0`, leer: sofort KILL bzw. Vorgabe, korrekt.
- Kind, das TERM ignoriert und laufend neue Prozesse startet (`trap "" TERM; while :; do sleep & sleep 0.2; done`, SPERR_FRIST=1): nach Ende der Hülle (rc 143, Sperren weg) leben 6 `sleep`-Enkel weiter, weil der Baum nur einmal vor TERM eingesammelt wird; der KILL trifft nur die Momentaufnahme (F006).
Code reference: Scripts/mit-sperren.sh:75
Code reference: Scripts/mit-sperren.sh:77
Code reference: Scripts/mit-sperren.sh:46
Code reference: Tests/release/test-281-sperren.sh:141

## Befunde (Dialog 2)

F006
- id: F006
- severity: LOW
- category: edge_case
- description: beende_baum sammelt Nachfahren genau einmal vor dem TERM. Prozesse, die ein TERM-ignorierendes (oder gerade sterbendes) Kind danach startet, werden weder getermt noch gekillt und überleben die Freigabe.
- evidence: Code reference: Scripts/mit-sperren.sh:75 ; Experiment Runde 2 (6 Überlebende).
- remediation: Vor dem Einsammeln das Kind mit `kill -STOP` anhalten, oder nach der Frist den Baum erneut einsammeln und KILL auf die Vereinigung beider Listen; Grenze sonst im Kopf dokumentieren. Vorgang ist nur für Spawner mit Absicht (TERM-taub) realistisch.

F007
- id: F007
- severity: MEDIUM
- category: edge_case
- description: SPERR_FRIST wird nicht geprüft. Nichtnumerischer Wert (abc) bricht wegen set -u in beende_baum ab (rc 0, Kind lebt, Sperren frei); Dezimalwert (1.5) ergibt Arithmetikfehler, danach wird weder KILL noch Warten ausgeführt, Kind lebt, Sperren frei. Das ist genau der Fehlerzustand (Sperre frei, Prozess läuft), den das Skript verhindern soll.
- evidence: Code reference: Scripts/mit-sperren.sh:77 ; Code reference: Scripts/mit-sperren.sh:46 ; Experiment Runde 2.
- remediation: Nach Zeile 46 prüfen: `case "$FRIST" in ""|*[!0-9]*) echo "SPERR_FRIST muss ganze Zahl sein" >&2; exit 2;; esac` (analog TAKT unkritisch). Test dazu ergänzen.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**BROKEN**

## Geprüfte Dateien

- sha256:07fbb03fad99c6b17b3bf008b6102ee722f94ef1872cc2cf4d521bc326a0c83a  Scripts/mit-sperren.sh
- sha256:70f110bfb6f09e384c3d23d8bac8e60477cc0b8303a91dfcb30d3b54ad6d55dc  Tests/release/test-281-sperren.sh

## Prüfbasis

- base: c0857529c8f6c4ed897354377f6401f5282dbb6b
- blob:fa20b6f6c1df90b8a99e8638083fce13c39a10df  Scripts/mit-sperren.sh
- blob:7462803c811fc5984a64ca0c5453ef23e2eeebe7  Tests/release/test-281-sperren.sh
- fp:26ed43f982b500bb24f5e1810efd20d54d8d9937c8b66b4a719a2d4a9033157e  Scripts/mit-sperren.sh
- fp:cb832be4285637e5615af3fdde4780c575ea8f08baaca6bc38b6e02108cb1542  Tests/release/test-281-sperren.sh

## Geprüfte Dateien

- sha256:3200ae4e34f6d486fbd11f2f6750908046709fb26289ab5c6caedb1291f9381f  Scripts/mit-sperren.sh
- sha256:e91ad96fe8211203946cf1e814fb9d58ff7231a08f41db9fba3b445d150c3654  Tests/release/test-281-sperren.sh

## Prüfbasis

- base: c0857529c8f6c4ed897354377f6401f5282dbb6b
- blob:6fec42574cf98f63c1e961f00e7067057e4ce849  Scripts/mit-sperren.sh
- blob:8f8a3d5395a44d97bd34009b0e49b6c973c94bc7  Tests/release/test-281-sperren.sh
- fp:8a2bb45f78ed7611de8dc81a09010f860ebada7482c7ba3584a9af8af1b82223  Scripts/mit-sperren.sh
- fp:3709ce0bda61d6f962bb815237843f8d384d150d6ecd640cc039d49523af270d  Tests/release/test-281-sperren.sh
