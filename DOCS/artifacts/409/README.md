# Icon-Entwürfe #409

Entwürfe zur Auswahl, kein Einbau. `index.html` / `vorschau.png`: Vergleich mit heute und Loose Ends.
`icons/<entwurf>.icon`: Icon-Composer-Paket mit SVG-Ebenen (hell, `-dark`, `-tinted`); `icons/<entwurf>.svg`: flache Fassung.
`generate.py.txt` baut Pakete und Bilder neu (nach `.py` umbenennen; braucht nur Python 3 und Xcode).
Alle Bilder außer „Heute“ sind mit Apples `ictool` gerendert, also mit echtem Glas. „Heute“ ist die flache PNG, von der Seite rund beschnitten.

## Apples Regeln (gelesen 30.12.2026)

- Fläche 1024 × 1024 (iPhone) und 1088 × 1088 (Watch), unbeschnitten; das System maskiert, auf der Watch als Kreis. Hauptmotiv mittig. [HIG], [Icon Composer]
- Ein Grund und eine oder mehrere Ebenen davor, höchstens vier Gruppen; SVG bevorzugt. [HIG], [Icon Composer]
- Wenige Formen, klare Kanten, keine sehr dünnen Linien oder spitzen Ecken. [HIG], [WWDC25 220]
- Glanz, Schatten und Unschärfe nie einzeichnen, das System liefert sie. [HIG], [Icon Composer]
- Sanfte Verläufe statt reinem Weiß oder Schwarz; farbiger Grund empfohlen; auf der Watch kein Schwarz. [WWDC25 220], [HIG]
- Darstellungen hell, dunkel, klar, getönt: gleiches Motiv in allen; fehlende erzeugt das System. [HIG]

[HIG]: https://developer.apple.com/design/human-interface-guidelines/app-icons
[Icon Composer]: https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer
[WWDC25 220]: https://developer.apple.com/videos/play/wwdc2025/220/
