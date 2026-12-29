# Kettenprobe: Welche Probe fährt welches Paar, und wird sie bei falschem Inhalt rot?

Zwei Tabellen zur Kettenprobe (#230, #262): Werkzeug von Claude → Dienst → App → Rückmeldung. Den Abgleich mit dem Verzeichnis der Paare, den Testdateien und den Belegen macht `Tests/release/test-kettenprobe-vollstaendig.sh`; ein neues Paar oder eine neue Probe ohne Zeile ist rot.

## Paar → Probe

Jedes Paar aus `Contracts/deliveries/vertrag/` nennt mindestens eine Probe `Klasse/testMethode` oder `keine: Begründung`. Die Proben aus `KettenprobePaareUITests` lesen das Verzeichnis zur Laufzeit; danach stehen die Proben, die das Paar namentlich und tiefer prüfen.

| Paar | Probe |
|---|---|
| `reminder-wirkung-ohne-ziel.json` | `KettenprobeErinnerungenUITests/testAC342_15_ErinnerungOhneZielKommtMitFassung3An`, `KettenprobeErinnerungenUITests/testAC342_16_AeltereAppBekommtErinnerungOhneZielNicht` |
| `reminder-wirkung-text-a.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `reminder-wirkung-text-b.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `reminder-wirkung-uhrzeit-a.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `reminder-wirkung-uhrzeit-b.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `reminder-wirkung-wochentage-a.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `reminder-wirkung-wochentage-b.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `reminder-wirkung-ziel-atem.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `reminder-wirkung-ziel-karte.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `reminder-wirkung-ziel-meditation.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `reminder-wirkung-ziel-stufenplan.json` | `KettenprobeErinnerungenUITests/testAC342_20_ErinnerungAufStufenplanKommtMitFassung3An`, `KettenprobeErinnerungenUITests/testAC342_21_AeltereAppBekommtErinnerungAufStufenplanNicht` |
| `reminder-wirkung-ziel-workout.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `s1-kraft-zu-hause.json` | `KettenprobePaareUITests/testAC09_Workouts`, `KettenprobeWorkoutUITests/testAC03_KraftZuHauseKommtAnUndIstStartbar`, `KettenprobeWorkoutUITests/testAC15_22_BisZumEndeNeustartUndRueckblick`, `KettenprobeWorkoutUITests/testAC16_AeltereAppLaesstNeueProgrammeWarten` |
| `s10-kraft-zu-hause-erinnerung.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `s10-schlaf-check-erinnerung.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `s10-wenn-dann-anker.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `s10-zazen-25-erinnerung.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `s10b-kraft-zu-hause-folgewoche.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `s10b-schlaf-check-taeglich.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `s10b-zazen-25-2000.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `s10c-abendruhe-taeglich.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `s10c-sechs-taeglich.json` | `KettenprobePaareUITests/testAC09_Erinnerungen` |
| `s11-wim-hof-sperrbildschirm.json` | `KettenprobePaareUITests/testAC09_Meditationen`, `KettenprobeMeditationUITests/testAC10c_SperrbildschirmHaeltGemeldetenZustand` |
| `s2-wim-hof-runden.json` | `KettenprobePaareUITests/testAC09_Meditationen`, `KettenprobeMeditationUITests/testAC10b_HaltenBisTippenFuehrtWeiter` |
| `s3-handy-beim-essen-weg.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC16_AeltereAppBekommtNurFassungEins` |
| `s4-zazen-25.json` | `KettenprobePaareUITests/testAC09_Meditationen`, `KettenprobeMeditationUITests/testAC02_ZazenKommtAnUndIstStartbar`, `KettenprobeMeditationUITests/testAC06_14_AendernUndZuruecknehmen`, `KettenprobeMeditationUITests/testAC08_UngueltigeLieferungAendertNichts`, `KettenprobeMeditationUITests/testAC23_ToterDienstVerliertNichts` |
| `s5-koerperreise-am-abend.json` | `KettenprobePaareUITests/testAC09_Meditationen`, `KettenprobeMeditationUITests/testAC07_16_AeltereAppLaesstLieferungMitHinweisWarten`, `KettenprobeMeditationUITests/testAC10a_SatzJeAbschnittErscheint` |
| `s6-schlaf-check.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC04_FrageKommtAnUndWirdBeantwortet`, `KettenprobeGewohnheitenUITests/testAC14_AendernUndZuruecknehmen`, `KettenprobeGewohnheitenUITests/testAC16_AeltereAppBekommtNurFassungEins` |
| `s7-dehnen-einfuehren.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC14_AendernUndZuruecknehmen`, `KettenprobeGewohnheitenUITests/testAC16_AeltereAppBekommtNurFassungEins` |
| `s8-meditation-einueben.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC04_15_22_EchteSitzungFuelltKarte`, `KettenprobeGewohnheitenUITests/testAC16_AeltereAppBekommtNurFassungEins` |
| `s9-kraft-dreimal-die-woche.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC12_WochenrhythmusWirdErreicht`, `KettenprobeGewohnheitenUITests/testAC16_AeltereAppBekommtNurFassungEins` |
| `zusatz-s1-huefte-oeffnen.json` | `KettenprobePaareUITests/testAC09_Workouts`, `KettenprobeWorkoutUITests/testAC16_AeltereAppLaesstNeueProgrammeWarten` |
| `zusatz-s1-paket-programm.json` | `KettenprobePaareUITests/testAC09_Workouts` |
| `zusatz-s1-paket-uebung.json` | `KettenprobePaareUITests/testAC09_Workouts` |
| `zusatz-s1-physio-ruecken.json` | `KettenprobePaareUITests/testAC09_Workouts`, `KettenprobeWorkoutUITests/testN5_UebungsfelderUndHinweisSindSichtbar` |
| `zusatz-s1-programm-eigene-uebung.json` | `KettenprobePaareUITests/testAC09_Workouts`, `KettenprobeWorkoutUITests/testAC11_EigeneUebungLaeuftImProgramm` |
| `zusatz-s1-seitenwechsel.json` | `KettenprobePaareUITests/testAC09_Workouts` |
| `zusatz-s1-tabata-klassisch.json` | `KettenprobePaareUITests/testAC09_Workouts`, `KettenprobeWorkoutUITests/testAC14_AendernUndZuruecknehmen`, `KettenprobeWorkoutUITests/testAC16_AeltereAppLaesstNeueProgrammeWarten` |
| `zusatz-s1-uebung-wandengel.json` | `KettenprobePaareUITests/testAC09_Workouts`, `KettenprobeWorkoutUITests/testAC11_EigeneUebungLaeuftImProgramm`, `KettenprobeWorkoutUITests/testN5_UebungsfelderUndHinweisSindSichtbar` |
| `zusatz-s2-abendatem-kreis.json` | `KettenprobePaareUITests/testAC09_Meditationen`, `KettenprobeGewohnheitenUITests/testAC04_15_22_EchteSitzungFuelltKarte` |
| `zusatz-s2-anhalte-tabelle.json` | `KettenprobePaareUITests/testAC09_Meditationen` |
| `zusatz-s2-kreis-flach.json` | `KettenprobePaareUITests/testAC09_Meditationen` |
| `zusatz-s4-einschlafen-still.json` | `KettenprobePaareUITests/testAC09_Meditationen` |
| `zusatz-s4-gehmeditation.json` | `KettenprobePaareUITests/testAC09_Meditationen` |
| `zusatz-s4-sitzen-ausklang.json` | `KettenprobePaareUITests/testAC09_Meditationen` |
| `zusatz-s4-stille-kurz.json` | `KettenprobePaareUITests/testAC09_Meditationen`, `KettenprobeMeditationUITests/testAC15_22_BisZumEndeNeustartUndRueckblick`, `KettenprobeMeditationUITests/testAC23_ToterDienstVerliertNichts` |
| `zusatz-s5-leitsatz-tag.json` | `KettenprobePaareUITests/testAC09_Meditationen` |
| `zusatz-s5-metta.json` | `KettenprobePaareUITests/testAC09_Meditationen` |
| `zusatz-s5-muskelentspannung.json` | `KettenprobePaareUITests/testAC09_Meditationen` |
| `zusatz-s5-startgong-runden.json` | `KettenprobePaareUITests/testAC09_Meditationen` |
| `zusatz-s5-satz-gelassenheit.json` | `KettenprobeSatzUITests/testSatzKommtAnUndGehtMitDerRuecknahme` |
| `zusatz-s6-abendrueckblick.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten` |
| `zusatz-s6-bestand-bewusstsein.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC12_JedeAntwortartWirdEingetragen` |
| `zusatz-s6-bestand-ja-nein.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC12_JedeAntwortartWirdEingetragen`, `KettenprobeGewohnheitenUITests/testAC08_12_ZielStufeAufGelieferteGewohnheit` |
| `zusatz-s6-bestand-stufen.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC12_JedeAntwortartWirdEingetragen` |
| `zusatz-s6-bestand-vermeiden.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC12_JedeAntwortartWirdEingetragen` |
| `zusatz-s6-bestand-zaehler.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC12_JedeAntwortartWirdEingetragen` |
| `zusatz-s6-dankbarkeit.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC04_FrageKommtAnUndWirdBeantwortet` |
| `zusatz-s7-abendroutine.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC12_22_StufenplanBisZumEnde`, `KettenprobeGewohnheitenUITests/testAC22_TageswechselUmMitternacht` |
| `zusatz-s7-meditation-einueben.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten` |
| `zusatz-s8-bewegung-am-tag.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten` |
| `zusatz-s8-noalc.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten` |
| `zusatz-s8-tracker-claude.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC08_12_ZielStufeAufGelieferteGewohnheit` |
| `zusatz-s9-dehnen-zweimal-die-woche.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten` |
| `zusatz-s9-wochenrueckblick-sonntag.json` | `KettenprobePaareUITests/testAC09_Gewohnheiten`, `KettenprobeGewohnheitenUITests/testAC04_FrageKommtAnUndWirdBeantwortet` |

## Probe → Gegenprobe

`KETTE_GEGENPROBE=1 Scripts/kettenprobe.sh Klasse/` fährt eine Klasse gegen einen Prüfdienst, der jeden Aufruf eines schreibenden Werkzeugs verfälscht, bevor er den Dienst erreicht (`verfaelscht` in `server/test/kettendienst.ts`): Texte, Symbol, Sekunden, Wiederholungen, Runden, Minuten, Zahl der Tage je Woche, Tagesziel und Uhrzeit. Nie verfälscht werden Namen, Kennungen, Auswahlwerte, Wochentage, Startdatum und Stufenlänge; Lesewerkzeuge bleiben unverändert. Jeder verfälschte Wert bleibt gültig, der Dienst nimmt die Lieferung also an.

`rot` heißt: Die Probe muss dabei scheitern. `grün: Grund` heißt: Sie darf bestehen, weil sie keine verfälschten Angaben vergleicht. Bleibt eine andere Probe grün, ist der Lauf nicht bestanden. Der Lauf nennt zu jeder roten Probe den ersten Befund; er soll den falschen Inhalt nennen, keine Störung. Belege: `DOCS/artifacts/s13-kettenprobe-230/kettenprobe-<bereich>-gegenprobe-*`.

**Gegenprobe Rückweg (#302):** `KETTE_GEGENPROBE=rueckweg Scripts/kettenprobe.sh RueckwegGewohnheitenUITests/` verfälscht stattdessen den Body von `POST /app/transcript` (Tage, Werte, Notizen, Antworten, Ziele, `completed`, Sitzungen; `generatedAt` bleibt), Schreibwerkzeuge bleiben echt. Jede der 12 Proben ist rot oder steht hier mit Grund als grün. Im Lauf vom 15.12.2026 (Stand dda81792+lokal) waren alle 12 Proben rot, auch `testAntwortWaehrendStoerungWirdNachgeholt`, weil sie den nachgeholten Wert vergleicht; deshalb steht keine Rückweg-Probe mit Grund als grün in der Tabelle. Rohprotokolle liegen unter `DOCS/artifacts/302-nacharbeit-kettenprobe/`.

| Probe | Gegenprobe |
|---|---|
| `KettenprobeMeditationUITests/testAC01_18_20_AnmeldungErreichtDienstUndUeberstehtNeustart` | grün: prüft nur die Anmeldung, es gibt keine Lieferung |
| `KettenprobeMeditationUITests/testAC02_ZazenKommtAnUndIstStartbar` | rot |
| `KettenprobeMeditationUITests/testAC06_14_AendernUndZuruecknehmen` | rot |
| `KettenprobeMeditationUITests/testAC07_16_AeltereAppLaesstLieferungMitHinweisWarten` | grün: prüft nur, ob und wann die Lieferung ankommt; denselben Inhalt vergleicht testAC10a |
| `KettenprobeMeditationUITests/testAC08_UngueltigeLieferungAendertNichts` | rot |
| `KettenprobeMeditationUITests/testAC10a_SatzJeAbschnittErscheint` | rot |
| `KettenprobeMeditationUITests/testAC10b_HaltenBisTippenFuehrtWeiter` | rot |
| `KettenprobeMeditationUITests/testAC10c_SperrbildschirmHaeltGemeldetenZustand` | rot |
| `KettenprobeMeditationUITests/testAC15_22_BisZumEndeNeustartUndRueckblick` | rot |
| `KettenprobeMeditationUITests/testAC23_ToterDienstVerliertNichts` | grün: prüft nur, ob und wann die Lieferung ankommt; dieselben Inhalte vergleichen testAC02 und testAC15_22 |
| `KettenprobeSatzUITests/testSatzKommtAnUndGehtMitDerRuecknahme` | rot |
| `KettenprobeWorkoutUITests/testAC03_KraftZuHauseKommtAnUndIstStartbar` | rot |
| `KettenprobeWorkoutUITests/testAC11_EigeneUebungLaeuftImProgramm` | rot |
| `KettenprobeWorkoutUITests/testAC14_AendernUndZuruecknehmen` | rot |
| `KettenprobeWorkoutUITests/testAC15_22_BisZumEndeNeustartUndRueckblick` | rot |
| `KettenprobeWorkoutUITests/testAC16_AeltereAppLaesstNeueProgrammeWarten` | rot |
| `KettenprobeWorkoutUITests/testN5_UebungsfelderUndHinweisSindSichtbar` | rot |
| `KettenprobeGewohnheitenUITests/testAC04_FrageKommtAnUndWirdBeantwortet` | rot |
| `KettenprobeGewohnheitenUITests/testAC12_JedeAntwortartWirdEingetragen` | rot |
| `KettenprobeGewohnheitenUITests/testAC04_15_22_EchteSitzungFuelltKarte` | rot |
| `KettenprobeGewohnheitenUITests/testAC12_WochenrhythmusWirdErreicht` | rot |
| `KettenprobeGewohnheitenUITests/testAC08_12_ZielStufeAufGelieferteGewohnheit` | grün: prüft die Verknüpfung über die vergebene Kennung, den Namen und die Zahl der Tage, die nie verfälscht werden |
| `KettenprobeGewohnheitenUITests/testAC12_22_StufenplanBisZumEnde` | rot |
| `KettenprobeGewohnheitenUITests/testAC22_TageswechselUmMitternacht` | rot |
| `KettenprobeGewohnheitenUITests/testAC14_AendernUndZuruecknehmen` | rot |
| `KettenprobeGewohnheitenUITests/testAC16_AeltereAppBekommtNurFassungEins` | grün: prüft nur, welche Lieferung ankommt; die Inhalte vergleichen testAC04, testAC12 und testAC14 |
| `KettenprobeErinnerungenUITests/testAC05_21_EchteMitteilungOeffnetDenInhalt` | rot |
| `KettenprobeErinnerungenUITests/testAC13_JedesZielGeplantUndGeoeffnet` | rot |
| `KettenprobeErinnerungenUITests/testAC13_ErledigtEntfaellt` | rot |
| `KettenprobeErinnerungenUITests/testAC14_AendernUndZuruecknehmen` | rot |
| `KettenprobeErinnerungenUITests/testAC16_AeltereAppBekommtNeueZieleNicht` | rot |
| `KettenprobeErinnerungenUITests/testAC342_15_ErinnerungOhneZielKommtMitFassung3An` | rot |
| `KettenprobeErinnerungenUITests/testAC342_16_AeltereAppBekommtErinnerungOhneZielNicht` | grün: prüft nur, ob die Lieferung ankommt; denselben Inhalt vergleicht testAC342_15 |
| `KettenprobeErinnerungenUITests/testAC342_20_ErinnerungAufStufenplanKommtMitFassung3An` | rot |
| `KettenprobeErinnerungenUITests/testAC342_21_AeltereAppBekommtErinnerungAufStufenplanNicht` | grün: prüft nur, ob die Lieferung ankommt; denselben Inhalt vergleicht testAC342_20 |
| `KettenprobePaareUITests/testAC09_Meditationen` | rot |
| `KettenprobePaareUITests/testAC09_Workouts` | rot |
| `KettenprobePaareUITests/testAC09_Gewohnheiten` | rot |
| `KettenprobePaareUITests/testAC09_Erinnerungen` | rot |
| `KettenprobePaareUITests/testAC09_KeinPaarOhneGruppe` | grün: prüft nur das Verzeichnis der Paare, es gibt keine Lieferung |
| `KettenprobeLesenUITests/testAC17_LesewerkzeugePassenZumStand` | rot |
| `KettenprobeLesenUITests/testAC23_ToterDienstVerliertInKeinemBereichEtwas` | rot |
| `KettenprobeLesenUITests/test338_OhneZustimmungStilleDannSofortAbgleich` | grün: prüft nur, ob und wann die Lieferung ankommt; denselben Inhalt vergleicht `KettenprobeMeditationUITests/testAC02_ZazenKommtAnUndIstStartbar` |
| `KettenprobeLoeschenUITests/testN4_GeloeschteMeditationBleibtWeg` | rot |
| `KettenprobeLoeschenUITests/testN4_GeloeschtesProgrammBleibtWeg` | rot |
| `KettenprobeLoeschenUITests/testN4_GeloeschteGewohnheitenBleibenWeg` | rot |
