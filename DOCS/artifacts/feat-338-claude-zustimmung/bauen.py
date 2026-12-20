"""Baut index.html (Entwurf #338) aus einem Satz Textbausteine, hell und dunkel gleich."""
import pathlib
D = pathlib.Path(__file__).parent
APPLE = '<svg width="13" height="16" viewBox="0 0 170 170" fill="currentColor"><path d="M150 130c-3 7-6 13-10 19-6 8-10 13-14 16-6 5-11 8-18 8-4 0-10-1-16-4-6-2-12-4-17-4s-11 2-17 4c-6 3-11 4-15 4-6 0-12-3-18-8-4-4-9-9-15-18C-4 127-3 73 25 56c8-5 15-7 23-7 5 0 11 2 18 4 8 3 12 4 15 4 2 0 8-2 17-5 8-3 15-4 21-4 15 1 27 7 35 19-14 8-21 20-21 35 0 12 4 22 13 30 4 4 8 6 13 8zM119 7c0 9-3 18-10 26-8 10-18 15-29 14 0-10 4-19 11-27C98 11 110 5 119 1z"/></svg>'
DATEN = '''<div class="hd">Das wird weitergegeben</div><div class="grp">
<div class="txt"><b>An unseren Dienst</b><br>Deine Übungen, Programme, Gewohnheiten und Erinnerungen, deine Einheiten, Antworten und Notizen der letzten 90 Tage und deine Serien. Die App sendet sie, solange du angemeldet bist.</div>
<div class="txt ln"><b>An Claude, den KI-Dienst von Anthropic</b><br>Dieselben Daten, wenn du Claude verbindest und um etwas bittest.</div>
<div class="txt ln">Diese Daten können etwas über deine Gesundheit aussagen.</div>
<div class="txt ln blue">Datenschutzerklärung</div></div>'''
WIDERRUF = '<div class="ft">Du kannst jederzeit widerrufen: „Verbindung trennen“ beendet die Weitergabe und löscht deine Daten bei unserem Dienst.</div>'
INTRO = '<div class="grp"><div class="txt">Melde dich mit Apple an, dann kann Claude dir Übungen und Programme liefern. Ohne Anmeldung verlässt nichts dieses iPhone.</div>%s</div>'
def nav(t): return f'<div class="st"><span>09:41</span></div><div class="nav"><span class="rd">‹</span><b>{t}</b><span class="rd hid">‹</span></div>'
def a(on):
    return nav('Claude') + '<div class="sc">' + INTRO % '' + DATEN + f'''<div class="grp gap"><div class="txt sw"><span>Ich stimme der Weitergabe zu, auch der Angaben zu meiner Gesundheit.</span><i class="tg {'on' if on else ''}"></i></div>
<div class="apple {'' if on else 'off'}">{APPLE} Mit Apple anmelden</div></div>{WIDERRUF}</div>'''
def blatt(titel, text, zwei):
    return f'<div class="st"><span>09:41</span></div><div class="shade"></div><div class="sheet"><div class="grab"></div><h4>{titel}</h4><p>{text}</p>{DATEN}{WIDERRUF}<div class="big">Zustimmen</div><div class="sec">{zwei}</div></div>'
BESTAND = blatt('Claude braucht deine Zustimmung', 'Bis du zustimmst, sendet die App nichts und holt nichts Neues von Claude ab.', 'Nicht zustimmen und abmelden')
B1 = nav('Claude') + '<div class="sc">' + INTRO % '<div class="txt ln blue">Weiter …</div>' + '</div>'
B2 = blatt('Deine Daten und Claude', 'Bevor du dich anmeldest, brauchen wir deine Zustimmung.', 'Nicht jetzt')
EIN = '''<div class="st"><span>09:41</span></div><div class="nav"><span class="rd hid">‹</span><b>Einstellungen</b><span class="rd wide">Fertig</span></div><div class="sc"><div class="hd">Claude</div><div class="grp"><div class="txt sw"><span>Claude-Verbindung</span><span class="mut">Nicht angemeldet ›</span></div></div><div class="ft">Claude kann dir Übungen und Programme in die App liefern.</div>
<div class="grp gap"><div class="txt blue"><svg class="sy" viewBox="0 0 24 24"><circle cx="12" cy="12" r="7.5"/><circle cx="12" cy="12" r="3"/><path d="M12 1.5v3M12 19.5v3M1.5 12h3M19.5 12h3M4.6 4.6l2.1 2.1M17.3 17.3l2.1 2.1M4.6 19.4l2.1-2.1M17.3 6.7l2.1-2.1"/></svg>System‑Einstellungen öffnen</div><div class="txt ln blue"><svg class="sy" viewBox="0 0 24 24"><path d="M7 13V5.5a1.4 1.4 0 0 1 2.8 0V11V3.4a1.4 1.4 0 0 1 2.8 0V11V4.4a1.4 1.4 0 0 1 2.8 0V12V7a1.4 1.4 0 0 1 2.8 0v8.5c0 4-2.6 7-6.2 7-3 0-4.600-1.300-6-3.800L3.300 14.600c-.900-1.700 1-2.900 2.200-1.500z"/></svg>Datenschutzerklärung</div></div></div>'''
def ph(m, inner, cap): return f'<figure><div class="ph {m}">{inner}</div><figcaption>{cap}</figcaption></figure>'
def img(f, cap): return f'<figure><img class="shot" src="{f}" alt="{cap}"><figcaption>{cap}</figcaption></figure>'
def beide(inner, cap): return ph('l', inner, cap + ', hell') + ph('d', inner, cap + ', dunkel')
def teil(t, s, *f): return f'<section><h2>{t}</h2><p>{s}</p><div class="row">{"".join(f)}</div></section>'
CSS = '''
:root{color-scheme:light dark;--bg:light-dark(#fff,#0c0c0e);--ink:light-dark(#111114,#f2f2f5);--mute:light-dark(#5b5b63,#a3a3ad)}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.5 -apple-system,system-ui,sans-serif}
main{max-width:1400px;margin:0 auto;padding:32px 16px}h1{font-size:32px;margin:0 0 8px}h2{font-size:22px;margin:40px 0 4px}p{max-width:70ch;margin:0;color:var(--mute)}
.row{display:flex;flex-wrap:wrap;gap:24px;margin-top:18px}figure{margin:0;width:320px;max-width:100%}figcaption{font-size:14px;color:var(--mute);margin-top:8px}
.shot,.ph{width:320px;max-width:100%;height:696px;border-radius:40px;border:7px solid #1c1c1e;display:block}.shot{object-fit:cover}
.ph{position:relative;overflow:hidden;font:13px/1.33 -apple-system,system-ui,sans-serif;background:var(--g);color:var(--t)}
.l{--g:#f2f2f7;--c:#fff;--t:#000;--s:#6c6c70;--l:#e0e0e5;--b:#007aff;--o:#e3e3e8}.d{--g:#000;--c:#1c1c1e;--t:#fff;--s:#98989f;--l:#38383a;--b:#0a84ff;--o:#39393d}
.st{padding:12px 30px 0;font-weight:600;font-size:12px}.nav{display:flex;align-items:center;justify-content:space-between;padding:8px 12px 10px;font-size:14px}
.rd{min-width:34px;height:34px;border-radius:17px;background:var(--c);display:grid;place-items:center;font-size:20px;box-shadow:0 1px 6px #0002}.wide{font-size:13px;padding:0 10px}.hid{visibility:hidden}
.sc{padding:0 12px}.grp{background:var(--c);border-radius:18px;overflow:hidden}.gap{margin-top:12px}.txt{padding:9px 14px;margin:0}.ln{box-shadow:inset 0 .5px 0 var(--l)}
.hd{font-weight:600;color:var(--s);margin:13px 14px 5px}.ft{font-size:11px;color:var(--s);margin:6px 14px 0}.blue{color:var(--b)}.mut{color:var(--s)}
.sy{width:18px;height:18px;fill:none;stroke:currentColor;stroke-width:1.6;stroke-linecap:round;vertical-align:-4px;margin-right:12px}.sw{display:flex;align-items:center;justify-content:space-between;gap:12px}.tg{flex:none;width:46px;height:27px;border-radius:14px;background:var(--o);position:relative}.tg:after{content:"";position:absolute;left:2px;top:2px;width:27px;height:23px;border-radius:12px;background:#fff}
.tg.on{background:#34c759}.tg.on:after{left:17px}.apple{margin:4px 14px 12px;height:38px;border-radius:7px;background:var(--t);color:var(--c);display:flex;gap:6px;align-items:center;justify-content:center;font-weight:600}.off{opacity:.3}
.shade{position:absolute;inset:0;background:#0006}.sheet{position:absolute;inset:44px 0 0;background:var(--g);border-radius:26px 26px 0 0;padding:8px 12px}.grab{width:36px;height:4px;border-radius:2px;background:var(--s);opacity:.5;margin:0 auto 12px}
.sheet h4{font-size:18px;margin:0 14px 4px}.sheet p{margin:0 14px;color:var(--t)}.big{margin:16px 4px 0;height:44px;border-radius:22px;background:var(--b);color:#fff;display:grid;place-items:center;font-size:15px;font-weight:600}.sec{text-align:center;color:var(--b);padding:13px;font-size:14px}
'''
html = f'''<!DOCTYPE html><html lang="de"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Claude: Zustimmung zur Weitergabe</title><style>{CSS}</style></head><body><main>
<h1>Claude: Zustimmung zur Weitergabe</h1><p>Vor der Anmeldung steht, welche Daten wohin gehen. Erst nach der Zustimmung geht es weiter.</p>
{teil('Heute','Die Seite nennt nicht, welche Daten weitergegeben werden. Das dunkle Bild zeigt den Testknopf statt des Apple-Knopfs.',img('heute-hell.png','Heute, hell'),img('heute-dunkel.png','Heute, dunkel'))}
{teil('Entwurf A (Empfehlung): alles auf einer Seite','Daten, Schalter und Anmeldung stehen zusammen. Der Apple-Knopf ist gesperrt, bis der Schalter an ist.',beide(a(False),'Vor der Zustimmung'),beide(a(True),'Nach der Zustimmung'))}
{teil('Entwurf B (Alternative): eigenes Blatt','Die Seite bleibt kurz. „Weiter …“ öffnet ein Blatt mit den Daten; nach „Zustimmen“ erscheint der Apple-Knopf auf der Seite.',ph('l',B1,'Seite, hell'),beide(B2,'Blatt'))}
{teil('Wer schon angemeldet ist (bei A und B gleich)','Das Blatt kommt beim nächsten Start der App. Wischt man es weg, fragt die App beim nächsten Start wieder; bis dahin sendet sie nichts.',beide(BESTAND,'Frage beim Start'))}
{teil('Link in den Einstellungen (bei A und B gleich)','Die Datenschutzerklärung ist auch ohne Claude erreichbar.',img('heute-einstellungen-hell.png','Heute, hell'),beide(EIN,'Neu, unterer Teil'))}
</main></body></html>'''
(D / 'index.html').write_text(html)
