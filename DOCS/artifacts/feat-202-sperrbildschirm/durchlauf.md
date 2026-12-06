# Durchlauf #202 (2026-12-06, Simulator iPhone 17 Pro iOS 27.2)
Weg: Lieferprobe Wim-Hof-Runden per uitest-claude-apply, Start, zweimal Hintergrund (Atem, Halten), Tipp, Beenden.
	 Executed 1 test, with 0 failures (0 unexpected) in 240.764 (240.767) seconds
## Systemprotokoll ActivityKit (liveactivitiesd)
2026-12-06 22:54:29.310 Df liveactivitiesd[99220:2a63246] [com.apple.activitykit:activityManager] Starting activity: id: C2495F48-C9C8-499D-8BBB-0E830F718E76; created: 2026-12-06 21:54:29 +0000; start
2026-12-06 22:54:29.313 Df liveactivitiesd[99220:2a63246] [com.apple.activitykit:activityManager] Subscribing participant SessionCore.DismissParticipant to activity: C2495F48-C9C8-499D-8BBB-0E830F718E
2026-12-06 22:54:31.194 Df liveactivitiesd[99220:2a63246] [com.apple.activitykit:activityManager] Pending activity update for C2495F48-C9C8-499D-8BBB-0E830F718E76 with payload 1E89C2E9-4CF6-449C-A50E-
2026-12-06 22:54:31.194 Df liveactivitiesd[99220:2a62551] [com.apple.activitykit:activityManager] Publishing pended activity update for C2495F48-C9C8-499D-8BBB-0E830F718E76 with payload 1E89C2E9-4CF6-
2026-12-06 22:54:33.187 Df liveactivitiesd[99220:2a63246] [com.apple.activitykit:activityManager] Pending activity update for C2495F48-C9C8-499D-8BBB-0E830F718E76 with payload 3B4057BF-29BD-4F6D-80D4-
2026-12-06 22:54:33.187 Df liveactivitiesd[99220:2a6337f] [com.apple.activitykit:activityManager] Publishing pended activity update for C2495F48-C9C8-499D-8BBB-0E830F718E76 with payload 3B4057BF-29BD-
Updates gesamt: 61
## Ende der Anzeige
Beenden belegt der UI-Test testBeendenBeendetLiveActivity (AC-7, test-green-ui.txt); die Dynamic Island ist nach dem Lauf leer (letzte Zeilen in durchlauf-dynamic-island-folge.png).
## Bild
Dynamic Island im Halten: grüner Kreis leer (kein Pfeil), Zeit zählt hoch 0:01 → 0:02 (nicht grau): durchlauf-dynamic-island-folge.png, Einzelbild durchlauf-halten-dynamic-island.png.
Grenze: Ein Bild des gesperrten Bildschirms ist aus XCUITest nicht herstellbar (keine Sperrtaste im Simulator-Testlauf, simctl screenshot hängt unter Xcode 27); belegt über Dynamic Island und Systemprotokoll.
