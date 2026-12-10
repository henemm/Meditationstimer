# Spec: Einfache Impuls-Challenge von Claude (B5a)

**Issue:** #62 (Teil von Epic #44) · **Konzept:** `DOCS/konzept-claude-verbindung.md` Abschnitte 2 (inkl. Nachtrag 13.11.), 6.5, 7, 10
**Baut auf:** Lieferformat (B0, erweitert wie in B4a), Dienst (B2a), Rückblick (B3a) · **App-Seite:** B5b (#63) · **Danach:** B6a (#64)
**Stand:** 13.11.2026

## 1. Zweck

Claude liefert eine Challenge auf Zeit mit **einer** Stufe, deren Tagesinhalt eine Folge von Achtsamkeits-Impulsen ist (ein Impuls je
Tag). Die App zeigt sie im Tracker-Reiter unter „Heute“ und als Leiste über dem Kalender (B5b). Claude liest den Fortschritt und die
Notizen zu seinen Impulsen und baut im nächsten Gespräch darauf auf (PO-Entscheidung „Impuls-Notizen“). Seit #175 (S7) liest die App 1–6 Impuls-Stufen nacheinander (Abschnitt 4d); Tagesziele
auf Trackern (Ziel-Stufen) folgen später; das Format ist dafür schon als Liste von Stufen angelegt.

## 2. Lieferformat: neue Art `challenge`

Erweiterung von Fassung 1 wie in B4a begründet (noch keine App nimmt Fassung 1 an).

| Feld | Pflicht | Regel |
|---|---|---|
| `kind`, `itemId`, `revision` | ja | wie bei allen Bausteinen |
| `title` | ja | einzeilig 1–40 |
| `symbol` | ja | Symbol wie bei Programmen |
| `description` | nein | mehrzeilig 1–500 |
| `startDate` | ja | Datum `JJJJ-MM-TT` (Kalendertag des Geräts), echtes Kalenderdatum, sonst `INVALID_DATE`. Frühestens der Tag vor dem UTC-Tag von `createdAt` (Zeitzonen-Spielraum), sonst `START_IN_PAST`; höchstens 30 Tage danach, sonst `OUT_OF_RANGE`. |
| `stages` | ja | Liste mit 1–6 Impuls-Stufen, zusammen höchstens 90 Tage (seit #175, Abschnitt 4d; vorher genau eine, B5a). **Ab B6a 1–6 Stufen und Ziel-Stufen, siehe `claude-gewohnheit-stufenplan.md`.** |

Stufe:

| Feld | Pflicht | Regel |
|---|---|---|
| `days` | ja | ganze Zahl 1–90 |
| `content` | ja | Objekt mit `type: "impulses"` und `impulses` (Liste); andere `type` → `VALUE_NOT_ALLOWED` (Tracker-Ziel kommt mit B6a) |
| `content.impulses` | ja | genau `days` Einträge (einer je Tag, in Tagesreihenfolge); andere Anzahl → `IMPULSE_COUNT` an der Liste |

Impuls:

| Feld | Pflicht | Regel |
|---|---|---|
| `text` | ja | mehrzeilig 1–300: die Einladung („Achte heute einmal bewusst darauf …“) |
| `moment` | ja | `day` (tagsüber, Aufmerksamkeit) oder `evening` (abends, Rückblick); sonst `VALUE_NOT_ALLOWED` |
| `question` | nein | einzeilig 1–120: Nachfrage beim Abschließen („Was ist dir aufgefallen?“) |
| `kind` | nein | Art des Tages (#170, App-Seite): `impulse` (Standard, fehlt das Feld) oder `question` (Frage-Tag: `text` ist die Frage, 1–300, `question` verboten). Vertrag, Prüfer und Dienst ziehen mit G23 #183 und G25 #185 nach |

Gesamtdauer (Summe `days`) höchstens 90 (bestätigte Annahme 4), sonst `TOTAL_TOO_LONG` am Baustein.
`IMPULSE_COUNT` und `TOTAL_TOO_LONG` werden nur geprüft, wenn die beteiligten `days` für sich gültig sind (keine Folgefehler).
`START_IN_PAST`/Obergrenze nur, wenn `startDate` ein echtes Datum und `createdAt` gültig ist.
Neue Fehlercodes: `START_IN_PAST`, `IMPULSE_COUNT`. Beispielsatz: `Contracts/deliveries/{valid,invalid}/challenge-*.json`.

## 3. Abschrift: Challenges

Fassung 2 erhält das optionale Feld `challenges` (höchstens 20): Challenges von Claude mit allen Feldern aus Abschnitt 2 (ohne `kind`),
`origin: "claude"` und den Claude-Feldern (`revision`, `state`, `packageId?`, `packageName?`, `why?`, `deliveredAt?`), dazu `progress`:

```json
"progress": {
  "days": [ { "date": "2026-11-14", "status": "done", "note": "Viermal zum Handy gegriffen, bevor ich wach war." },
            { "date": "2026-11-15", "status": "skipped" },
            { "date": "2026-11-16", "status": "open" } ],
  "extendedBy": 1
}
```

- `days`: je vergangenem Tag und heute ein Eintrag (höchstens Gesamtdauer + `extendedBy`), `date` echtes Datum, aufsteigend ohne Lücke ab
  `startDate`; `status` `done`, `skipped` (ausgelassen, neutral), `open` (heute, noch nicht abgeschlossen), `made_up` (nachgeholt).
- `note`: nur bei `done`/`made_up`, einzeilig 1–300 — die Notiz zum **Impuls von Claude** (Konzept 7: erlaubt). Sonst keine Notizen.
- `extendedBy`: ganze Zahl 0–90, Tage, um die Henning die Challenge verlängert hat (PO-Entscheidung: je ausgelassenem Tag nachholen,
  verlängern oder so lassen).
- Die Datenbank-Wand erlaubt `challenges` als obersten Schlüssel nur in Fassung 2.

## 4. Dienst

- Werkzeug `challenge_create {title, symbol, description?, startDate, stages, why, package?}` wie die übrigen Lieferwerkzeuge.
- `history` gibt zusätzlich `challenges` aus: je Challenge, deren Zeitraum den Abfragezeitraum berührt,
  `{id, title, startDate, totalDays, extendedBy, day (aktueller Tag, 1-basiert, höchstens totalDays + extendedBy), counts: {done, made_up,
  skipped, open}, notes: [{date, impulse (Text des Impulses dieses Tages), note}], goals?, completed}`. Notizen nur aus
  `progress.days[].note`; bei einer Frage (`kind: "question"`) steht ihr Text unter `question` statt `impulse` (#267). `completed` ist
  wahr, sobald der letzte Tag erledigt oder vorbei ist (#267, genaue Regel: `claude-rueckblick.md` Abschnitt 3a).
- `catalog {kind: "challenge"}`, `show`, `forms`, `overview` (Meldung `challenge_ending`, wenn eine aktive Challenge in höchstens zwei
  Tagen endet, mit Kennung; Zählung `counts.challenge`), `item_update`/`item_withdraw` gelten auch für Challenges.
- Server-Anweisung, Grundregel 10 wörtlich („Impulse laden ein und bewerten nicht. Kein Leistungsdruck, keine Schuld.“) und zusätzlich:
  „Ausgelassene Tage sind neutral; frag nach, statt zu bewerten.“

Festlegungen: Letzter Tag = `startDate + Summe(days) + extendedBy − 1`. `challenge_ending` für Challenges mit `state: "active"`, deren
letzter Tag heute, morgen oder übermorgen ist („heute“ = der spätere von UTC-Tag von `generatedAt` und letztem gemeldetem Tag, #267); die Meldung trägt `itemId`. `counts.challenge = {builtin,
own, claude}`. `catalog`-Zeile: `{id, name (= title), origin, startDate, totalDays}`. `notes` nach Datum aufsteigend. Ohne Challenges ist
`history.challenges` eine leere Liste; abgelaufene Challenges erscheinen, wenn ihr Zeitraum den Abfragezeitraum berührt. `item_update`
erwartet in `fields` alle Felder wie `challenge_create` ohne `why` und `package`.
`day` ist vor dem Start 0. Ein Tag mit Notiz ohne zugehörigen Impuls (Verlängerungstag) erscheint in `notes` ohne `impulse`.

## 4a. App-Seite: Fortschritt und Einträge (#63, Runde 63-3, 2026-12-01)

Details: `docs/specs/features/feature-63-3-challenge-fortschritt.md`. Code: `Services/ChallengeProgress.swift`.

- `ChallengeProgress`: reiner Rechenkern. Aus dem angenommenen Rahmen und den Einträgen ergeben sich aktueller Tag (vor Start 0),
  heutiger Impuls, erledigte Tage und letzter Tag (Regeln wie Abschnitt 3 und 4).
- `ChallengeEntryWriter` („Impuls abschließen“): schreibt einen Eintrag in einen versteckten Tracker mit `challengeItemId`
  (entsteht beim ersten Abschließen). Ein Eintrag je Tag, Notiz bis 300 Zeichen, Zeitstempel 12:00 Uhr (vermeidet die
  `cutoffHour`-Doppelverschiebung).
- `ChallengeTrackerFilter.visible` (`isActive && challengeItemId == nil`): Challenge-Tracker erscheinen nicht in der
  Tracker-Liste (`TrackerTab`), der Erinnerungs-Auswahl (`SmartRemindersView`) und der Gewohnheitsleiste (`HabitStrip`).
- Entscheidungen (`extendedBy`, nachgeholte Tage) werden hier nicht gespeichert (63-5). Bedienfläche folgt in 63-4 (Heute-Karte).
  Rücknahme einer Challenge deaktiviert den Tracker nicht; der Filter hält ihn ohnehin unsichtbar.

## 4b. App-Seite: Frage-Tage (#170, Epic #160 G10, 2026-12-05)

Details: `docs/specs/features/feature-170-tageskarte-frage.md`.

- `ClaudeChallenge.Impulse.kind` (`impulse` | `question`): fehlt das Feld oder ist ein gespeicherter Wert unbekannt, gilt der Tag
  als Impuls. Beim Annehmen lehnt die App unbekannte Werte und `question` an Frage-Tagen ab; ältere App-Versionen lehnen
  Frage-Challenges ganz ab (gewollt).
- Heute-Karte an Frage-Tagen: Kopfzeile „Frage · Tag N von M“, die Frage, ein Notizfeld und „Abschließen“ direkt auf der Karte;
  geschrieben wird über `ChallengeEntryWriter` wie bei Impulsen (Notiz bis 300 Zeichen).
- Kalender-Tagesblatt: An Frage-Tagen steht die Frage über der Notiz. Die Frage wird nicht im Eintrag gespeichert, sondern aus dem
  gespeicherten Challenge-Rahmen nachgeschlagen (kein neues Schema); ist der Rahmen gelöscht, steht nur die Antwort da.
- Bis G23 #183 (Vertrag) und G25 #185 (Dienst) liefert der Dienst noch kein `kind`; erreichbar ist der Frage-Tag bis dahin nur über
  die Testeinspeisung der App.

## 4c. App-Seite: Challenge beenden (#210, Epic #160 S3, 2026-12-05)

Details: `DOCS/specs/features/feature-210-loeschen-beenden.md`.

- Die Heute-Karte hat oben rechts ein „…“-Menü (`challengeMenu_<itemId>`) mit „Challenge beenden“, auch bei angekündigter Challenge.
  Eine Rückfrage (`confirmationDialog`, roter Knopf „Beenden“) geht voraus; Abbruch durch Tipp daneben.
- `ClaudeStore.endChallenge(itemId:)` entfernt nur den Rahmen aus `claudeChallenges` und postet `.claudeStoreDidChange`. Ist der Speicher
  unlesbar oder die `itemId` unbekannt, wird nichts geschrieben und nichts gepostet.
- Tracker (`challengeItemId`) und alle Einträge bleiben; vergangene Kalendertage bleiben sichtbar (wie bei der Rücknahme).
- Rücknahme (`withdrawal`) auf eine beendete Challenge ist `.noEffect`. Der Zustand für den Dienst (ClaudeSync) enthält sie nicht mehr.
- Keine Grabstein-Liste: Liefert Claude dieselbe `itemId` mit neuer `deliveryId` erneut, entsteht der Rahmen wieder (gewollt).
- Kein neues Feld im Lieferformat, keine Änderung unter `server/`; Beispieldatei `Contracts/deliveries/valid/challenge-handy-essen.json`.

## 4d. App-Seite: Impuls-Stufen nacheinander (#175, Epic #160 S7, 2026-12-06)

Details: `DOCS/specs/features/feature-175-karte-stufen.md`. Code: `Services/ChallengeStages.swift`.

- Die App liest 1–6 Impuls-Stufen (je Stufe eigene `days`, Summe höchstens 90) aus dem Lieferformat (`ClaudeDelivery.readChallenge`,
  `stageDays`). Ziel-Stufen (Minuten, Tracker) bleiben nicht unterstützt.
- `ChallengeStages` bestimmt aus dem aktuellen Tag die Position: Stufe X von Y, Tag N von M (M = Tage der laufenden Stufe).
- Heute-Karte (`ChallengeTodayCard`): Kopfzeile „Stufe X von Y · Tag N von M“ und nur die Punkte der laufenden Stufe; bei einer
  einzigen Stufe bleibt die bisherige Kopfzeile.
- Kein neues Feld im Lieferformat; Vertrag `DOCS/vertrag/lieferformat.md` ist fortgeschrieben.

## 5. Fertig, wenn

Prüfer und Dienst beurteilen den erweiterten Beispielsatz gleich; Abschrift-Beispiele mit Challenges (gültig, ungültig: Notiz an
`skipped`, Lücke in den Tagen, Zusatzfelder); Dienst-Tests für `challenge_create`, `history.challenges`, Lesewerkzeuge, Meldung
`challenge_ending`; alle Tests grün.
