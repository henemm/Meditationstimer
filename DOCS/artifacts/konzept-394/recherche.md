# Recherche #394 (2026-12-29)

## Befund Heute (3.2.2, App-Code seit c885ad1 unverändert)
- Satz/Mantra im Feld „Satz oder Mantra hinzufügen“ (AppStorage `introText`, bleibt für alle folgenden Meditationen stehen, bis man ihn löscht).
- Themenblatt „Welches Thema hatte diese Meditation?“ kommt nach JEDER offenen Meditation > 5 s, unabhängig davon, ob ein Satz eingetragen ist; Überspringen/Speichern. Kein Hinweis, wozu.
- Thema landet in Tagesansicht (zweite Zeile) und als `topic` in der Abschrift für Claude (`history`). Satz/Mantra selbst geht NICHT in die Abschrift.
- Claude kann für die offene Meditation keinen Satz liefern; nur gelieferte Meditationen tragen `text` je Abschnitt (S5, z. B. zusatz-s5-leitsatz-tag.json).
- Bilder: img/heute-*.png (Start frisch aus Simulator 3.2.2-Stand, übrige aus Durchlauf #191 vom 28.12., gleicher Code).

## Quellen
- Insight Timer: Reflect-Seite nach JEDER Sitzung (Check-in, Intention, Journal), abschaltbar unter Einstellungen › „Post-meditation Sequence“ › „Reflect Screen“: https://insight-timer.freshdesk.com/support/solutions/articles/67000753553-how-do-i-disable-post-meditation-screens-
- Insight Timer Journal-Aufforderung nach jeder Sitzung nur wenn „Prompt for Journal“ eingeschaltet (Opt-in): https://insight-timer.freshdesk.com/support/solutions/articles/67000664991-how-do-i-add-journal-entries-
- Insight Timer Daily Check-In: Stimmung vorher, Nachfrage nachher „verändert?“, abschaltbar: https://insight-timer.freshdesk.com/support/solutions/articles/67000685931-what-is-daily-check-in-
- Calm Check-ins (Stimmung, Notiz), Hilfe: https://support.calm.com/hc/en-us/articles/9699990936731-How-to-Use-Check-Ins
- Studie Calm-Stimmungs-Check-ins (JMIR mHealth 2021, ~2.600 Nutzer, beobachtend): positive Check-ins → mehr Meditation: https://mhealth.jmir.org/2021/4/e27106/
- Thupten Jinpa (Lion's Roar): Intention am Anfang, „Widmung“ am Ende schließt den Kreis, man kehrt zur Anfangsintention zurück: https://www.lionsroar.com/set-your-intention-rejoice-in-your-day/
- Kadampa: Sitzung = Vorbereitung, Kontemplation, Meditation, Widmung, nachfolgende Praxis: https://kadampa.org/reference/the-meditation-session
- Richard Miller (iRest, Yoga Journal): Sankalpa am Anfang, während, am Ende: https://www.irest.org/sites/default/files/YogaJournal-RichardMiller-04april-meditation.pdf
- Gollwitzer & Sheeran 2006, Umsetzungsabsichten d = 0,65 (94 Tests): https://cancercontrol.cancer.gov/brp/research/constructs/implementation-intentions
- Apple Journal: Vorschläge aus Ereignissen (Workout, Gemütszustand), Gemütszustand → Health: https://developer.apple.com/videos/play/wwdc2024/10209/
- Waking Up: keine Notiz nach der Sitzung gefunden (nur Zähler, „Moments“): https://www.wakingup.com/inside-the-app
- Headspace: keine protokollierte Rückfrage nach der Sitzung belegt; Reflexion im gesprochenen Teil.

## Kernthesen
1. Übliche Praxis: Vorsatz und Rückblick gehören zusammen (Kreis schließen); Rückblick fragt nach dem Vorsatz, nicht nach einem losen „Thema“.
2. Nachher-Fragen sind in den großen Apps entweder Opt-in (Insight Journal) oder abschaltbar (Insight Reflect, Check-in); nie zwingend unerklärt.
3. Beste Beleglage: kurze, konkrete Absicht vorher; Rückblick freiwillig, kurz (ein Tipp).
