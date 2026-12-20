---
entity_id: feat-338-claude-zustimmung
type: feature
created: 2026-12-20
status: draft
workflow: feat-338-claude-zustimmung
issue: 338
---

# Mini-Spec: Zustimmung zur Datenweitergabe vor der Claude-Anmeldung (#338)

Teil von #326, vor #336 und #329.

## Für den PO

**Von Claude lieferbar: nein** (Zugang zur Claude-Verbindung, kein neuer Inhalt).

Vor der Anmeldung steht, welche Daten an unseren Dienst und an Claude gehen. Der Apple-Knopf ist gesperrt, bis der
Schalter „Ich stimme der Weitergabe zu …“ an ist. Wer schon angemeldet ist, wird beim nächsten Start einmal gefragt;
bis zum Ja sendet die App nichts und holt nichts ab. In den Einstellungen steht ein Link zur Datenschutzerklärung.

**Freigegeben am 2026-12-20:** Variante A, der Wortlaut der App und der Wortlaut des Datenschutztexts, je Deutsch und
Englisch: https://github.com/henemm/Meditationstimer/issues/338#issuecomment-7885221505. Entwurf (heute/neu, hell/dunkel):
`DOCS/artifacts/feat-338-claude-zustimmung/`.

## Problem

Die Anmeldeseite nennt die weitergegebenen Daten nicht. App Review 5.1.2(i) verlangt, die Weitergabe an KI-Dienste
Dritter zu nennen und vorher die ausdrückliche Zustimmung einzuholen; für Gesundheitsdaten verlangt sie Art. 9 DSGVO.
Auch der Link zur Datenschutzerklärung fehlt in der App (5.1.1(i)).

## Änderung

- `AccountState`: Zustimmung als Fassungsnummer und Zeitpunkt in UserDefaults (`claudeConsentVersion`, `claudeConsentAt`),
  gültig nur bei gleicher Fassung (heute 1). Ohne sie wirft `beginSignIn`, und `withSession` gibt nil. Damit sind Versand
  und Abholen an einer Stelle gesperrt; `ClaudeSync` bleibt unverändert. Jedes Ende der Sitzung (Abmelden, Trennen,
  Sitzung beim Dienst unbekannt) löscht die Zustimmung. Abmelden und Trennen gehen auch ohne Zustimmung.
- `ClaudeSettingsView`: Abschnitt „Das wird weitergegeben“, Schalter, gesperrter Apple-Knopf (dunkel weiß wie im Entwurf),
  Hinweis zum Widerruf. Gemeinsame Teile auch im Blatt „Claude braucht deine Zustimmung“ für schon Angemeldete. Das Blatt
  kommt beim App-Start und, falls weggewischt, auch beim Öffnen der Claude-Seite (kein neuer Text).
- `Meditationstimer_iOSApp`: zeigt das Blatt; nach „Zustimmen“ ein Abgleich über `ClaudeSyncTrigger`.
- `SettingsSheet`: Link „Datenschutzerklärung“ unter „System-Einstellungen öffnen“, auch ohne Claude-Verbindung. App auf
  Deutsch: `https://www.henemm.com/privacy-policy/`, sonst `https://www.henemm.com/privacy-policy-en/`.
- `ClaudeWiring`: reicht `defaults` durch; Startargument `uitest-claude-signed-in` (nur DEBUG, nur mit `enable-testing`)
  startet angemeldet ohne Zustimmung.
- `Localizable.xcstrings`: die freigegebenen Texte DE/EN.
- Datenschutztext: beide Absätze in `DOCS/artifacts/docs-335-datenschutztext/entwurf-de.md` und `-en.md`, Abschnitt 4;
  Pflichtaussagen in `Tests/release/test-335-datenschutztext.sh`. Die Website zieht erst mit dem Bau #336 nach, weil erst
  dieser Bau die Zustimmung einholt (Vermerk an #336). #337 ändert nur „Werte aus Apple Health“ im selben Abschnitt.
- Doku: `openspec/specs/integrations/claude-anmeldung.md`, `Meditationstimer iOS/CLAUDE.md`, Startargument in `CLAUDE.md`.

## Alternativen

- **B, eigenes Blatt vor der Anmeldung:** kürzere Seite, ein Schritt mehr. Vom PO verworfen.
- **Zustimmung beim Dienst speichern:** belegbar je Konto, braucht aber Serverumbau und einen Versand vor der Zustimmung.
  Verworfen. Keine ADR betroffen (ADR 0002 regelt Inhalte, nicht den Zugang).

## Scope

Fünf Swift-Dateien plus Textkatalog, etwa +190/−15 Zeilen App-Code, keine neue Datei, Berechtigung oder Abhängigkeit.
Neue UserDefaults-Schlüssel: `claudeConsentVersion`, `claudeConsentAt`.

## Acceptance Criteria

- **AC-1:** Given abgemeldet und ohne Zustimmung / When die Claude-Seite öffnet / Then stehen dort beide Empfänger mit den Daten, der Gesundheitshinweis, der Link und der Widerruf, und der Anmeldeknopf ist gesperrt; `beginSignIn` wirft.
- **AC-2:** Given der Schalter ist an / When angemeldet wird / Then gelingt die Anmeldung wie bisher; Schalter wieder aus sperrt den Knopf erneut.
- **AC-3:** Given eine gespeicherte Sitzung ohne gültige Zustimmung / When ein Abgleich läuft / Then geht keine einzige Anfrage an den Dienst, weder Abholen noch Abschrift.
- **AC-4:** Given schon angemeldet ohne gültige Zustimmung / When die App startet / Then erscheint das Blatt; „Zustimmen“ speichert die Zustimmung und stößt sofort einen Abgleich an.
- **AC-5:** Given das Blatt ist offen / When „Nicht zustimmen und abmelden“ getippt wird / Then ist die App abgemeldet und es wurde keine Abschrift gesendet.
- **AC-6:** Given das Blatt wurde weggewischt / When die App neu startet oder die Claude-Seite öffnet / Then fragt sie wieder, und bis dahin bleibt AC-3 gültig.
- **AC-7:** Given Zustimmung und Sitzung / When Abmelden, Trennen oder eine beim Dienst unbekannte Sitzung die Verbindung beendet / Then ist die Zustimmung gelöscht, und die nächste Anmeldung verlangt sie neu.
- **AC-8:** Given die Einstellungen mit oder ohne Claude-Verbindung / When man nach unten geht / Then steht dort der Link „Datenschutzerklärung“ mit der deutschen Adresse bei deutscher App und sonst der englischen.
- **AC-9:** Given die Entwürfe des Datenschutztexts DE und EN / When die Textprüfung läuft / Then enthalten beide die Absätze zu Zustimmung und Widerruf im freigegebenen Wortlaut bei gleichem Aufbau.

## Was darf sich nicht ändern

- Abmelden und Verbindung trennen funktionieren auch ohne Zustimmung.
- Abgleich, Rückmeldung und Löschung laufen mit Zustimmung wie bisher; eine abgebrochene Anmeldung behält die Zustimmung.
- Geliefertes bleibt beim Abmelden und beim Nein auf dem iPhone.

## Test Plan

Erst rot, dann grün, alles automatisch.

- Unit: `AccountStateTests` (AC-1, 2, 7), `ClaudeSyncTests` (AC-3, Zahl der Anfragen 0), `ClaudeEinstellungenTests` (AC-4, 8: Anstoß, Adresse je Sprache, Wortlaut), `ClaudeWiringTests`.
- UI (`ClaudeEinstellungenUITests`): Knopf gesperrt bis Schalter an, Anmeldung, Blatt mit Zustimmen, mit Nein und weggewischt, Link in den Einstellungen.
- Kettenprobe: Die Anmeldehelfer schalten die Zustimmung vorher ein; eine Klasse im Gesamtablauf als Beleg gegen den lokalen Dienst.
- Shell: `Tests/release/test-335-datenschutztext.sh` (AC-9).

## Definition of Done

- AC-1 bis AC-9 durch automatische Tests belegt, betroffene Unit- und UI-Tests grün (`Executed N tests`, N ≥ 1), eine Kettenprobe grün.
- Der Ablauf ist im Simulator mit dem fertigen Stand durchgespielt, Bilder hell und dunkel liegen im Issue.
- Doku fortgeschrieben, Vermerk zur Veröffentlichung des Datenschutztexts steht an #336.
