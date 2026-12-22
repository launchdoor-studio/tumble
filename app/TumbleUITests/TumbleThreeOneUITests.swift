import XCTest

final class TumbleThreeOneUITests: XCTestCase {
    @MainActor
    func testFirstPostcardOnboardingEndsOnTheCamera() {
        let app = XCUIApplication()
        app.launchArguments = ["-introductionDemo", "-cameraDemo", "-clearDraft"]
        app.launch()

        let start = app.buttons["Make your first postcard"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.staticTexts["What are you making today?"].waitForExistence(timeout: 3))
        app.buttons["Family"].tap()

        // The answer's film is loaded and the rest of the camera waits.
        XCTAssertTrue(app.buttons["Take photo"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Warm Archive loaded"].exists)
        XCTAssertFalse(app.buttons["Collection"].isEnabled)
        XCTAssertFalse(app.buttons["Settings"].isEnabled)
        app.buttons["Take photo"].tap()

        // The print develops and opens as the first postcard, not Finish.
        let turn = app.buttons["Turn it over"]
        XCTAssertTrue(turn.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Adjust"].exists)
        turn.tap()
        let note = app.textFields["Note on the back"]
        XCTAssertTrue(note.waitForExistence(timeout: 3))
        XCTAssertEqual(note.value as? String, "Thinking of you.")
        app.buttons["Save postcard"].tap()

        let startShooting = app.buttons["Start shooting"]
        XCTAssertTrue(startShooting.waitForExistence(timeout: 10), "The first postcard was not saved")
        XCTAssertTrue(app.staticTexts["Your first postcard is saved"].exists)
        startShooting.tap()
        // Consent is asked only where the law requires it, after the save.
        let notNow = app.buttons["Not now"]
        if notNow.waitForExistence(timeout: 3) { notNow.tap() }

        XCTAssertTrue(app.buttons["Take photo"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Collection"].isEnabled)
    }

    @MainActor
    func testSkippingTheQuestionLoadsEverydayAndLibraryAlsoDevelops() {
        let app = XCUIApplication()
        app.launchArguments = ["-introductionDemo", "-cameraDemo", "-clearDraft"]
        app.launch()

        XCTAssertTrue(app.buttons["Make your first postcard"].waitForExistence(timeout: 5))
        app.buttons["Make your first postcard"].tap()
        XCTAssertTrue(app.buttons["Skip"].waitForExistence(timeout: 3))
        app.buttons["Skip"].tap()
        XCTAssertTrue(app.buttons["Everyday loaded"].waitForExistence(timeout: 5))

        // The shelf holds only free films here, so it never opens the paywall.
        app.buttons["camera.film"].tap()
        XCTAssertTrue(app.staticTexts["Load a film"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'more films with Postie Complete'")).firstMatch.waitForExistence(timeout: 3)
            || app.otherElements.matching(NSPredicate(format: "label CONTAINS 'more films with Postie Complete'")).firstMatch.exists)
        XCTAssertFalse(app.buttons["Golden Hour"].exists)
        app.buttons["Overcast"].tap()
        XCTAssertTrue(app.buttons["Overcast loaded"].waitForExistence(timeout: 5))

        app.buttons["Library"].tap()
        let photo = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 10), "Photo picker did not show photos")
        photo.tap()
        // In the introduction a library photo develops too, rather than
        // opening in Adjust.
        XCTAssertTrue(app.buttons["Turn it over"].waitForExistence(timeout: 12))
        XCTAssertFalse(app.buttons["Done"].exists)
    }

    @MainActor
    func testCameraIsTheFirstScreen() {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboard", "-cameraDemo"]
        app.launch()

        XCTAssertTrue(app.buttons["Take photo"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Library"].exists)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Film, '")).firstMatch.exists)
        XCTAssertTrue(app.buttons["Collection"].exists)
        XCTAssertTrue(app.buttons["Settings"].exists)
        for label in ["Take photo", "Library", "Collection", "Settings"] {
            XCTAssertGreaterThanOrEqual(app.buttons[label].frame.height, 44, "\(label) is too small to tap")
        }
    }

    @MainActor
    func testAdjustReturnsToFinish() {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboard", "-studioDemo", "-demoStock", "fadedInstant"]
        app.launch()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Compare"].exists)
        XCTAssertTrue(app.buttons["Crop"].exists)
        XCTAssertGreaterThanOrEqual(app.buttons["Film"].frame.height, 44)
        XCTAssertGreaterThanOrEqual(app.buttons["Crop"].frame.height, 44)
        XCTAssertGreaterThanOrEqual(app.buttons["Core"].frame.height, 44)
        XCTAssertGreaterThanOrEqual(app.buttons["Adjust film amount"].frame.height, 44)
        app.buttons["Adjust film amount"].tap()
        XCTAssertTrue(app.buttons["Done adjusting film amount"].exists)
        app.buttons["Done adjusting film amount"].tap()
        app.buttons["Crop"].tap()
        XCTAssertTrue(app.buttons["Rotate"].waitForExistence(timeout: 3))
        app.buttons["Film"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Finish"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Adjust"].exists)
        XCTAssertTrue(app.buttons["Photo"].exists)
        XCTAssertTrue(app.buttons["Postcard"].exists)
        XCTAssertGreaterThanOrEqual(app.buttons["Photo"].frame.height, 44)
        XCTAssertGreaterThanOrEqual(app.buttons["Postcard"].frame.height, 44)
    }

    @MainActor
    func testLibraryOpensPickerWithoutReplacementPrompt() {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboard", "-clearDraft", "-cameraDemo"]
        app.launch()
        let library = app.buttons["Library"]
        XCTAssertTrue(library.waitForExistence(timeout: 5))
        library.tap()
        XCTAssertFalse(app.buttons["Start New Edit"].exists)
        XCTAssertFalse(app.staticTexts["Start a new edit?"].exists)
    }

    @MainActor
    func testPremiumFilmCanBePreviewedBeforeExportGate() {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboard", "-finishDemo", "-demoStock", "goldenHour"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Finish"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Unlock to Save"].exists)
        app.buttons["Unlock to Save"].tap()
        XCTAssertTrue(app.staticTexts["Postie Complete"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testPostcardFinishUsesOnePreviewAndCompactStylePicker() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-skipOnboard", "-finishDemo", "-demoStock", "fadedInstant",
            "-demoFrame", "classicInstant", "-demoNote", "Wish you were here",
        ]
        app.launch()

        XCTAssertTrue(app.staticTexts["Finish"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Classic Instant"].exists)
        XCTAssertTrue(app.buttons["Classic Instant"].isSelected)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "Postcard style preview").count, 1)
        app.buttons["Vintage Postcard"].tap()
        XCTAssertTrue(app.buttons["Vintage Postcard"].isSelected)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "Postcard style preview").count, 1)
    }

    @MainActor
    func testCropToolEditsOnTheCanvas() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-skipOnboard", "-studioDemo", "-demoStock", "fadedInstant",
            "-studioTool", "crop", "-demoCrop", "portrait",
        ]
        app.launch()

        XCTAssertTrue(app.buttons["Rotate"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Reset crop"].exists)
        XCTAssertTrue(app.buttons["4 by 5"].isSelected)
        XCTAssertTrue(app.descendants(matching: .any)["Straighten"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["Crop"].firstMatch.exists)
        app.buttons["Square"].tap()
        XCTAssertTrue(app.buttons["Square"].isSelected)
        app.buttons["Film"].tap()
        XCTAssertTrue(app.buttons["Compare"].waitForExistence(timeout: 3))
    }
}
