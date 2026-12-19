---
entity_id: feat-334-offene-tuer
type: feature
created: 2026-12-19
status: draft
workflow: feat-334-offene-tuer
issue: 334
---

# Mini-Spec: Anmeldung für alle Apple-Konten, mit Tagesgrenze für neue Konten (#334)

Teil von #326, Voraussetzung für #329. Das Issue bleibt nach diesem Durchgang offen (`Refs #334`, nie `Closes`).

## Für den PO

**Von Claude lieferbar: nein** (Zugang zum Dienst, kein neuer Inhalt in der App).

Heute weist der Dienst jedes Apple-Konto außer den zugelassenen ab. Apples Prüfer und jeder Nutzer aus dem Store kämen
nicht hinein. Nach dieser Änderung kann der Dienst „offen“ laufen: Jedes Apple-Konto kann sich anmelden, es entstehen aber
höchstens 20 neue Konten in 24 Stunden. Wer schon ein Konto hat, kommt immer hinein. Die Zahl ist eine Einstellung am Server.

Zunächst ändert sich für niemanden etwas: Der Dienst wird mit geschlossener Tür ausgerollt. Geöffnet wird erst, wenn der neue
Datenschutztext veröffentlicht ist (#335) und die Claude-Verbindung nicht mehr nach 14 Tagen abbricht (#318).

## Problem

`admit` (`server/src/accounts.ts`) kennt nur „Liste“ (`ALLOWED_APPLE_SUBS`) und „nur das erste Konto“. Beide Anmeldewege
(`server/src/auth.ts` für die App, `server/src/oauth-return.ts` für claude.ai) laufen darüber.
PO-Entscheidung 2026-12-19: für alle öffnen, wie bei Loose Ends. Vorbild: henemm/loose-ends PR #983, dort im Betrieb.

## Änderung (nur `server/` und Doku)

- `accounts.ts`: `Door = ReadonlySet<string> | { open: true; perDay: number }`. `admit` bekommt den dritten Zweig `admitOpen`:
  eine Transaktion unter `ACCOUNT_LOCK_ID`, vorhandenes Konto zuerst, sonst Zählung der Konten mit
  `created_at > now() - interval '24 hours'` (Datenbankzeit); ab der Grenze `ROLLBACK` und `null`.
- `accounts.ts`: `doorFromEnv` ersetzt `allowedSubsFromEnv`. Genau `*` heißt offen; `NEW_ACCOUNTS_PER_DAY` mit Vorgabe 20,
  nur Ziffern, 1 bis 10000. `*` gemischt mit Einträgen oder eine Grenze ohne `*` ist ein Fehler. Die Meldung nennt nur die Variable.
- `main.ts`: Ein ungültiger Wert beendet den Start mit `door invalid: <VARIABLE>` (bisher `allowed subs invalid: …`; keine
  Überwachung in henemm-infra sucht danach).
- `main.ts`: Neue Startzeile mit der Art der Tür ohne Werte: `door: list`, `door: first account` oder
  `door: open, <N> new accounts per day`. Sie belegt im Betrieb, ob die Tür zu ist, ohne die Umgebungsdatei zu lesen.
- `auth.ts`, `oauth-return.ts`: nur der Typ von `allowedSubs` wird `Door`.
- Doku: `openspec/specs/integrations/claude-anmeldung.md` Abschnitt 2, `DOCS/claude-anmeldung-pruefliste.md` (Tür-Zeilen).
- Ausrollen: `HH_COMMIT` in henemm-infra `scripts/deploy-habits.sh` auf den Merge-Commit. Die Umgebungsdatei bleibt unberührt.

Abweisung an der Grenze sieht aus wie jede Abweisung: App 401 ohne Text, claude.ai `access_denied`, Log `account refused`.
Ein gelöschtes Konto zählt nicht mehr; die Grenze schützt vor Massenanlage, nicht vor einzelnen Nutzern.

## Alternativen

- **Einladungscode für den Prüfer:** engere Kontrolle, braucht aber ein Feld in der App und hilft Store-Nutzern nicht;
  kippt die PO-Entscheidung vom 2026-12-19.
- **Grenze je Kalendertag:** leichter zu erklären, erlaubt aber um Mitternacht die doppelte Menge und braucht eine Zeitzone.
  Verworfen. Keine ADR betroffen (ADR 0002 regelt Inhalte, nicht den Zugang).

## Scope

Vier Dienst-Dateien, etwa +60/−15 Zeilen; Tests etwa +300 Zeilen. Keine App, keine Migration, keine neue Abhängigkeit, kein Vertrag.

## Test Plan

Alle gegen Wegwerf-Postgres über `server/scripts/test-local.sh`, zuerst rot:
1. `accounts.test.ts`: Grenze, Bestandskonto, Ablehnung ohne Spur, 24-Stunden-Fenster, Gleichzeitigkeit, `doorFromEnv` (AC-1 bis AC-6).
2. `auth.test.ts` und `oauth-return.test.ts`: offene Tür auf beiden Anmeldewegen (AC-7, AC-8).
3. `main.test.ts`: ungültige Werte und Startzeile am echten Prozess (AC-6, AC-9).
4. Neu `kontotrennung-334.test.ts`: zwei Konten an offener Tür, alle Lese- und Schreibwege (AC-10). Sichert bestehendes
   Verhalten; seine Aussagekraft belegt eine Gegenprobe mit entferntem Kontofilter statt eines roten Erstlaufs.

## Definition of Done

AC-1 bis AC-12 belegt, ganze Server-Suite und CI grün, mit geschlossener Tür ausgerollt, Ergebnis als Kommentar an #334.
#334 bleibt offen für AC-13 und AC-14.

## Acceptance Criteria

- **AC-1:** Given die offene Tür mit Grenze 3 und eine leere Datenbank / When sich vier verschiedene neue Apple-Konten anmelden / Then bekommen die ersten drei ein Konto, das vierte wird abgewiesen.
- **AC-2:** Given die Grenze ist erreicht / When sich ein bestehendes Konto anmeldet / Then bekommt es sein bisheriges Konto, ohne zweite Zeile in der Datenbank.
- **AC-3:** Given die Grenze ist erreicht / When ein neues Konto abgewiesen wird / Then ist nichts geschrieben und die Datenbankverbindung ist wieder frei, ohne offene Transaktion.
- **AC-4:** Given Grenze 2 / When zwei Konten 23 Stunden alt sind, wird ein neues abgewiesen; When sie 25 Stunden alt sind / Then wird es angelegt (gleitendes Fenster nach Datenbankzeit).
- **AC-5:** Given Grenze 5 / When zwölf neue Konten gleichzeitig kommen / Then entstehen genau fünf; When dasselbe neue Konto achtmal gleichzeitig kommt / Then entsteht genau eines.
- **AC-6:** Given die Umgebung / When `*` allein steht, gilt offen mit 20 bzw. dem Wert aus `NEW_ACCOUNTS_PER_DAY`; When ein Wert ungültig ist (`*,a`, `0`, `abc`, `10001`, Grenze ohne `*`) / Then endet der Start mit Code 1 und `door invalid: <VARIABLE>`, vor Datenbank und Port und ohne den Wert zu nennen.
- **AC-7:** Given offene Tür mit Grenze 1 / When sich zwei fremde Konten über die App anmelden / Then bekommt das erste eine Sitzung, das zweite 401 ohne Text, ohne Konto, Sitzung oder Apple-Token; das erste kommt danach erneut hinein.
- **AC-8:** Given offene Tür mit Grenze 1 / When zwei fremde Konten den Weg über claude.ai gehen / Then bekommt das erste ein Konto, das zweite `access_denied` ohne Konto und ohne Apple-Token; das Log nennt nur `account refused`.
- **AC-9:** Given der Dienst startet / When Liste, keine Angabe oder `*` gesetzt ist / Then steht genau eine Zeile `door: list`, `door: first account` bzw. `door: open, <N> new accounts per day` im Log, ohne Kontokennung; die bestehenden Tests der geschlossenen Tür bleiben in ihrer Aussage unverändert grün.
- **AC-10:** Given zwei Konten an der offenen Tür, beide mit Abschrift, Lieferung und Wunsch / When Konto B jedes Werkzeug der Werkzeugliste und jeden App-Weg mit eigenen und mit Kennungen von A benutzt / Then sieht und ändert B nichts von A, und Löschen von B lässt alle Daten von A unverändert; ein neues Werkzeug oder ein neuer App-Weg ohne Eintrag in der Prüfung macht den Test rot.
- **AC-11:** Given die fertige Änderung / When `server/scripts/test-local.sh` und die CI laufen / Then sind beide grün, ohne neue Abhängigkeit und ohne neue Migration.
- **AC-12 (nachgelagert):** Given der neue Stand / When er mit `deploy-habits.sh` und unveränderter Umgebungsdatei ausgerollt ist / Then antwortet `/health` über die öffentliche Adresse mit 200, der Dienst läuft auf dem neuen Stand und das Log zeigt `door: list`.
- **AC-13 (nachgelagert):** Given #318 ist ausgerollt und der Datenschutztext veröffentlicht (#335) / When die Tür geöffnet wird / Then zeigt das Log `door: open, 20 new accounts per day` und `/health` antwortet mit 200.
- **AC-14 (nachgelagert):** Given die Tür ist offen (nach AC-13) / When sich ein bisher unbekanntes Apple-Konto anmeldet, das nicht Hennings ist, und ohne eines von Hennings Geräten / Then bekommt es ein leeres eigenes Konto; womit das geschieht, wird vor dem Öffnen im Issue festgelegt.

## Nicht im Umfang

Das Öffnen selbst, #318, Datenschutztext (#335), App-Code, Tests an Hennings Geräten, Grenzen für Datenmengen je Konto.
