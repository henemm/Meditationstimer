# Testvertrag aus der RED-Phase #211 (für /50-implement)

Die Tests legen Folgendes fest, was die Spec offen lässt. Die Umsetzung richtet sich danach.

## Fehlercodes im Prüfer und Dienst

| Fall | Code @ Pfad |
|---|---|
| Atemzeiten/`rounds`/`untilTap` im Stille-Abschnitt | `FIELD_UNKNOWN` @ `/items/0/sections/0` |
| `bell` im Atem-Abschnitt | `FIELD_UNKNOWN` @ `/items/0/sections/0/bell` |
| `seconds` im Atem-Abschnitt | `FIELD_UNKNOWN` @ `/items/0/sections/0/seconds` |
| `type` unbekannt | `VALUE_NOT_ALLOWED` @ `/items/0/sections/0/type` |
| `title` 41 Zeichen / leer | `TEXT_TOO_LONG` / `TEXT_EMPTY` |
| `endGong` kein Wahrheitswert | `FIELD_TYPE` @ `/items/0/endGong` |
| `sections: []` | `LIST_SIZE` @ `/items/0/sections` |
| keine Folge mit Atem oder Stille | `FIELD_MISSING` @ `/items/0/sections` |

## App (Swift)

- Schlussgong: Die Tests lesen ihn aus der gespeicherten Vorlage (`endGong` fehlt oder `true` = Schlussgong, `false` = keiner). Kein zusätzlicher Schritt am Ende von `FlowSpec`, sonst brechen die festen Erwartungen in `FlowSpecBridgeTests` (AC-7).
- Gespeichertes JSON der Vorlage: Schlüssel `sections[i].title` und `endGong`. `preset.totalSeconds` = 1620 (Zazen 25), 1420 (Sitzen mit Ausklang).
- Ablauf: Stille als `.rest`-Schritte, Glocke als `.bell` mit Dauer 0.
- Menü der Zeile (AC-8): Knopf mit Kennung „Bearbeiten“ oder Beschriftung „…“/„Mehr“ unter dem Titel; danach „Löschen“ sichtbar, aber weder „Speichern“ noch `atem.editor.display`, `atem.editor.section.1`, noch ein weiterer „Bearbeiten“. Bei Box Breathing öffnet „Bearbeiten“ weiter den Editor.
- Anzeige: Restzeit `mm:ss` aus Text oder Wert von `atem.session.remaining`; Glockenpunkte `atem.session.bellMark.N` (Zazen 25: 0–3, `.4` fehlt; Kurze Stille: nur `.0`).

## Bekannte Rotfälle außerhalb der neuen Tests

- `ClaudeDeliveryDecodingTests` (3 Tests lesen alle `valid/`-Beispiele) und `examples.test.ts`: rot wegen der neuen Stille-Beispiele, werden mit der Umsetzung grün.
- `server/test/migrate.test.ts` „lock is free and a repaired run finishes (S3)“: Zeitfrist (5,2 s) lief während eines parallelen Xcode-Baus ab; ohne Bezug zu S4, bei GREEN-Lauf ohne Parallelbau erneut prüfen.
