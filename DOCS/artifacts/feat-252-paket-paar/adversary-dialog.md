# Adversary Dialog — feat-252-paket-paar
Spec: DOCS/specs/fast/feat-252-paket-paar.md
Datum: 2026-12-26 18:04

## Checkliste
- [x] **AC-1:** Beide Dateien bestehen die Vertragsprüfungen aus `vertrag.test.ts` (Form, Prüfer, Annahme, Feldnamen) ohne Änderung am Test. — Beleg: Runde
- [x] **AC-2:** Neuer Dienst-Test in `kette-workout.test.ts`: beide Aufrufe liefern je genau die `delivery` ihrer Datei (nach `normalized`), beide tragen dieselbe `packageId`; die Rücknahme per `package` zieht beide zurück. — Beleg: Runde
- [x] **AC-3:** Die Fälle `testWorkoutRowHasNoBadgeAndInfoShowsWhy`, `testClaudeExerciseInfoShowsTextsOnFirstTap` und `testEditedClaudeProgramHasNoAngepasst` in `ClaudeKennzeichenUITests` speisen beide Paar-Lieferungen über `ChainDelivery` ein (erst Übung, dann Programm); Rücknahme per Paket. — Beleg: Runde
- [x] **AC-4:** `Tests/release/test-229-6-paare.sh` und der Kopfkommentar der Klasse nennen die Paket-Fälle nicht mehr als Ausnahme; übrig bleibt namentlich der Atem-Fall (Paket mit Atemübung, außerhalb von „Übung plus Programm“) und `ClaudeUebungsauswahlUITests.delivery` (Zufallskennung je Lauf für Rücknahme-Fälle). — Beleg: Runde

## Dialog

### Runde 1
**Adversary:** AC-1/AC-2: Stimmen die Paare mit dem Dienst ueberein? Beweis verlangt, nicht Behauptung.
**Implementierer:** Wegwerf-Postgres (127.0.0.1:54399, Scratchpad, nach Lauf gestoppt). `node --test test/*.test.ts` in server: 1783 pass, 0 fail, 0 skipped. Darin vertrag.test.ts, kette-workout.test.ts (neuer Test `testKettePaketUebungUndProgrammErzeugenDelivery` gruen) und die Gegenprobe ueber alle Paare (package aus der Verfaelschung ausgenommen, vertretbar: Paketname erscheint nicht am Eintrag). Der Test vergleicht beide Lieferungen per normalized mit den Dateien, prueft gleiche packageId claude.schultern-loesen; die Ruecknahme per package liefert genau eine Withdrawal-Lieferung mit packageId; danach melden item_withdraw per itemId fuer Programm UND Uebung "Rücknahme liegt schon bereit" (beide zurueckgezogen).
Code reference: server/test/kette-workout.test.ts:341
**Adversary:** Zufaellig gruen? Programm-Schritt zeigt im Dienst auf die vergebene itemId, nicht die feste.
**Implementierer:** Test setzt die vergebene Kennung per applyChange in den Schritt, prueft Gleichheit mit der gelieferten und ersetzt sie vor dem Vergleich auf die Paar-Kennung. packageOf (write-tools.ts:37) gibt claude.schultern-loesen. Keine Namens- oder itemId-Dublette unter den Workout-Paaren (nur die vorher vorhandene "Kraft zu Hause").
Code reference: server/src/write-tools.ts:37

### Runde 2
**Adversary:** AC-3: Nutzen die drei UI-Faelle beide Lieferungen und Ruecknahme per Paket? (nur Lesen, Bauverbot)
**Implementierer:** launchPaket laedt beide Paare per ChainDelivery.base(), prueft gleiche packageId und Schritt-Verweis, registriert genau eine Ruecknahme withdrawalJSON("packageId"), speist erst die Uebung ein, terminiert, dann das Programm. Alle drei Faelle rufen launchPaket. Die Edit-Variante loescht die Fassung im Teardown, danach Paketruecknahme. Paketname "Schultern lösen" kommt in keinem Programm-/Uebungstext vor, die Negativpruefung "Paketname darf nirgends stehen" bleibt aussagekraeftig. Kategorie-Pruefung abgeschwaecht (nicht leer statt "core"), im Kommentar begruendet. Kettenprobe-Gruppierung funktioniert fuer die neuen Paare wie fuer programm-eigene-uebung. Nicht ausgefuehrt (Bauverbot): Simulatorverhalten unbelegt.
Code reference: LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift:152
**Adversary:** AC-4: Ausnahmeliste korrekt, keine neue Luecke?
**Implementierer:** test-229-6-paare.sh und test-wirkungstabelle.sh: ALLE PRUEFUNGEN BESTANDEN. Das Skript prueft je Ausnahme, dass die Funktion noch ein Literal enthaelt, und je Datei, dass kein Literal ausserhalb liegt; keine neue Ausnahme, nur Begruendungen angepasst; launchPaket enthaelt kein Literal. Befund LOW: veraltete Kommentare in ClaudeUebungsauswahlUITests.swift:22-23 und :127 ("kein Paar mit package, siehe Issue Paar für Paket-Lieferung") widersprechen der Entscheidung; Spec AC-4 verlangt nur Skript und Kopfkommentar der Kennzeichen-Klasse (erfuellt).
Code reference: Tests/release/test-229-6-paare.sh:38

### Runde 3
**Adversary:** Unabhängige Nachprüfung (nur Lesen): vertrag.test.ts unverändert (git diff leer), Zusatzänderungen bewertet. kettendienst.test.ts blendet nur package (Umschlag, nie am Eintrag sichtbar) aus der Gegenprobe aus, why bleibt wie vorher: vertretbar. Kategorie-Lockerung auf nicht leer: schwächer, aber Wortlaut je Wert prüft KettenprobeWorkoutUITests; akzeptabel (LOW). pruefeUebung schließt Blätter: reiner Testcode. Kollision der festen Kennungen mit KettenprobePaareUITests: Teardown löscht bearbeitete Fassung und nimmt per Paket zurück. Kommentar "keine andere Klasse nutzt die Kennungen" ist ungenau, da testAC09_Workouts alle Paare speist (LOW, nur Kommentar).
**Implementierer:** Beweise in green-targeted.txt (Dienst 1783/0, Kennzeichen 6 grün, Kettenprobe grün, Release 24/0).
Code reference: server/test/kettendienst.test.ts:376
Code reference: LeanHealthTimerUITests/KettenprobePaareUITests.swift:217
Code reference: LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift:22

## Herkunft der Vorbedingungen

<!-- vom Prüfer auszufüllen, siehe `precondition_origins.py` -->

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict
**VERIFIED**

Dienst-Tests 1783/0 gruen, Release-Shelltests gruen, UI-Faelle durch Lesen schluessig (nicht ausgefuehrt, Bauverbot). Offen nur LOW: veraltete Kommentare in ClaudeUebungsauswahlUITests.swift.
Code reference: server/test/kette-workout.test.ts:341
Code reference: LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift:152
Code reference: Tests/release/test-229-6-paare.sh:38

## Geprüfte Dateien

- sha256:82dd2f83fb8622d316edb02727f9b74e9d396495b8f06642662db25a9628221a  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- sha256:1a994eb761da1bf2e6569645c4b53d009c6dd1c63a8a97012ff822a5b13b8a06  Tests/release/test-229-6-paare.sh
- sha256:e56e0fc493822f04fc6db87e88562a3db927aa95412afaf3a4166e0b59a1ed18  server/src/write-tools.ts
- sha256:9f1d9fb6eb8c069a22ece90083567a42aa1a46621d62fc49c2ebb2bb990779a0  server/test/kette-workout.test.ts

## Prüfbasis

- base: b1564910cfd920beb12d9614ff58aa0e77ac9370
- blob:ec9dd0d44a6f046858b238cfa73a6f2a2ca80ecc  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- blob:fdaae63f071f8c527c449207ad668adc2417cf41  Tests/release/test-229-6-paare.sh
- blob:96af0ec4767adab1564e15c3f1fcfb713f3bccb2  server/src/write-tools.ts
- blob:df045ab8c4107ccd9ebd96bc43c7f73a0004c301  server/test/kette-workout.test.ts
- fp:fc45488387fdb5d0dc69bd181129ee654733e501c3af55f4f9720caefb622cb6  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- fp:f64cf3192f123dca8ee69e5253a04f23ef9ed9f4cda97b25822258407a171e53  Tests/release/test-229-6-paare.sh
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  server/src/write-tools.ts
- fp:67e5d6a4a214b84f99dce09a757afce55a95c2ba4e415aec4195590b3088cb58  server/test/kette-workout.test.ts

## Verdict
**VERIFIED**

Nachprüfung bestätigt: AC-1 bis AC-4 belegt, kein App-Code, keine neue Abhängigkeit. Nur LOW-Befunde (Kommentar zu Kennungen, lockere Kategorie-Prüfung).
Code reference: server/test/kettendienst.test.ts:376
Code reference: LeanHealthTimerUITests/KettenprobePaareUITests.swift:217
Code reference: LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift:22

## Geprüfte Dateien

- sha256:82dd2f83fb8622d316edb02727f9b74e9d396495b8f06642662db25a9628221a  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- sha256:71013891bf7e1a32d6514723155168f217fae561412ebca224554892ce045083  LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift
- sha256:ec6b45b8823a431a1858d3cbcaaf55d83bd74e390bda4c107684de7bde2c7e26  LeanHealthTimerUITests/KettenprobePaareUITests.swift
- sha256:1a994eb761da1bf2e6569645c4b53d009c6dd1c63a8a97012ff822a5b13b8a06  Tests/release/test-229-6-paare.sh
- sha256:e56e0fc493822f04fc6db87e88562a3db927aa95412afaf3a4166e0b59a1ed18  server/src/write-tools.ts
- sha256:9f1d9fb6eb8c069a22ece90083567a42aa1a46621d62fc49c2ebb2bb990779a0  server/test/kette-workout.test.ts
- sha256:d72b7deb4a523a4079fcae2e5995d2c1a18f8289fba7c8abffbf0c2bf18f8bd8  server/test/kettendienst.test.ts

## Prüfbasis

- base: b1564910cfd920beb12d9614ff58aa0e77ac9370
- blob:ec9dd0d44a6f046858b238cfa73a6f2a2ca80ecc  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- blob:b60a9762ae4f1c3886b33a4379c6012e9976a5de  LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift
- blob:3054ca7bb5102536ff9c77f41e0f0308258742e6  LeanHealthTimerUITests/KettenprobePaareUITests.swift
- blob:fdaae63f071f8c527c449207ad668adc2417cf41  Tests/release/test-229-6-paare.sh
- blob:96af0ec4767adab1564e15c3f1fcfb713f3bccb2  server/src/write-tools.ts
- blob:df045ab8c4107ccd9ebd96bc43c7f73a0004c301  server/test/kette-workout.test.ts
- blob:08bec26794acd977e82cc800d506d5082e28dc03  server/test/kettendienst.test.ts
- fp:fc45488387fdb5d0dc69bd181129ee654733e501c3af55f4f9720caefb622cb6  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- fp:1cb359ac46f292b6c9aea5dc4716ba06b4f02ebe1859b124d16dc0dcf35e1f71  LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift
- fp:097a0c68e5eae39a08c4d763be391a329ed38ca98a87bb987c7e87c72c21bdcf  LeanHealthTimerUITests/KettenprobePaareUITests.swift
- fp:f64cf3192f123dca8ee69e5253a04f23ef9ed9f4cda97b25822258407a171e53  Tests/release/test-229-6-paare.sh
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  server/src/write-tools.ts
- fp:67e5d6a4a214b84f99dce09a757afce55a95c2ba4e415aec4195590b3088cb58  server/test/kette-workout.test.ts
- fp:f7c3e7841039cdb3c791a271c965fb26d6d45242a4100d4d5c5bd8cfec0e2278  server/test/kettendienst.test.ts
