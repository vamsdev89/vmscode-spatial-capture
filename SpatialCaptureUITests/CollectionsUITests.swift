import XCTest

final class CollectionsUITests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(es)", "-AppleLocale", "es_MX"]
        app.launchEnvironment["DEMO_MODELS"] = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().appending(path: "Fixtures").path()
        app.launch()
    }

    @MainActor
    func testBrowseCollectionAndViewModel() throws {
        XCTAssertTrue(app.staticTexts["Colecciones"].firstMatch.waitForExistence(timeout: 20))
        sleep(4)
        capture("1-colecciones")

        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Mercado'")).firstMatch.tap()
        let pear = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Pera'")).firstMatch
        XCTAssertTrue(pear.waitForExistence(timeout: 5))
        sleep(1)
        capture("2-coleccion")

        pear.tap()
        let viewer = app.descendants(matching: .any)["visor3D"].firstMatch
        XCTAssertTrue(viewer.waitForExistence(timeout: 10))
        viewer.swipeLeft()
        sleep(2)
        capture("3-objeto")
    }

    @MainActor
    func testCreateCollectionAndDeleteIt() throws {
        app.buttons["Crear colección"].firstMatch.tap()
        let name = app.textFields["Nombre"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Tenis")
        capture("4-nueva-coleccion")
        app.buttons["Guardar"].tap()

        let tile = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Tenis'")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        tile.tap()
        XCTAssertTrue(app.staticTexts["Sin objetos todavía"].waitForExistence(timeout: 5))
        capture("5-coleccion-vacia")

        app.buttons["Más opciones"].tap()
        app.buttons["Borrar colección"].tap()
        let warning = app.staticTexts["También se borran sus objetos, modelos y fotos. No se puede deshacer."]
        XCTAssertTrue(warning.waitForExistence(timeout: 5))
        capture("6-confirmar-borrado")
        app.buttons["Borrar colección"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Colecciones"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(tile.waitForExistence(timeout: 2))
    }

    @MainActor
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
