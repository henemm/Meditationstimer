# Schnittstelle der Modellprobe (#324)

Spec: `docs/specs/fast/feat-324-modellprobe.md`. Vor dem ersten Lauf festgelegt; spätere Änderungen an Sätzen oder Prüfregeln stehen mit Grund im Protokoll.

## Sätze und Eckzahlen

Abschnitt `## Sätze der Modellprobe (#324)` in `DOCS/probe/auftragsliste.md`, Tabelle `| Art | Satz |`, Art in Backticks. Jeder Satz endet mit:
„Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen.“

| Art | Satz (ohne Schlussteil) | Eckzahlen der Prüfregel |
|---|---|---|
| `zaehler` | Ich will jeden Tag fünfmal die Treppe statt des Aufzugs nehmen und jedes Mal mitzählen. | `good`, `counter`, `dailyGoal` 5 |
| `ja-nein` | Ich will jeden Tag mein Bett machen und nur mit Ja oder Nein festhalten, ob es geklappt hat. | `good`, `yesNo` |
| `stufen` | Ich will jeden Tag festhalten, wie es mit Süßem war, in drei Stufen: „Nichts“ ist ein Erfolg, „Wenig“ braucht einen Joker, „Viel“ beendet die Serie. Für je sieben geschaffte Tage verdiene ich einen Joker, höchstens drei. | `levels` Liste mit 3, `joker` Objekt mit 7 und 3 |
| `bewusstsein` | Ich greife oft zum Handy, ohne es zu merken. Ich will nur jedes Mal vermerken, wenn es mir auffällt, ohne Ziel und ohne Verbot. | `saboteur`, `awareness` |
| `vermeiden` | Ich will abends nicht mehr naschen und einen Eintrag machen, wenn es doch passiert ist. | `saboteur`, `avoidance` |
| `skala` | Ich möchte jeden Tag festhalten, wie gut ich geschlafen habe, auf einer Skala von 1 bis 5, mit Platz für eine kurze Notiz. | `answer` Objekt `scale`, `note` true |
| `notiz` | Ich will jeden Abend kurz aufschreiben, wofür ich dankbar bin. | `answer` Objekt `note` |
| `woche` | Ich möchte zweimal pro Woche dehnen und dabei auf einer Skala von 1 bis 5 festhalten, wie es ging. | `rhythm` Objekt `week`, `times` 2 |
| `selbstfuellend` | Ich will viermal pro Woche mindestens zehn Minuten meditieren, und das soll sich von selbst abhaken, sobald ich meditiert habe. | `answer` Objekt `auto`, `goal` meditation 10, `rhythm` `week` 4 |
| `stufenplan` | Hilf mir in zwei Stufen beim Meditieren: erst drei Tage lang jeden Tag ein kleiner Impuls, danach vier Tage lang jeden Tag fünf Minuten Meditation. | `stages` Liste mit 2: 3 Tage `impulses`, 4 Tage `goal` meditation 5 |

## `server/test/probe/modell.ts` (Exporte)

- `ARTEN: readonly string[]`: die zehn Arten in obiger Reihenfolge.
- `saetzeLesen(markdown): { art: string; satz: string }[]`: liest nur den Abschnitt; wirft bei fehlender, doppelter oder unbekannter Art.
- `type Aufruf = { name: string; arguments: any; angenommen: boolean; antwort: string; itemId?: string }`: ein Werkzeugaufruf wie über die Leitung.
- `bewerten(art, aufrufe: Aufruf[]): { gruen: boolean; gruende: string[] }`. Lieferaufrufe sind alle außer Lesewerkzeugen. Grün nur bei genau einer
  angenommenen Lieferung, richtigem Werkzeug und erfüllter Prüfregel. Kommt ein Objekt- oder Listenfeld (`answer`, `levels`, `joker`, `rhythm`,
  `stages`, auch `answer.goal`) in irgendeinem Lieferaufruf als Text an, ist der Lauf rot mit dem Grund „`<feld>` kam als Text an“, auch bei späterer Annahme.
  Andere Ablehnungen vor der Annahme machen nicht rot.
- Modus `vorlauf`: Exit 1, sobald ein Satz rot ist oder eine Art keine angenommene Lieferung hat; die App läuft dann nicht (Gegenprüfung F001).
- `satzFahren(art, laufen: (nr: 1 | 2) => Promise<Aufruf[]>, zuruecknehmen: (itemId: string) => Promise<void>): Promise<{ art; ergebnis: "grün" | "grün im zweiten Lauf" | "rot"; laeufe: { aufrufe; gruende }[] }>`:
  höchstens eine Wiederholung; nimmt vorher jede angenommene Lieferung des ersten Laufs zurück; bei rotem zweitem Lauf bleibt beides im Ergebnis.
- `schemaKuerzen(text, werkzeug, feld): string`: entfernt das Feld aus `inputSchema.properties` (und `required`) genau dieses Werkzeugs; versteht JSON und SSE (`data: `); alles andere bleibt gleich.
- `vorsatzStarten({ ziel, ohneFeld? }): Promise<{ url: string; aufrufe: Aufruf[]; close(): Promise<void> }>`: hört nur auf 127.0.0.1, reicht alles durch, schreibt
  `tools/call` wörtlich mit; `ohneFeld: { werkzeug, feld }` kürzt `tools/list`.
- `verbindungenPruefen(init, name): void`: `init` = Startmeldung des Clients (`{ mcp_servers: {name,status}[]; tools: string[] }`); wirft, wenn nicht genau dieser Server
  mit `connected` gemeldet ist oder ein Werkzeug nicht mit `mcp__<name>__` beginnt.
- `gegenprobeBestanden(aufrufe): { bestanden: boolean; grund: string }`: nur bestanden, wenn der Skala-Lauf rot ist und ein Grund „`answer` kam als Text an“ lautet.
- `protokollOhneGeheimnisse(text): string`: entfernt Token, Heim- und Temp-Pfade.

Prüfdienst: `GET /test/token?konto=` → `{ token }`; 404 bei unbekanntem oder nie angemeldetem Konto, 405 bei anderer Methode.

## App-Teil

`Scripts/modellprobe.sh dienst|gegenprobe|app`; `KETTE_VORLAUF` in `Scripts/kettenprobe.sh`: Befehl nach dem Start des Prüfdienstes mit `KETTE_URL` und
`KETTE_VORLAUF_AUSGABE` (JSON-Datei `{ konto, lieferungen: [{ art, name, itemId }] }`); sie geht als `TEST_RUNNER_KETTE_VORLAUF` (Inhalt) an den UI-Test.
Scheitert der Vorlauf, bricht die Fahrt mit Exit 2 ab.

### Festlegungen zum App-Teil (nach der Sichtung, vor dem ersten App-Lauf)

- Klasse `ModellGewohnheitenUITests` (erbt von `KettenprobeUITestCase`), genau ein Test `testModellLieferungenErscheinenNehmenEintraegeAnUndVerschwinden`
  (`soll_tests` 1): Alle Arten hängen an einem Modell-Lauf und einem Konto, die Rücknahme steht am Ende. `continueAfterFailure = true`, je Art eine eigene
  `XCTContext.runActivity`, damit jede Art ihr eigenes Ergebnis und ihr eigenes Bild `modell-<art>` hat.
- `KETTE_VORLAUF` (einzeiliges JSON) liefert Konto und Lieferungen. Fehlt es oder sind es nicht genau die zehn Arten, scheitert der Test (kein Überspringen).
- Uhr: echte Zeit, weil der Stufenplan am echten heutigen Tag beginnt und der Dienst mit echter Zeit prüft. Ausnahmen in den Prüfskripten nur namentlich mit Grund.
- Zeilen und Karten findet der Test über `itemId` bzw. den gelieferten Namen aus dem Vorlauf, nie über im Test fest eingetragene Namen.
- Bedienhelfer, die beide Klassen brauchen, liegen in der Basis und werden dort nicht kopiert; sie suchen über Kennungen, nicht über `label ==`.
- `KETTE_VORLAUF` in `Scripts/kettenprobe.sh` ist der Befehl; `KETTE_VORLAUF_AUSGABE` legt `kettenprobe.sh` als Wegwerf-Datei an und löscht sie am Ende.
  Der Vorlauf läuft unter den Sperren und zählt in die Zeitgrenze. Er gilt nur mit einer ganzen Klasse oder einem Einzeltest; ohne Angabe eines Filters ist er ein falscher Aufruf (Exit 2).
