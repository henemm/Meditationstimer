# Context: fix-286-stufenplan-breite (#286)

## Request Summary
Läuft auf „Heute“ ein Plan über 30 Tage, ragt die Reihe der Tagespunkte rechts aus dem Bildschirm und die Seite lässt sich seitlich schieben. Danach: Karte bleibt in der Bildschirmbreite, Seite rollt nur senkrecht.

## Related Files
| File | Relevance |
|------|-----------|
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:389-397` | `runningBody`: ein `HStack` mit einem 8-pt-Punkt je Tag, Abstand 6, ohne Umbruch |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:127-134` | `dots(_:stage:)`: ohne Stufen alle Tage des Plans, mit Stufen nur die laufende Stufe |
| `Meditationstimer iOS/Tabs/TrackerTab.swift:47-58` | senkrechte `ScrollView`, 16 pt Rand; ein zu breites Kind macht die Seite breiter |
| `LeanHealthTimerUITests/KetteUITestCase.swift`, `ChallengeStufenUITests.swift` | Muster Lieferprobe: Paar → `uitest-claude-apply` → Karte |
| `Contracts/deliveries/vertrag/zusatz-s8-noalc.json` | geliefertes Paar mit 30 Tagen in einer Stufe |
| `Contracts/deliveries/valid/challenge-ninety-days.json` | zulässige Lieferung mit 90 Tagen in einer Stufe |

## Befund
- Breite der Reihe = 14·n − 6 pt. Platz in der Karte auf dem iPhone 17 Pro (402 pt) = 402 − 32 − 32 = 338 pt, also höchstens 24 Punkte; 30 Tage = 414 pt, 90 Tage = 1254 pt.
- Höchstgrenze laut Vertrag (`DOCS/vertrag/lieferformat.md`, Verlauf): 90 Tage. Der Fehler trifft jeden Plan bzw. jede Stufe ab 25 Tagen, nicht nur 30.

## Existing Patterns
- `weekRow`: sieben Punkte je Woche, gleiche Farben und Größe; nicht betroffen.
- `challengeDots` trägt als Prüfwert je Tag ein Zeichen (x/o/-); KetteZielStufeUITests und KettenprobeGewohnheitenUITests lesen ihn. Muss unverändert bleiben.

## Risks & Considerations
- Kurze Pläne dürfen sich optisch nicht ändern.
- `TestProbeTests` prüft im Quelltext, dass `challengeDots` einmal vorkommt und `.probeOnly()` trägt.
- Kein neues Feld im Lieferformat, keine Änderung am Dienst.

## Zwischenstand Analyse (2026-12-15)
- Bildlauf im eigenen Simulator `feat286-entwurf` aus einer Wegwerf-Kopie (Scratchpad der Sitzung, nie ausliefern): „Heute“ gegen Variante A und B, je 7, 30 und 90 Tage, hell und dunkel.
- Variante A (Vorschlag): Punkte gleich groß, eine Zeile solange sie passt (`ViewThatFits`), sonst Zeilen zu 15.
- Variante B: eine Zeile, Punkte und Abstände schrumpfen.
- Offen: Bilder prüfen, Entwurf mit Bildern ins Issue, PO-Wahl vor der Spec.
- Grenzen (Tech Lead): schwere Läufe nur über `Scripts/mit-sperren.sh`, kein Gerät von Henning, nichts am Dienst, Bereiche anderer Sitzungen nicht anfassen, Teilagenten nur Opus oder Sonnet, Freigaben nie selbst geben.
- Unabhängige Ursachenprüfung bestätigt die Punktereihe (seit f0400d49, 2026-12-02, #155); die Breite wandert über die Karte in die ScrollView. Sonst keine datenabhängige Reihe dieser Art gefunden; Obergrenze der Stufen-Knöpfe in `TrackerRow.swift:118` und `:338` nicht geprüft (eigenes Thema, hier kein Umbau).
- Prüfwert `challengeDots`: ein Zeichen je Tag (`KetteZielStufeUITests.swift:334`, `KettenprobeGewohnheitenUITests.swift:207,299,335,337`).
- 2026-12-15 04:10 MEZ: Xcode 27.3 auf dem iMac ohne Systemkomponenten (`xcodebuild -checkFirstLaunchStatus` = 69, henemm-infra#725). Bauen und `simctl` gehen, `xcodebuild test` nicht. Vor der roten Testphase prüfen: Status 0.

## Analysis
- **Ziel (Rahmen Gewohnheiten, Stufenplan):** Die Karte kann Stufenpläne schon; es fehlt nur eine Darstellung langer Stufen, die in den Bildschirm passt. Kein neuer Baustein. Von Claude lieferbar: ja, Pläne bis 90 Tage werden schon angenommen.
- **Nachgestellt** (2026-12-15, Simulator iPhone 17 Pro, iOS 27.2, Wegwerf-Kopie mit derselben Punktereihe): 30 Tage links und rechts abgeschnitten; 90 Tage ohne sichtbaren Titel und ohne „Abschließen“. Dass sich die Seite seitlich rollen lässt, ist hier nicht bedient worden; das belegt der rote UI-Test.
- **Ursache:** `runningBody`, `ChallengeTodayCard.swift:389-397`, eine Zeile mit festem Platz je Tag.
- **Variante A (Empfehlung):** `ViewThatFits`: eine Zeile, solange sie passt, sonst Zeilen zu 15, Punkte unverändert. 7-Tage-Stufe im Bildvergleich hell und dunkel pixelgleich zu heute.
- **Variante B:** eine Zeile, Punkte schrumpfen (90 Tage: rund 2 pt je Punkt, kaum erkennbar).
- **Umfang:** eine App-Datei, geschätzt ±25 Zeilen; UI-Test mit geliefertem 30-Tage-Plan, dazu 90 Tage. Prüfwert `challengeDots` bleibt. Keine ADR betroffen. Risiko niedrig.
- **Voraussetzung für die Testphase:** henemm-infra#725 (Xcode-Systemkomponenten).
- **Entwurf:** `DOCS/artifacts/fix-286-stufenplan-breite/entwurf.html`, Bilder im Issue. Offen: Wahl A oder B durch den PO.
- **PO-Entscheidung 2026-12-15 (über den Tech Lead, Kommentar am Issue):** Variante A, mehrere Zeilen, 15 Tage je Zeile, Punkte wie bisher. Kein getipptes Freigabewort; spätere Freigaben am Issue ablegen und warten.
