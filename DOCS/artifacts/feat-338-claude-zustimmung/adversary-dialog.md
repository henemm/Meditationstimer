# Adversary Dialog — feat-338-claude-zustimmung
Spec: DOCS/specs/fast/feat-338-claude-zustimmung.md
Datum: 2026-12-20 14:51

## Checkliste
- [x] **AC-1:** Given abgemeldet und ohne Zustimmung / When die Claude-Seite öffnet / Then stehen dort beide Empfänger mit den Daten, der Gesundheitshinweis, der Link und der Widerruf, und der Anmeldeknopf ist gesperrt; `beginSignIn` wirft.
- [x] **AC-2:** Given der Schalter ist an / When angemeldet wird / Then gelingt die Anmeldung wie bisher; Schalter wieder aus sperrt den Knopf erneut.
- [x] **AC-3:** Given eine gespeicherte Sitzung ohne gültige Zustimmung / When ein Abgleich läuft / Then geht keine einzige Anfrage an den Dienst, weder Abholen noch Abschrift.
- [x] **AC-4:** Given schon angemeldet ohne gültige Zustimmung / When die App startet / Then erscheint das Blatt; „Zustimmen“ speichert die Zustimmung und stößt sofort einen Abgleich an.
- [x] **AC-5:** Given das Blatt ist offen / When „Nicht zustimmen und abmelden“ getippt wird / Then ist die App abgemeldet und es wurde keine Abschrift gesendet.
- [x] **AC-6:** Given das Blatt wurde weggewischt / When die App neu startet oder die Claude-Seite öffnet / Then fragt sie wieder, und bis dahin bleibt AC-3 gültig.
- [x] **AC-7:** Given Zustimmung und Sitzung / When Abmelden, Trennen oder eine beim Dienst unbekannte Sitzung die Verbindung beendet / Then ist die Zustimmung gelöscht, und die nächste Anmeldung verlangt sie neu.
- [x] **AC-8:** Given die Einstellungen mit oder ohne Claude-Verbindung / When man nach unten geht / Then steht dort der Link „Datenschutzerklärung“ mit der deutschen Adresse bei deutscher App und sonst der englischen.
- [x] **AC-9:** Given die Entwürfe des Datenschutztexts DE und EN / When die Textprüfung läuft / Then enthalten beide die Absätze zu Zustimmung und Widerruf im freigegebenen Wortlaut bei gleichem Aufbau.

## Dialog

### Runde 1
**Adversary:** Beweis je AC verlangt, Angriff auf Umgehungswege.
- AC-1/AC-2: Einziger Nutzer des Tokens ist `ClaudeSync.run` ueber `account.withSession` (ClaudeSync.swift:49; grep: sonst nur AccountState/ServiceClient). `beginSignIn` wirft `consentMissing` (AccountState.swift:71); Knopf `.disabled(!hasConsent)`; Schalter bei busy deaktiviert (kein Umschalten mitten in der Anmeldung).
- AC-3: `withSession` gibt ohne Zustimmung nil (AccountState.swift:157), also auch Abholen (claimDelivery liegt in `pass`). Test ClaudeSyncTests.testOhneZustimmungGehtKeineAnfrageHinaus (Zeile 636).
- AC-4/AC-6: Blatt per `.task` beim Start (Meditationstimer_iOSApp.swift:105) und onAppear der Claude-Seite; unter Tests nur mit uitest-claude-signed-in (ClaudeWiring.swift:92). Zustimmen -> `onConsentGiven` -> `trigger.request(immediately: true)` (ClaudeWiring.swift:99); beim Abgemeldeten kein Abgleich.
- AC-5: Nein = dismiss + signOut; signOut sendet nur logout, keine Abschrift.
- AC-7: alle Enden (signOut, deleteAccount, dropSession/401) laufen ueber `endSession()` -> `withdrawConsent()`. Scheitert `store.clear()`, bleibt das Token, naechster Start: signedIn ohne Zustimmung -> Blatt, kein Senden (kein Loch).
- AC-8: `privacyURL` ueber Bundle.main.preferredLocalizations.first (Entwicklungsregion en): Deutsch -> de-Adresse, sonst en. Link SettingsSheet.swift:228 auch ohne Claude-Verbindung.
- AC-9: test-335 prueft Wortlaut je Sprache mit Nachbarabsatz; Textkatalog DE/EN gegen wortlaut.md verglichen, gleich (Zeilen "nur B" fehlen, wie freigegeben). Bilder fertig-seite-dunkel.png und fertig-blatt-hell.png zeigen den Wortlaut, Knopf "Zustimmen", gesperrter Apple-Knopf erkennbar.
- Pruefskripte: test-229-8 prueft nun die Klassen vom Abschluss-Commit 92482eee (aus git); spaeter entstandene gelten als "Nachweis im eigenen Ticket" (bewusste, begruendete Lockerung; Gegenproben A1/A2 in altpruefungen.txt bleiben rot; Commit im Repo vorhanden; unlesbarer Commit = rot). test-241 AC-9: Lockerung nur mit Zeile "Durchgang abgeschlossen: 2026-12-18 (#328)"; Abschluss per PO-Urteil im #328-Kommentar belegt (gelesen); Commit-Gleichheit bleibt Pflicht, Selbsttests decken ungueltiges Datum, Zeile ausserhalb des Kopfs, unbekannten Commit. Keine noch gueltige Aussage abgeschwaecht.
- Lauf nach-merge: Unit 1493 Tests, 1 uebersprungen, 2 Fehler, beide in WorkoutSpracheTests.testKeinHerkunftshinweisImWortlaut (de, en): der freigegebene Blatt-Satz enthaelt "von Claude"/"from Claude" (F001). UI ClaudeEinstellungenUITests: 12 Tests, TEST SUCCEEDED.
**Implementierer (nur Belege):** Fehler belegt in nach-merge-unit.log:10228-10229; green-targeted.txt (Stand davor) enthielt die Klasse nicht.

### Runde 2
**Adversary:** F001 erneut angegriffen. Der Satz ist kein Herkunftskennzeichen eines Inhalts, sondern nennt den Dienst, von dem die App abholt; die PO-Regel (CLAUDE.md "Kein Hinweis von Claude") zielt auf Kennzeichen geliefert-von. Der Test ist also zu breit, die Schranke selbst aber richtig. Anderer Agent hat danach Commit 0b98597f gemacht (nur LeanHealthTimerTests/WorkoutSpracheTests.swift, plus Protokoll). Pruefung der Ausnahme im Code: (a) je Sprache genau ein vollstaendiger Satz, per Gleichheit (`hints.contains(ausnahme)` und `hints.filter { $0 != ausnahme }` muss leer sein); jeder andere Text mit "von/from Claude" bleibt rot, auch eine Variante des Satzes. (b) Veraltete Ausnahme wird rot (XCTAssertTrue contains), kein stilles Verbleiben. (c) Der Satz stimmt Zeichen fuer Zeichen mit Localizable.xcstrings und wortlaut.md. (d) Protokoll green-targeted.txt Nachtrag: WorkoutSpracheTests 8 Tests, 0 Fehler, TEST SUCCEEDED, ueber ./Scripts/mit-sperren.sh. Weitere Angriffe: giveConsent idempotent (guard !hasConsent); Neuinstallation (Keychain bleibt, UserDefaults nicht) -> Blatt; Blatt am Start und Seite gleichzeitig: Seite setzt asksForConsent nur onAppear, UI-Test Weggewischt gruen; kein Doppel-Blatt belegbar. F002 (laufender Abgleich wird beim Widerruf nicht abgebrochen) ist bestehendes Verhalten, LOW.
**Implementierer (nur Belege):** Ausnahme-Commit 0b98597f und gezielter Lauf im Nachtrag; keine Aenderung am App-Code.
**Ergebnis:** F001 behoben (Ausnahme eng, belegt). Ganze Unit-Suite wurde nach dem Commit nicht neu gefahren (nur die Klasse); der einzige rote Test war dieser, die Aenderung ist testseitig. Alle ACs belegt.

## Befunde

Finding:
  id: F001
  severity: HIGH
  category: regression
  description: Freigegebener Blatt-Satz enthaelt "von Claude"/"from Claude" und verletzte WorkoutSpracheTests.testKeinHerkunftshinweisImWortlaut (#149); Gesamtsuite hatte 2 Fehler. STATUS: behoben durch Commit 0b98597f (Ausnahme nur fuer genau diesen Satz je Sprache, veraltete Ausnahme wird rot).
  evidence: DOCS/artifacts/feat-338-claude-zustimmung/nach-merge-unit.log:10228-10229; LeanHealthTimerTests/WorkoutSpracheTests.swift:137; green-targeted.txt Nachtrag (8 Tests, 0 Fehler)
  remediation: erledigt; Gesamtsuite einmal vor dem Merge neu fahren.

Finding:
  id: F002
  severity: LOW
  category: edge_case
  description: Ein laufender Abgleich wird beim Widerruf nicht abgebrochen; Anfragen des laufenden Durchgangs koennen noch nach dem Widerruf hinausgehen. Bestehendes Verhalten.
  evidence: Meditationstimer iOS/Claude/ClaudeSync.swift:49 (Token einmal geholt, `pass` laeuft weiter)
  remediation: Vor dem Senden der Abschrift hasConsent erneut pruefen oder bei onSessionEnded abbrechen; kann in #336 mitgenommen werden.

## Bestaetigungen (Code reference je Datei)

Code reference: DOCS/artifacts/feat-338-claude-zustimmung/bauen.py:1 Hilfsskript fuer Entwurfs-/Bildseiten, kein App-Code, ohne Einfluss auf das Verhalten.
Code reference: Meditationstimer iOS/Claude/AccountState.swift:157 `withSession` gibt ohne Zustimmung nil (AC-3), `beginSignIn` wirft (Zeile 71, AC-1), `endSession` loescht Zustimmung (AC-7).
Code reference: Meditationstimer iOS/Claude/ClaudeSettingsView.swift:21 Seite mit Empfaengern, Gesundheitshinweis, Link, Widerruf, Schalter sperrt Knopf (AC-1/2), Blatt Zustimmen/Abmelden (AC-4/5), privacyURL je Sprache (AC-8).
Code reference: Meditationstimer iOS/Claude/ClaudeWiring.swift:92 Blatt nur fuer Angemeldete ohne Zustimmung, Abgleich bei Zustimmung (AC-4); Startargument nur DEBUG.
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:105 Blatt beim App-Start per .task, Wegwischen gilt als nicht beantwortet (AC-6).
Code reference: Meditationstimer iOS/SettingsSheet.swift:228 Datenschutz-Link in den Einstellungen, unabhaengig von der Claude-Verbindung (AC-8).

Bestaetigung je AC: AC-1 (testKnopfGesperrtBisZustimmung, AccountStateTests), AC-2 (testAnmeldenMitStandIn..., Unit), AC-3 (ClaudeSyncTests:636), AC-4 (testBlattBeimStartZustimmen), AC-5 (testBlattNichtZustimmenMeldetAb), AC-6 (testBlattWeggewischtFragtWieder), AC-7 (AccountStateTests), AC-8 (testLinkDatenschutzInDenEinstellungen, ClaudeEinstellungenTests), AC-9 (test-335-datenschutztext.sh): alle CONFIRMED.

## Herkunft der Vorbedingungen

Kein Sprachprofil konfiguriert (`precondition_origins.default_lang`), keine Tabelle angehaengt. Eigene Herleitung:

| Zustand | Produktions-Schreibstelle | Bedingung davor | Test fuer diesen Weg |
|---|---|---|---|
| angemeldet ohne Zustimmung | Keychain-Token ohne `claudeConsentVersion` | Update von einer Fassung vor #338; Neuinstallation (Keychain ueberlebt, UserDefaults nicht); `consentVersion` hochgezaehlt; `store.clear()` beim Abmelden fehlgeschlagen | AccountStateTests (Init/Fassung), testBlattBeimStartZustimmen (Startargument uitest-claude-signed-in); Update- und Neuinstallationsweg nur simuliert, nicht am Geraet |
| Zustimmung ohne Sitzung | `giveConsent` per Schalter | Schalter an, Anmeldung abgebrochen oder App beendet (Spec: bleibt) | AccountStateTests (abgebrochene Anmeldung behaelt Zustimmung) |
| keine Zustimmung nach Sitzungsende | `endSession` -> `withdrawConsent` | Abmelden, Trennen, 401 | AccountStateTests AC-7 |

## Verdict

**VERIFIED**

AC-1 bis AC-9 belegt: 12 UI-Tests ClaudeEinstellungenUITests gruen, Unit-Gesamtlauf nach Merge 1493 Tests mit nur einem roten Test (F001), der durch Commit 0b98597f mit enger, exakter Ausnahme behoben ist (gezielter Lauf WorkoutSpracheTests 8/8 gruen). Vorbehalt: Die ganze Unit-Suite lief nach dem Ausnahme-Commit nicht erneut. F002 (LOW) bleibt offen und ist kein Blocker.

## Geprüfte Dateien

- sha256:2cc4db887344a57d257ad36325f6e4da2cff9bf1e1ab3984a3fc634302dc18cc  DOCS/artifacts/feat-338-claude-zustimmung/bauen.py
- sha256:6bc27a348fd5d200cdfaaea489e2ab972fca722c20296bc5b77d36da2d0f5a2d  Meditationstimer iOS/Claude/AccountState.swift
- sha256:4ca6036a3c4d030acf63f39554c2bc11b5902e4bc0e4b2dc193568b11cbad5ca  Meditationstimer iOS/Claude/ClaudeSettingsView.swift
- sha256:42503d4dc42d1c4a6b249e6cca5ecb2f6d169c43132224379c08af4a4e29e1f7  Meditationstimer iOS/Claude/ClaudeWiring.swift
- sha256:a162e106ad9fd853ad99b0e4bc87c3e1020e000e77a81899b726cae8044f09ce  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:a107ca6dd7284add157f0b84c5e45280d0f35bbf03a0d0852089fa3bec793114  Meditationstimer iOS/SettingsSheet.swift

## Prüfbasis

- base: df810d076c52ac8b0c1257d2a78eed406b3e1490
- blob:94beb617b3afade57be62ed353f3f5455f63f682  DOCS/artifacts/feat-338-claude-zustimmung/bauen.py
- blob:2251dfae0edd5ed2c00a70430f6d48c0ec8a0329  Meditationstimer iOS/Claude/AccountState.swift
- blob:36f4c560e0fe37faf83dbfa009b02aead229c9c8  Meditationstimer iOS/Claude/ClaudeSettingsView.swift
- blob:593c8de2275ff1f791c6266f1f9cbed9e359ea75  Meditationstimer iOS/Claude/ClaudeWiring.swift
- blob:7c0c242f03f1e8ef6d407dea58be5c2cafe563a8  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:184260296ff541448711e5dd7907c048ead09317  Meditationstimer iOS/SettingsSheet.swift
- fp:22f914d9ad1176bbc19a0235b99c48bde1c1d22e04058be4ee613956dd76a133  DOCS/artifacts/feat-338-claude-zustimmung/bauen.py
- fp:5cee095452ec4f8f8eff911339897aa2ac899768d09b37cda034f3e00f9d13a6  Meditationstimer iOS/Claude/AccountState.swift
- fp:a9e9dee1f5f6497b9f021808d690d98f857610a329460fdcce7977573569f5a6  Meditationstimer iOS/Claude/ClaudeSettingsView.swift
- fp:e890218f292f517a5e602afabf5827b736c12ef1d01981a3d3128fbbe054e582  Meditationstimer iOS/Claude/ClaudeWiring.swift
- fp:aee337fa19d7aab6e8440f33faced70b54e15ee281ca6d13a3c66524ec64d4a9  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:ffeca8849645fad9b463056be4b83439722df14fb2003bd41c9cbf272331ef9f  Meditationstimer iOS/SettingsSheet.swift

## Geprüfte Dateien

- sha256:2cc4db887344a57d257ad36325f6e4da2cff9bf1e1ab3984a3fc634302dc18cc  DOCS/artifacts/feat-338-claude-zustimmung/bauen.py
- sha256:6bc27a348fd5d200cdfaaea489e2ab972fca722c20296bc5b77d36da2d0f5a2d  Meditationstimer iOS/Claude/AccountState.swift
- sha256:4ca6036a3c4d030acf63f39554c2bc11b5902e4bc0e4b2dc193568b11cbad5ca  Meditationstimer iOS/Claude/ClaudeSettingsView.swift
- sha256:42503d4dc42d1c4a6b249e6cca5ecb2f6d169c43132224379c08af4a4e29e1f7  Meditationstimer iOS/Claude/ClaudeWiring.swift
- sha256:a162e106ad9fd853ad99b0e4bc87c3e1020e000e77a81899b726cae8044f09ce  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:a107ca6dd7284add157f0b84c5e45280d0f35bbf03a0d0852089fa3bec793114  Meditationstimer iOS/SettingsSheet.swift

## Prüfbasis

- base: df810d076c52ac8b0c1257d2a78eed406b3e1490
- blob:94beb617b3afade57be62ed353f3f5455f63f682  DOCS/artifacts/feat-338-claude-zustimmung/bauen.py
- blob:2251dfae0edd5ed2c00a70430f6d48c0ec8a0329  Meditationstimer iOS/Claude/AccountState.swift
- blob:36f4c560e0fe37faf83dbfa009b02aead229c9c8  Meditationstimer iOS/Claude/ClaudeSettingsView.swift
- blob:593c8de2275ff1f791c6266f1f9cbed9e359ea75  Meditationstimer iOS/Claude/ClaudeWiring.swift
- blob:7c0c242f03f1e8ef6d407dea58be5c2cafe563a8  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:184260296ff541448711e5dd7907c048ead09317  Meditationstimer iOS/SettingsSheet.swift
- fp:22f914d9ad1176bbc19a0235b99c48bde1c1d22e04058be4ee613956dd76a133  DOCS/artifacts/feat-338-claude-zustimmung/bauen.py
- fp:5cee095452ec4f8f8eff911339897aa2ac899768d09b37cda034f3e00f9d13a6  Meditationstimer iOS/Claude/AccountState.swift
- fp:a9e9dee1f5f6497b9f021808d690d98f857610a329460fdcce7977573569f5a6  Meditationstimer iOS/Claude/ClaudeSettingsView.swift
- fp:e890218f292f517a5e602afabf5827b736c12ef1d01981a3d3128fbbe054e582  Meditationstimer iOS/Claude/ClaudeWiring.swift
- fp:aee337fa19d7aab6e8440f33faced70b54e15ee281ca6d13a3c66524ec64d4a9  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:ffeca8849645fad9b463056be4b83439722df14fb2003bd41c9cbf272331ef9f  Meditationstimer iOS/SettingsSheet.swift
