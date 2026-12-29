//
//  KettenprobeSatzUITests.swift
//  LeanHealthTimerUITests
//
//  #396: Kette Werkzeug `meditation_text_set` → Dienst → App → Abschrift, am lokalen Pruefdienst.
//  Aufruf: Scripts/kettenprobe.sh KettenprobeSatzUITests/   (nie direkt, sonst fehlt der Pruefdienst)
//  Satz aus dem Paar `zusatz-s5-satz-gelassenheit.json`, nie als Literal.
//

import XCTest

final class KettenprobeSatzUITests: KettenprobeUITestCase {
    private let fassungen = "1,2,3,4"

    private func satzfeld() -> String {
        let feld = app.meditationElement("meditation.introText")
        XCTAssertTrue(feld.waitForExistence(timeout: 15), "meditation.introText fehlt")
        return "\(feld.label) \(feld.value as? String ?? "")"
    }

    /// Verhalten: Given angemeldet mit einer App, die Fassung 4 meldet, When Claude einen Satz setzt, Then steht er nach dem
    /// Abholen ohne Zutun im Meditations-Tab, die Abschrift meldet ihn mit Kennung; die Ruecknahme nimmt ihn wieder weg.
    func testSatzKommtAnUndGehtMitDerRuecknahme() throws {
        let paar = try KettenprobePaar("zusatz-s5-satz-gelassenheit.json")
        let satz = try XCTUnwrap(paar.input["text"] as? String, "input.text fehlt")
        try anmelden(fassungen: fassungen)
        let bestellung = try liefere(paar)
        try holeAb(fassungen: fassungen)
        try warteAufAngenommen(bestellung.deliveryId)
        XCTAssertTrue(satzfeld().contains(satz), "Gelieferter Satz fehlt im Meditations-Tab: \(satzfeld())")
        bild("satz-geliefert")
        let gemeldet = try gelesen("overview")["meditationText"] as? KetteJson
        XCTAssertEqual(gemeldet?["text"] as? String, satz, "Abschrift meldet den Satz nicht: \(String(describing: gemeldet))")
        XCTAssertEqual(gemeldet?["itemId"] as? String, bestellung.itemId)
        app.terminate()

        var ruecknahme = try paar.eingabe("withdraw")
        ruecknahme["itemId"] = bestellung.itemId
        let zurueck = try gelesen("item_withdraw", ruecknahme)
        let id = try XCTUnwrap(zurueck["deliveryId"] as? String, "item_withdraw ohne deliveryId: \(zurueck)")
        try holeAb(fassungen: fassungen)
        try warteAufAngenommen(id)
        XCTAssertFalse(satzfeld().contains(satz), "Satz steht nach der Ruecknahme noch da: \(satzfeld())")
        try holeAb(fassungen: fassungen)
        XCTAssertNil(try gelesen("overview")["meditationText"], "Abschrift meldet nach der Ruecknahme noch einen Satz")
    }
}
