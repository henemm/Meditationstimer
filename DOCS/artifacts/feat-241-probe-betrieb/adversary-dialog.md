# Adversary Dialog — feat-241-probe-betrieb
Spec: docs/specs/features/feature-241-probe-im-betrieb.md
Datum: 2026-12-11 23:28

## Checkliste
- [x] Input: Sätze der Auftragsliste in Alltagssprache; im Gerätelauf Hennings Freigabe und seine Anmeldung.
- [x] Output: Protokolldatei des lokalen Laufs (alle Sätze mit Aufruf und Ergebnis), ausgefülltes Protokoll des Gerätelaufs, Vergleich `overview` vorher/nachher, Meldung an den Tech Lead (Pane `wC:p3Q`) bzw. Issue-Kommentar.
- [x] Side effects: lokal keine. Im Gerätelauf Lieferungen in Hennings App (alle in einem Paket, per `item_withdraw` zurückgenommen), kurze Health-Einträge, eine verbleibende eigene Gewohnheit, Verlauf im Dienst, widerrufbare Anmeldung von Claude Code.
- [x] **AC-1:** `DOCS/probe/auftragsliste.md` enthält je Satz die Lieferart, die erwartete Wirkung in der App und ein Quellpaar aus `Contracts/deliveries/vertrag/` bzw. `Contracts/deliveries/valid/`; alle Pflicht-Lieferarten (Meditation mit Satz und Atem, Workout mit eigener Übung, Karte je Antwortart, Stufenplan, Wochenrhythmus, Erinnerung an drei Inhaltsarten, Ändern, Zurücknehmen) kommen mindestens einmal vor.
- [x] **AC-2:** `Scripts/probe-auftraege.sh` lässt für jeden Satz der Auftragsliste einen Claude-Teilagenten den Werkzeugaufruf aus Werkzeugliste, `INSTRUCTIONS`, `forms` und `catalog` des lokalen Prüfdienstes bauen, schickt ihn per `/test/tool` und schreibt je Satz Aufruf, Annahme oder Ablehnung und Wortlaut in eine Protokolldatei; das Skript nimmt beide rechnerweiten Sperren selbst und löst sie am Ende.
- [x] **AC-3:** Nach dem Gerätelauf stimmt `overview` mit dem Stand davor überein, bis auf genau eine zusätzliche eigene Gewohnheit (`own +1`) aus der zurückgenommenen Gewohnheit von Claude; gespielte Probe-Einheiten dauern 1 bis 2 Minuten, ihre Health-Einträge und der Dienst-Verlauf (`history`, `deliveries`) bleiben ausdrücklich erlaubt, und `DOCS/probe/geraetelauf.md` nennt diese Reste in einer Vorabliste für den PO, bevor er sein Wort gibt.
- [x] **AC-4:** Der Gerätelauf spielt 4 bis 5 Sätze (Meditation, Workout, Karte, Erinnerung, Zurücknehmen) über den Connector am Betrieb durch; die Lieferungen erscheinen auf Hennings iPhone ohne Zutun, je Bereich (Meditation, Workout, Gewohnheiten) wird eine gestartet; belegt sind: eine Mitteilung erscheint zur gesetzten Uhrzeit und öffnet beim Antippen den gemeinten Inhalt, der Sperrbildschirm zeigt während der Meditation Abschnitt und Restzeit, Glocke und Schlussgong sind zu hören. Der Gerätebuild ist vorher gebaut und die Signatur geprüft; Installation und erster Satz folgen in derselben Nachricht nach Hennings Wort.
- [x] **AC-5:** Rückweg: `delivery_status` meldet für jede Lieferung des Gerätelaufs „ist in der App“, und `history` zeigt die gespielten Einheiten (Meditation, Workout) sowie die Antwort auf die Karte; im lokalen Lauf (AC-2) gilt dasselbe für jede angenommene Lieferung, soweit der Prüfdienst ohne App eine Bestätigung kennt, sonst steht „liegt bereit“ mit Begründung im Protokoll.
- [x] **AC-6:** `DOCS/probe/protokoll-vorlage.md` gibt je Satz und je Zusatzprüfung feste Felder vor (Satz, gebauter Aufruf, Ergebnis, Zeitpunkt in Ortszeit mit Zone, Wirkung, Beleg als Bild oder Statusantwort, Befund); lokaler Lauf und Gerätelauf füllen dieselbe Vorlage, und ein Abschlusskommentar in Issue #241 führt je Auftrag Ergebnis und Beleg und nennt offen, was auch hier nicht belegbar war (mindestens #267 D5).
- [x] **AC-7:** `Tests/release/test-241-probe.sh` prüft die Auftragsliste gegen die Pflicht-Lieferarten und gegen die vorhandenen Quellpaare und endet mit Exit-Code ungleich 0, sobald eine Lieferart fehlt oder ein Quellpaar nicht existiert.
- [x] **AC-8:** Der Gerätelauf prüft zusätzlich (a) die Leiter der Erinnerungen nach „erledigt“ (#243), (b) das Verhalten nahe 60 von 64 geplanten Mitteilungen, (c) Gewohnheits-Antwort geben und die App sofort verlassen: `history` zeigt die Antwort innerhalb der Frist; ein erwartetes Budget-Ergebnis (mehr als 6 Claude-Erinnerungen) wird als erwartete Ablehnung, nicht als Fehler geführt.

## Dialog

### Runde 1
**Adversary:** Suite `bash Tests/release/test-241-probe.sh` und `Scripts/release-test-lauf.sh` darauf: 25 OK, 0 FAIL, Exit 0. Rote Gegenproben mit PROBE_LISTE (Art entfernt, Art ersetzt, Quellpaar fehlt, Quellpaar mit Suffix, Pfad-Traversal, Substring-Art, unbekannte Art, leere/fehlende Datei): jeweils Exit 1 mit FAIL. AC-1 und AC-7 halten. Sperrfreigabe mit Wegwerf-Sperren und Ersatz-Hilfsteil (Python-Treiber, echte Signale): Exit 0/1/7 (Exit 7 wird Exit 2), SIGINT 130, SIGHUP 129, SIGTERM 143: beide Sperren danach weg, kein verwaister Kindprozess. Fremde Heavy-Sperre belegt: Lauf wartet, SIGTERM beim Warten, fremde Sperre bleibt stehen. Fremde Loose-Sperre belegt: eigene Heavy wird freigegeben, fremde Loose bleibt. Die echten /tmp-Sperren wurden nicht angefasst (sie gehoeren einer fremden Sitzung).
**Implementierer:** (nicht gelesen, Auftrag war spec-nur)

### Runde 2
**Adversary:** release-test-lauf.sh: OK+FAIL+Exit0 gibt Exit 1; nur OK mit Exit 3 gibt M=1 und Exit 3; ohne Ergebniszeilen Exit 1; fehlendes Testskript (127) gibt M=1; CRLF und FAIL auf stderr werden gezaehlt; ohne Argument Exit 2. Rot wird nie gruen. Auswertung Satz 14 statisch: `item_withdraw` (server/src/write-tools.ts, withdrawLocked) liefert bei nicht abgeholter Lieferung `{state:"withdrawn", superseded:[id]}` ohne deliveryId, unbekannte itemId wird abgelehnt; der Zweig im Hilfsteil zaehlt genau das als Wirkung. Korrektur schluessig, aber zu grob (F001); Neulauf mit Modell steht aus (F002). Gerätelaufplan gegen Spec: Eingangsbedingung (#267 D4, #262, voller Kettenprobenlauf), Hennings Wort, Vorabliste vor dem Wort, D5 ausgenommen, Rücknahme, overview mit waiting==0 vorhanden; Zusatzprüfungen zu vage (F003).

### Runde 2 (Nachprüfung nach Änderungen)
**Adversary:** F001: `inhaltPruefen` prüft je Art Werkzeug, Form (Antwortart, Rhythmus, Abschnitte, Stufen) und Ziel (Erinnerung auf Kennung aus dem Register, Ändern auf die Erinnerung der Meditation, Rücknahme nur der Notiz-Karte; fremde Rücknahme ist Befund). Mehrzügig bis ZUEGE. Behoben. F002: Protokoll hat 14 Befunde "erwartet", keine Abweichung, Lauf-Ausgabe Exit 0. F003: geraetelauf.md nennt Rechenregel 60/64, Leiter K, Frist 30 s, Verfahren; behoben. F004 behoben. F005: Test-Gegenprobe mit gefälschter Zeile "Executed 5 tests": wird zu "Executed: 5", nur die eigene Schlusszeile zählt; behoben. F006 (Spec eingefroren): Z. 35 unverändert, Changelog-Zeile vom 2026-12-12 stellt klar; als gelöst gewertet. Neu: Grenzen aus #267 D4 (Health nur ansehen, Berechtigungen nicht ändern) in geraetelauf.md und protokoll-vorlage.md vorhanden. Erneut: Selbsttest 25 OK, Signalfreigabe INT 130 und TERM 143 mit Wegwerf-Sperren, Sperren danach weg.

## Befunde

Finding F007: Severity LOW, Category edge_case. Beschreibung: Satz 12 prüft nur, dass `item_update` die Erinnerung aus erinnerung-meditation trifft, nicht die neue Uhrzeit 07:00. Spec AC-2 (Wirkung laut Liste). Abhilfe: Uhrzeit im Argument prüfen.
Code reference: server/test/probe/auftraege.ts:196

Finding F008: Severity LOW, Category edge_case. Beschreibung: Budget-Satz verlangt nur mindestens eine Budget-Ablehnung und keine andere; die Zahl 3 angenommen wird nicht erzwungen. Abhilfe: angenommen == 3 prüfen.
Code reference: server/test/probe/auftraege.ts:289

Finding F009: Severity LOW, Category anti_pattern. Beschreibung: Spec Z. 35 enthält weiter die inzwischen falsche Aussage; durch Changelog der eingefrorenen Spec ausreichend klargestellt.
Code reference: docs/specs/features/feature-241-probe-im-betrieb.md:127

Finding F010: Severity LOW, Category edge_case. Beschreibung: Release-Lauf präfixiert Zeilen mit "│ ", ein Tor mit zeilenbezogenem Muster für OK/FAIL ohne Anker wäre nicht betroffen; Zählung läuft aus unveränderter Ausgabe. Kein Mangel, nur Hinweis.
Code reference: Scripts/release-test-lauf.sh:34

## Confirmations

Confirmation: AC-1.
Code reference: DOCS/probe/auftragsliste.md:19 14 Sätze, alle Pflichtarten, Quellpaare existieren (Selbsttest). CONFIRMED.
Confirmation: AC-2.
Code reference: Scripts/probe-auftraege.sh:62 Sperren selbst genommen und bei jedem Ende gelöst (Signaltests). Hilfsteil baut je Satz per Teilagent. Teilweise: Satz-14-Neulauf offen. CONFIRMED mit F001/F002.
Confirmation: AC-3.
Code reference: DOCS/probe/geraetelauf.md:36 Vorabliste vor dem Wort, own +1, Vergleich bei waiting == 0. CONFIRMED (Plan).
Confirmation: AC-4.
Code reference: DOCS/probe/geraetelauf.md:56 4 bis 5 Sätze, Sperrbildschirm, Glocke, Mitteilung, Build/Signatur. CONFIRMED (Plan).
Confirmation: AC-5.
Code reference: server/test/probe/auftraege.ts:155 Lokal "liegt bereit" mit Begründung; Gerät: delivery_status/history im Plan. CONFIRMED.
Confirmation: AC-6.
Code reference: DOCS/probe/protokoll-vorlage.md:20 Alle Felder, Zeitpunkt mit Zone, Abschluss mit D5. CONFIRMED.
Confirmation: AC-7.
Code reference: Tests/release/test-241-probe.sh:216 Rot bei jeder Gegenprobe. CONFIRMED.
Confirmation: AC-8.
Code reference: DOCS/probe/geraetelauf.md:71 Vorhanden, aber vage (F003). AMBIGUOUS.
Confirmation: Input/Output/Side-effects.
Code reference: Scripts/release-test-lauf.sh:30 Zählt ehrlich, Rot nie grün. CONFIRMED.


## Abdeckung

Code reference: DOCS/probe/protokoll-vorlage.md:20
Code reference: DOCS/probe/protokoll-lokal.md:589
Code reference: Scripts/probe-auftraege.sh:62
Code reference: Scripts/release-test-lauf.sh:30
Code reference: server/test/probe/auftraege.ts:191
Code reference: Tests/release/test-241-probe.sh:216
Code reference: DOCS/probe/auftragsliste.md:19
Code reference: DOCS/probe/geraetelauf.md:91
Code reference: DOCS/probe/protokoll-vorlage.md:41
Code reference: docs/specs/features/feature-241-probe-im-betrieb.md:35

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Tests: 25 passed, 0 failed, 0 übersprungen. Regressionen: keine. Offen nur LOW: F007 bis F010. Tests: Selbsttest 25 OK.

## Geprüfte Dateien

- sha256:7cf33a91b6ecb91c18bc432f140f2d35273fbb81396517eb0ae3943483c0d90e  DOCS/probe/auftragsliste.md
- sha256:8690042faca9cc995309862a8acbe1272d139b09946d6a062e89129fc9309853  DOCS/probe/geraetelauf.md
- sha256:f5af9f3c0dc7d5636b8c47bd1f7a53fb40b686b6fa8ee22c4d2ac4855af0a33e  DOCS/probe/protokoll-lokal.md
- sha256:6158e8ddfd99701058c623b627b64dee9931327faa60ff0b5d566510a6e5980e  DOCS/probe/protokoll-vorlage.md
- sha256:a974eee24e952718c847935f976404dbbbb9fed6a75f2fcd07aff0431f835baa  Scripts/probe-auftraege.sh
- sha256:17896cb56b967b7bd12aa0d0cd6f2f57b9310f82dbe0d110bccc46bfa0e175bd  Scripts/release-test-lauf.sh
- sha256:ec605779c2ab09dc70feb9288d2bb4b7698c691acd27de95f9001aec81aa2d12  Tests/release/test-241-probe.sh
- sha256:66894cdb03eb8dad2e72dce06acc8432e1f9fce21f4c8ef946655026ee890698  docs/specs/features/feature-241-probe-im-betrieb.md
- sha256:1a1805bc1733d71965f642e0b90d6abfe348ad32ce8486d8922565cf09069be6  server/test/probe/auftraege.ts

## Prüfbasis

- base: 126834487fe7e5af918ffebddbe7865892e2a2a0
- blob:d855a7d4ccbdb93a1accac4f639cc4f23bcb1e0d  DOCS/probe/auftragsliste.md
- blob:2ddad29494471c699b94436d9dee64f8cf0c782e  DOCS/probe/geraetelauf.md
- blob:6d6c7d5e1dacbd25050f601f1f2c7872d01c842a  DOCS/probe/protokoll-lokal.md
- blob:b4e1fa517fe5909a636ce1a535692c60aa9d37d9  DOCS/probe/protokoll-vorlage.md
- blob:67d136dc6abf7bc56f88db5a82f40c5142571322  Scripts/probe-auftraege.sh
- blob:159f0abff28da3f4191e66e78614005107253cbd  Scripts/release-test-lauf.sh
- blob:831e9a9ad69747b845e56b79c4482ec8fd7e6b75  Tests/release/test-241-probe.sh
- blob:0f582ad0c0444c0df3b5eee108aca08a19297293  docs/specs/features/feature-241-probe-im-betrieb.md
- blob:156dc38ceafaaebb3506281c62428ccbe48bf05a  server/test/probe/auftraege.ts
- fp:d5f7958b8d1d3659f53ee2978eefe17e86d71ad59d58e0bee5a4c0d6c4dd11f0  DOCS/probe/auftragsliste.md
- fp:a93a5e5c731fed953c06a3c8e948ab2ca9c7d526622f2a519e584fc538cc0c62  DOCS/probe/geraetelauf.md
- fp:b03e6f670350b3b70851df9db1880c454c783186cfb229ef7666a2777967698d  DOCS/probe/protokoll-lokal.md
- fp:97a8064752bf04169e144987f7b1453b516fe76b11070636f4b8dfe4e7f5fdb6  DOCS/probe/protokoll-vorlage.md
- fp:857cb8e644c1ff882fa41e388fd7f91ff0a3488cb89ad05471f75051f2043336  Scripts/probe-auftraege.sh
- fp:3d5f7ff51463bd8c3ff7e5903c90366c27332ca6e260b8e2444997ff983ef403  Scripts/release-test-lauf.sh
- fp:6b8c63a87adde73255444def89c77b76efa722c62ee1b4006779dc2d77f8374b  Tests/release/test-241-probe.sh
- fp:e12ae0356c2a29bc3da9fd423cf33c1f38714593d0cf728652fd7c5f69662bd7  docs/specs/features/feature-241-probe-im-betrieb.md
- fp:e0e14dd87f6d804bca0fc0f7368f1148c789307365c8932463dd87408b22e4a3  server/test/probe/auftraege.ts

## Geprüfte Dateien

- sha256:7cf33a91b6ecb91c18bc432f140f2d35273fbb81396517eb0ae3943483c0d90e  DOCS/probe/auftragsliste.md
- sha256:8690042faca9cc995309862a8acbe1272d139b09946d6a062e89129fc9309853  DOCS/probe/geraetelauf.md
- sha256:f5af9f3c0dc7d5636b8c47bd1f7a53fb40b686b6fa8ee22c4d2ac4855af0a33e  DOCS/probe/protokoll-lokal.md
- sha256:6158e8ddfd99701058c623b627b64dee9931327faa60ff0b5d566510a6e5980e  DOCS/probe/protokoll-vorlage.md
- sha256:a974eee24e952718c847935f976404dbbbb9fed6a75f2fcd07aff0431f835baa  Scripts/probe-auftraege.sh
- sha256:17896cb56b967b7bd12aa0d0cd6f2f57b9310f82dbe0d110bccc46bfa0e175bd  Scripts/release-test-lauf.sh
- sha256:ec605779c2ab09dc70feb9288d2bb4b7698c691acd27de95f9001aec81aa2d12  Tests/release/test-241-probe.sh
- sha256:66894cdb03eb8dad2e72dce06acc8432e1f9fce21f4c8ef946655026ee890698  docs/specs/features/feature-241-probe-im-betrieb.md
- sha256:1a1805bc1733d71965f642e0b90d6abfe348ad32ce8486d8922565cf09069be6  server/test/probe/auftraege.ts

## Prüfbasis

- base: 126834487fe7e5af918ffebddbe7865892e2a2a0
- blob:d855a7d4ccbdb93a1accac4f639cc4f23bcb1e0d  DOCS/probe/auftragsliste.md
- blob:2ddad29494471c699b94436d9dee64f8cf0c782e  DOCS/probe/geraetelauf.md
- blob:6d6c7d5e1dacbd25050f601f1f2c7872d01c842a  DOCS/probe/protokoll-lokal.md
- blob:b4e1fa517fe5909a636ce1a535692c60aa9d37d9  DOCS/probe/protokoll-vorlage.md
- blob:67d136dc6abf7bc56f88db5a82f40c5142571322  Scripts/probe-auftraege.sh
- blob:159f0abff28da3f4191e66e78614005107253cbd  Scripts/release-test-lauf.sh
- blob:831e9a9ad69747b845e56b79c4482ec8fd7e6b75  Tests/release/test-241-probe.sh
- blob:0f582ad0c0444c0df3b5eee108aca08a19297293  docs/specs/features/feature-241-probe-im-betrieb.md
- blob:156dc38ceafaaebb3506281c62428ccbe48bf05a  server/test/probe/auftraege.ts
- fp:d5f7958b8d1d3659f53ee2978eefe17e86d71ad59d58e0bee5a4c0d6c4dd11f0  DOCS/probe/auftragsliste.md
- fp:a93a5e5c731fed953c06a3c8e948ab2ca9c7d526622f2a519e584fc538cc0c62  DOCS/probe/geraetelauf.md
- fp:b03e6f670350b3b70851df9db1880c454c783186cfb229ef7666a2777967698d  DOCS/probe/protokoll-lokal.md
- fp:97a8064752bf04169e144987f7b1453b516fe76b11070636f4b8dfe4e7f5fdb6  DOCS/probe/protokoll-vorlage.md
- fp:857cb8e644c1ff882fa41e388fd7f91ff0a3488cb89ad05471f75051f2043336  Scripts/probe-auftraege.sh
- fp:3d5f7ff51463bd8c3ff7e5903c90366c27332ca6e260b8e2444997ff983ef403  Scripts/release-test-lauf.sh
- fp:6b8c63a87adde73255444def89c77b76efa722c62ee1b4006779dc2d77f8374b  Tests/release/test-241-probe.sh
- fp:e12ae0356c2a29bc3da9fd423cf33c1f38714593d0cf728652fd7c5f69662bd7  docs/specs/features/feature-241-probe-im-betrieb.md
- fp:e0e14dd87f6d804bca0fc0f7368f1148c789307365c8932463dd87408b22e4a3  server/test/probe/auftraege.ts
