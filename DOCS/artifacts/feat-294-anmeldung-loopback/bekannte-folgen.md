# Bekannte Folgen der Loopback-Freigabe (#294), bewusst hingenommen

Stand 2026-12-12, Tech Lead. Nachtrag 1 der Gegenprüfung (Issue #294). Kein Code, nur die Entscheidung.

Der Dienst stuft ein Client-Dokument als `native` ein, wenn es selbst keinen `application_type` nennt und alle
Rücksprungadressen `http:` auf `localhost`, `127.0.0.1` oder `[::1]` zeigen (`server/src/oauth-provider.ts`,
`extraClientMetadata`). Den Vergleich macht dann die Bibliothek `oidc-provider` nach RFC 8252 §7.3: Host, Pfad und
Schema exakt, der Port frei. Zwei Folgen daraus hat der Adversary als LOW gemeldet; beide bleiben so:

- **F001 – leerer Port und Port 0 werden angenommen** (`http://localhost:/cb`, `http://localhost:0/cb`). Der Rücksprung
  geht dann auf Loopback Port 80 bzw. auf keinen nutzbaren Port, also immer auf den eigenen Rechner des Nutzers, nie auf
  ein fremdes Ziel. Der Code ist ohne den PKCE-Prüfwert des anfragenden Programms wertlos (PKCE bleibt Pflicht).
  Ein eigener Filter wäre Eigenbau neben der Bibliothek; darauf wird verzichtet.
- **F002 – ein Native-Dokument mit festem Port gilt für jeden Port dieses Hosts** (`http://localhost:8080/cb` lässt auch
  `:9999/cb` zu). Das ist der Wortlaut von RFC 8252 §7.3 („any port“) und genau die Fähigkeit, die Claude Code braucht.
  Betroffen sind nur Dokumente, die ausschließlich Loopback-Adressen nennen; ein gemischtes Dokument bleibt `web`
  (exakter Vergleich samt Port). Wer einen festen Port erzwingen will, nennt `application_type: web` im Dokument.

Würde eine der beiden Folgen stören, kippt nicht diese Notiz, sondern die Entscheidung „Bordmittel statt Eigenbau“
aus der Spec `DOCS/specs/infra/dienst-anmeldung-loopback.md`.

Grenze des Nachweises: Die Anmeldeprobe in `Scripts/probe-vorbedingungen.sh` (Schritt 3b) wurde nie gegen den alten
Stand des Dienstes rot gefahren; dass der alte Stand 400 lieferte, belegt `betrieb-nachweis.md` (vorher/nachher).
