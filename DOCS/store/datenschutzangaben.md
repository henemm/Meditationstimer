# Datenschutzangaben für den App Store

Vorlage für den Abschnitt „App-Datenschutz“ in App Store Connect (#336). Eingetragen wird sie erst mit #329, nach Hennings
Ja. Maßstab ist Apples Definition von „collect“: vom Gerät übertragen und länger gespeichert als für die Antwort nötig
(https://developer.apple.com/app-store/app-privacy-details/). Auch Daten, die nur nach einer Anmeldung gesendet werden,
sind anzugeben; Daten, die auf dem Gerät bleiben, nicht.

Die Tabelle muss zum Manifest `Meditationstimer iOS/PrivacyInfo.xcprivacy` und zu Abschnitt 4 des Datenschutztexts passen;
das prüft `Tests/release/test-336-datenschutz-manifest.sh`.

| Datentyp | Verknüpft | Tracking | Zweck | Absatz im Datenschutztext |
|---|---|---|---|---|
| User ID | ja | nein | App Functionality | Anmeldung |
| Device ID | ja | nein | App Functionality | Kennung dieser Installation |
| Health | ja | nein | App Functionality | Angaben zu deiner Gesundheit |
| Fitness | ja | nein | App Functionality | Deine Einheiten der letzten 90 Tage / Deine Serien |
| Other User Content | ja | nein | App Functionality | Die Abschrift / Lieferungen und Wünsche |
| Other Diagnostic Data | ja | nein | App Functionality | Server-Protokolle |

## Begründung je Datentyp

- **User ID:** Bei der Anmeldung (`ServiceClient.signIn`) speichert der Dienst die Kennung, die Apple für das Konto vergibt
  (Tabelle `accounts`).
- **Device ID:** Die App sendet eine zufällige, selbst erzeugte Kennung der Installation in der Kopfzeile `X-Device`; sie
  bleibt mit der Lieferung gespeichert.
- **Health:** Gewohnheiten samt NoAlc und Antworten (`HabitTranscript`) können etwas über die Gesundheit aussagen.
- **Fitness:** Die Abschrift enthält Workout-Einheiten mit Bewertung und die Serien (`TranscriptBuilder`, `history` und
  `streaks`).
- **Other User Content:** Die Abschrift enthält Notizen, den Satz der Meditation (#396), eigene Übungen, Programme und Erinnerungen (`TranscriptBuilder`,
  `HabitTranscript`, `ReminderTranscript`). Wünsche sendet nicht die App: Claude meldet sie dem Dienst (Werkzeug
  `wish_report`). Der Absatz dazu steht in der Tabelle, weil er erklärt, was der Dienst neben der Abschrift speichert.
- **Other Diagnostic Data:** Der Webserver protokolliert IP-Adresse und App-Version 14 Tage lang. Apple ordnet IP-Adressen
  nach ihrer Verwendung ein, hier Fehlersuche und Missbrauchsabwehr.

## Weitere Festlegungen

- **Kein Tracking:** Die Daten dienen weder Werbung noch werden sie verkauft oder dafür mit Daten anderer Firmen verbunden.
- **Widget und Watch:** keine gesammelten Daten, weil beide nichts an den Dienst senden.
- **Health trotz fehlender Apple-Health-Werte:** Werte aus Apple Health überträgt die App nicht. Apples Definition von
  Health umfasst aber auch „any other user provided health or medical data“, also eigene Angaben wie NoAlc.
- **Nicht angegeben:** Name und E-Mail-Adresse; die App fragt sie bei der Anmeldung nicht ab (`requestedScopes = []`).
