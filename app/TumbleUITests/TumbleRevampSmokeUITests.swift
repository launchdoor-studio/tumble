import XCTest

/// End-to-end passes through the 3.2 camera-first interface using real
/// interactions (system photo picker, gestures, sheets, relaunches) rather
/// than debug routes alone. `-cameraDemo` stands in for the camera, which the
/// Simulator does not have.
final class TumbleRevampSmokeUITests: XCTestCase {
    @MainActor private var springboard: XCUIApplication {
        XCUIApplication(bundleIdentifier: "com.apple.springboard")
    }

    override func setUp() {
        continueAfterFailure = false
    }

    // MARK: Helpers

    @MainActor
    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    @MainActor
    private func pickFirstLibraryPhoto(in app: XCUIApplication) {
        let photo = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 10), "Photo picker did not show photos")
        photo.tap()
    }

    /// The camera is the first screen; its shutter is the landmark.
    @MainActor
    private func waitForCamera(_ app: XCUIApplication, timeout: TimeInterval = 10) {
        XCTAssertTrue(app.buttons["Take photo"].waitForExistence(timeout: timeout), "The camera is not showing")
    }

    /// A print comes out of the slot, develops, and opens in Finish by itself.
    @MainActor
    private func waitForFinish(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["Adjust"].waitForExistence(timeout: 15), "Finish did not open")
        XCTAssertTrue(app.staticTexts["Finish"].exists)
    }

    /// Adjust is Studio opened from Finish: Done instead of Next.
    @MainActor
    private func waitForAdjust(_ app: XCUIApplication) {
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 15), "Adjust did not open")
        let enabled = NSPredicate(format: "isEnabled == true")
        expectation(for: enabled, evaluatedWith: done)
        waitForExpectations(timeout: 15)
    }

    @MainActor
    private func save(in app: XCUIApplication) {
        let save = app.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 15))
        save.tap()
        // The confirmation is brief, so only answer a permission alert if one
        // is actually up, then watch for the confirmation.
        let saved = app.staticTexts["Saved to Photos"]
        if !saved.waitForExistence(timeout: 2), springboard.alerts.firstMatch.exists {
            allowPhotosIfAsked()
        }
        XCTAssertTrue(saved.exists || saved.waitForExistence(timeout: 8), "No save confirmation")
    }

    /// ✕ in Finish asks before throwing an unshared, unsaved print away.
    @MainActor
    private func throwPrintAway(_ app: XCUIApplication) {
        app.buttons["Back to camera"].tap()
        let alert = app.alerts["Throw this print away?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "Closing did not ask first")
        alert.buttons["Throw away"].tap()
        waitForCamera(app)
    }

    /// Horizontal SwiftUI strips are not scrolled automatically by XCUITest.
    /// Swipes on whichever item of the strip is currently on screen (a real
    /// swipe, so nothing in the strip is tapped).
    @MainActor
    private func reveal(_ element: XCUIElement, inStripOf siblings: XCUIElementQuery) {
        let screen = XCUIApplication().windows.firstMatch.frame
        func visible(_ candidate: XCUIElement) -> Bool {
            let frame = candidate.frame
            return frame.midX > screen.minX + 20 && frame.midX < screen.maxX - 20
        }
        var attempts = 0
        while !visible(element) && attempts < 6 {
            guard let anchor = siblings.allElementsBoundByIndex.first(where: visible) else { break }
            anchor.swipeLeft(velocity: .slow)
            attempts += 1
        }
        XCTAssertTrue(visible(element), "Could not scroll \(element) into view")
    }

    @MainActor
    private func allowPhotosIfAsked() {
        for label in ["Allow Full Access", "Allow", "OK"] {
            let button = springboard.buttons[label]
            if button.waitForExistence(timeout: 3) {
                button.tap()
                return
            }
        }
    }

    // MARK: Library → Adjust → Finish → Save

    @MainActor
    func testLibraryPhotoOpensInAdjustThroughFinishAndSave() {
        let app = launch(["-skipOnboard", "-clearDraft", "-cameraDemo"])
        waitForCamera(app)
        app.buttons["Library"].tap()
        pickFirstLibraryPhoto(in: app)
        // A library photo is not printed: it opens straight in Adjust.
        waitForAdjust(app)
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Your print is'")).firstMatch.exists)

        // Pick a free Core film, then open and cancel the amount panel.
        app.buttons["Core"].tap()
        // Film thumbnails are labelled "Name. Blurb".
        let everyday = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Everyday. '")).firstMatch
        XCTAssertTrue(everyday.waitForExistence(timeout: 5))
        // Film thumbnails are labelled "Name. Blurb".
        let strip = app.buttons.matching(NSPredicate(format: "label CONTAINS '. '"))
        reveal(everyday, inStripOf: strip)
        // The first tap selects, a tap on the selected film opens the amount panel.
        if !everyday.isSelected { everyday.tap() }
        XCTAssertTrue(everyday.isSelected)
        everyday.tap()
        XCTAssertTrue(app.buttons["Done adjusting film amount"].waitForExistence(timeout: 3))
        let slider = app.descendants(matching: .any)["Film amount"].firstMatch
        XCTAssertTrue(slider.exists)
        slider.swipeLeft()
        app.buttons["Cancel film amount"].tap()
        XCTAssertTrue(app.buttons["Adjust film amount"].waitForExistence(timeout: 3))

        // Compare toggles and returns.
        app.buttons["Compare"].tap()
        XCTAssertEqual(app.buttons["Compare"].value as? String, "Showing original")
        app.buttons["Compare"].tap()
        XCTAssertEqual(app.buttons["Compare"].value as? String, "Showing film")

        // Crop: choose a shape, drag the crop, rotate, straighten.
        app.buttons["Crop"].tap()
        XCTAssertTrue(app.buttons["Rotate"].waitForExistence(timeout: 5))
        app.buttons["Square"].tap()
        XCTAssertTrue(app.buttons["Square"].isSelected)
        let crop = app.otherElements.matching(identifier: "Crop").firstMatch
        XCTAssertTrue(crop.waitForExistence(timeout: 5))
        let before = crop.frame
        let center = crop.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        center.press(forDuration: 0.05, thenDragTo: crop.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5)))
        let corner = crop.coordinate(withNormalizedOffset: CGVector(dx: 0.0, dy: 0.0))
            .withOffset(CGVector(dx: 2, dy: 2))
        corner.press(forDuration: 0.05, thenDragTo: crop.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.3)))
        XCTAssertNotEqual(crop.frame, before, "Crop rectangle did not respond to dragging")

        let ruler = app.descendants(matching: .any)["Straighten"].firstMatch
        XCTAssertTrue(ruler.exists)
        ruler.swipeLeft()
        XCTAssertNotEqual(ruler.value as? String, "0°")

        app.buttons["Rotate"].tap()
        app.buttons["Free"].tap()
        XCTAssertTrue(app.buttons["Free"].isSelected)

        // Done returns to Finish; save as a photo.
        app.buttons["Done"].tap()
        waitForFinish(app)
        save(in: app)

        // Saving is the last step: back on the camera, and the edit is gone
        // rather than reopening on the next launch.
        waitForCamera(app)
        XCTAssertFalse(app.buttons["Adjust"].exists)
    }

    // MARK: Camera

    @MainActor
    func testShutterEjectsAPrintAndClosingAsksBeforeThrowingItAway() {
        let app = launch(["-skipOnboard", "-clearDraft", "-cameraDemo"])
        waitForCamera(app)
        app.buttons["Take photo"].tap()

        // The print develops in the slot, then Finish opens by itself.
        let developing = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Your print is'")).firstMatch
        XCTAssertTrue(developing.waitForExistence(timeout: 8), "No print came out of the slot")
        waitForFinish(app)

        // ✕ asks first; Keep editing stays in Finish.
        app.buttons["Back to camera"].tap()
        let alert = app.alerts["Throw this print away?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Keep editing"].tap()
        XCTAssertTrue(app.buttons["Adjust"].waitForExistence(timeout: 3))

        // Throw away returns to an empty camera; nothing comes back out.
        throwPrintAway(app)
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Your print is'")).firstMatch.exists)
        XCTAssertFalse(app.buttons["Adjust"].exists)
    }

    @MainActor
    func testFilmShelfLoadsAFreeFilmAndLocksCompleteFilms() {
        let app = launch(["-skipOnboard", "-clearDraft", "-cameraDemo"])
        waitForCamera(app)
        let filmButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Film, '")).firstMatch
        XCTAssertTrue(filmButton.exists)

        // Loading a free film closes the shelf and shows on the Film button.
        filmButton.tap()
        XCTAssertTrue(app.staticTexts["Load a film"].waitForExistence(timeout: 5))
        let everyday = app.buttons["Everyday"]
        XCTAssertTrue(everyday.waitForExistence(timeout: 5))
        everyday.tap()
        waitForCamera(app)
        XCTAssertTrue(app.buttons["Film, Everyday loaded"].waitForExistence(timeout: 5))

        // The loaded box is marked; a Complete film opens the paywall instead.
        app.buttons["Film, Everyday loaded"].tap()
        XCTAssertTrue(app.buttons["Everyday"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Everyday"].isSelected)
        let disposable = app.buttons["Disposable"]
        XCTAssertEqual(disposable.value as? String, "Needs Postie Complete")
        disposable.tap()
        XCTAssertTrue(app.staticTexts["Postie Complete"].waitForExistence(timeout: 5), "A Complete film did not open the paywall")
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Load a film"].waitForExistence(timeout: 5))
        app.buttons["Close"].firstMatch.tap()
        waitForCamera(app)
        XCTAssertTrue(app.buttons["Film, Everyday loaded"].exists, "A locked film was loaded")
    }

    @MainActor
    func testFilmOnTopIsKeptAndGatesCompleteFilms() {
        let app = launch(["-skipOnboard", "-clearDraft", "-studioDemo", "-demoStock", "everyday"])
        waitForAdjust(app)
        XCTAssertTrue(app.buttons["Base film, Everyday"].exists)

        // Lay a free film over the base.
        app.buttons["Add a film on top"].tap()
        app.buttons["Core"].tap()
        let warm = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Warm Archive. '")).firstMatch
        XCTAssertTrue(warm.waitForExistence(timeout: 5))
        warm.tap()
        XCTAssertTrue(app.buttons["Film on top, Warm Archive"].waitForExistence(timeout: 3))
        XCTAssertTrue(warm.isSelected)
        XCTAssertTrue(app.buttons["Base film, Everyday"].exists, "The base film changed")

        // It survives Done and reopening Adjust; both films are free, so no gate.
        app.buttons["Done"].tap()
        waitForFinish(app)
        XCTAssertFalse(app.buttons["Unlock to Save"].exists)
        app.buttons["Adjust"].tap()
        waitForAdjust(app)
        XCTAssertTrue(app.buttons["Film on top, Warm Archive"].exists)

        // A Complete film on top gates the export, like a Complete base film.
        app.buttons["Film on top, Warm Archive"].tap()
        app.buttons["Darkroom"].tap()
        let silver = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Silver. '")).firstMatch
        XCTAssertTrue(silver.waitForExistence(timeout: 5))
        silver.tap()
        XCTAssertTrue(app.buttons["Film on top, Silver"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
        waitForFinish(app)
        XCTAssertTrue(app.buttons["Unlock to Save"].waitForExistence(timeout: 5), "A Complete film on top was not gated")

        // Removing it brings back the free export.
        app.buttons["Adjust"].tap()
        waitForAdjust(app)
        app.buttons["Remove Silver from on top"].tap()
        XCTAssertTrue(app.buttons["Add a film on top"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
        waitForFinish(app)
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Unlock to Save"].exists)
    }

    // MARK: Drafts

    @MainActor
    func testDraftSurvivesRelaunchWithCropAndStraighten() {
        var app = launch([
            "-skipOnboard", "-clearDraft", "-studioDemo", "-demoStock", "silver",
            "-demoCrop", "portrait", "-demoStraighten", "6",
        ])
        waitForAdjust(app)
        sleep(1) // let the debounced draft write land
        app.terminate()

        // An edit left open when the app closed reopens straight into Finish.
        app = launch(["-skipOnboard", "-cameraDemo"])
        waitForFinish(app)
        app.buttons["Adjust"].tap()
        waitForAdjust(app)
        app.buttons["Crop"].tap()
        XCTAssertTrue(app.buttons["4 by 5"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["4 by 5"].isSelected)
        XCTAssertEqual(app.descendants(matching: .any)["Straighten"].firstMatch.value as? String, "6°")
    }

    @MainActor
    func testLibraryPhotoClosedFromAdjustAsksFirst() {
        let app = launch(["-skipOnboard", "-clearDraft", "-cameraDemo"])
        waitForCamera(app)
        app.buttons["Library"].tap()
        pickFirstLibraryPhoto(in: app)
        waitForAdjust(app)

        // Adjust is the first screen, so ✕ has nothing to go back to: it asks.
        app.buttons["Cancel adjustments"].tap()
        let alert = app.alerts["Throw this print away?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "Closing did not ask first")
        alert.buttons["Keep editing"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 3))
        app.buttons["Cancel adjustments"].tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Throw away"].tap()
        waitForCamera(app)
        XCTAssertFalse(app.buttons["Done"].exists)
    }

    @MainActor
    func testCancellingAdjustKeepsTheRecipe() {
        let app = launch(["-skipOnboard", "-clearDraft", "-finishDemo", "-demoStock", "fadedInstant", "-demoCrop", "portrait"])
        waitForFinish(app)
        app.buttons["Adjust"].tap()
        waitForAdjust(app)
        app.buttons["Crop"].tap()
        XCTAssertTrue(app.buttons["Square"].waitForExistence(timeout: 5))
        app.buttons["Square"].tap()
        app.buttons["Cancel adjustments"].tap()
        waitForFinish(app)
        app.buttons["Adjust"].tap()
        waitForAdjust(app)
        app.buttons["Crop"].tap()
        XCTAssertTrue(app.buttons["4 by 5"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["4 by 5"].isSelected, "Cancel kept the adjustment")
    }

    // MARK: Finish

    @MainActor
    func testPostcardNoteFramesAndShareSheet() {
        let app = launch([
            "-skipOnboard", "-clearDraft", "-finishDemo", "-demoStock", "fadedInstant",
            "-demoFrame", "classicInstant",
        ])
        XCTAssertTrue(app.buttons["Deckled Edge"].waitForExistence(timeout: 12))
        for frame in ["Vintage Postcard", "Bordered Film", "Deckled Edge", "Classic Instant"] {
            app.buttons[frame].tap()
            XCTAssertTrue(app.buttons[frame].isSelected, "\(frame) did not select")
        }
        let note = app.textFields["Postcard note"]
        XCTAssertTrue(note.exists)
        note.tap()
        note.typeText("Hello from Lisbon\n")
        XCTAssertTrue(app.descendants(matching: .any)["Postcard style preview"].waitForExistence(timeout: 3))

        app.buttons["Photo"].tap()
        XCTAssertFalse(app.buttons["Classic Instant"].exists)
        app.buttons["Postcard"].tap()
        XCTAssertTrue(app.buttons["Classic Instant"].waitForExistence(timeout: 3))

        app.buttons["Share"].tap()
        let shareSheet = app.otherElements["ActivityListView"].firstMatch
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(shareSheet.waitForExistence(timeout: 10) || close.waitForExistence(timeout: 2), "Share sheet did not appear")
        if close.exists {
            close.tap()
        } else {
            // iOS 27's share sheet exposes no Close button to the test, and a
            // swipe from mid-screen lands on its scrolling action list. Drag
            // the sheet down from its top edge instead.
            // The sheet animates in, so a drag can land before it settles: retry.
            let backToCamera = app.buttons["Back to camera"]
            for _ in 0..<3 where !backToCamera.isHittable {
                sleep(1)
                let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
                top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
            }
        }
        let backToCamera = app.buttons["Back to camera"]
        expectation(for: NSPredicate(format: "isHittable == true"), evaluatedWith: backToCamera)
        waitForExpectations(timeout: 8)

        throwPrintAway(app)
    }

    @MainActor
    func testPremiumGateOpensAndClosesPaywall() {
        let app = launch(["-skipOnboard", "-clearDraft", "-finishDemo", "-demoStock", "goldenHour"])
        XCTAssertTrue(app.buttons["Unlock to Save"].waitForExistence(timeout: 12))
        app.buttons["Share"].tap()
        XCTAssertTrue(app.staticTexts["Postie Complete"].waitForExistence(timeout: 5), "Share did not gate a premium film")
        XCTAssertTrue(app.staticTexts["One-time purchase · No subscription"].exists)
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Unlock to Save"].waitForExistence(timeout: 5))
        app.buttons["Unlock to Save"].tap()
        XCTAssertTrue(app.staticTexts["Postie Complete"].waitForExistence(timeout: 5))
        app.buttons["Close"].tap()
        XCTAssertTrue(app.staticTexts["Finish"].waitForExistence(timeout: 5))
    }

    // MARK: Other surfaces

    @MainActor
    func testSettingsAccountAndPaywallRoundTrip() {
        let app = launch(["-skipOnboard", "-clearDraft", "-cameraDemo", "-previewFreeSettings"])
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 8))
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))

        let account = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Postie account'")).firstMatch
        XCTAssertTrue(account.exists)
        account.tap()
        XCTAssertTrue(app.staticTexts["Keep your films with you"].waitForExistence(timeout: 5))
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))

        let upgrade = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Unlock every film'")).firstMatch
        if upgrade.exists {
            upgrade.tap()
            XCTAssertTrue(app.staticTexts["Postie Complete"].waitForExistence(timeout: 5))
            app.buttons["Close"].tap()
        }
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        app.navigationBars["Settings"].buttons["Done"].tap()
        waitForCamera(app, timeout: 5)
    }

    @MainActor
    func testFinishedPhotoLandsInCollectionAndReopensInFinish() {
        let app = launch(["-skipOnboard", "-clearDraft", "-cameraDemo", "-finishDemo", "-demoStock", "fadedInstant"])
        waitForFinish(app)
        save(in: app)

        waitForCamera(app)
        app.buttons["Collection"].tap()

        // Newest first, so the first finished photo is the one just saved.
        let print = app.buttons.matching(NSPredicate(format: "label CONTAINS ' photo, '")).firstMatch
        XCTAssertTrue(print.waitForExistence(timeout: 5), "The saved photo is not in the Collection")
        print.tap()
        XCTAssertTrue(app.buttons["Save to Photos"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Share"].exists)
        app.buttons["Edit Again"].tap()
        waitForFinish(app)
    }

    @MainActor
    func testSavedPostcardIsFiledAsAPostcard() {
        let app = launch([
            "-skipOnboard", "-clearDraft", "-cameraDemo", "-finishDemo", "-demoStock", "fadedInstant",
            "-demoFrame", "classicInstant", "-demoNote", "Lisbon, again",
        ])
        waitForFinish(app)
        save(in: app)
        XCTAssertTrue(app.buttons["Collection"].waitForExistence(timeout: 10))
        app.buttons["Collection"].tap()
        let postcard = app.buttons.matching(NSPredicate(format: "label CONTAINS ' postcard, '")).firstMatch
        XCTAssertTrue(postcard.waitForExistence(timeout: 5), "The saved postcard is not in the Collection")
    }

    @MainActor
    func testRollPrintsStayInTheCollection() {
        let app = launch(["-skipOnboard", "-clearDraft", "-cameraDemo", "-seed", "-count", "3"])
        XCTAssertTrue(app.buttons["Collection"].waitForExistence(timeout: 8))
        app.buttons["Collection"].tap()
        XCTAssertTrue(app.staticTexts["From the roll"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Nothing in your Collection yet"].exists)
        app.buttons["Close Collection"].tap()
        waitForCamera(app, timeout: 5)
    }

    @MainActor
    func testReplayIntroductionFromSettings() {
        let app = launch(["-skipOnboard", "-clearDraft", "-cameraDemo"])
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 8))
        app.buttons["Settings"].tap()
        let replay = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Try the introduction again'")).firstMatch
        XCTAssertTrue(replay.waitForExistence(timeout: 5))
        replay.tap()
        XCTAssertTrue(app.buttons["Make your first postcard"].waitForExistence(timeout: 8))
        app.buttons["Make your first postcard"].tap()
        XCTAssertTrue(app.buttons["Friends"].waitForExistence(timeout: 3))
        app.buttons["Friends"].tap()
        // Replaying only loads the answer's film; it doesn't start over.
        waitForCamera(app)
        XCTAssertTrue(app.buttons["Faded Instant loaded"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testUpgradingUserSeesWhatsNewThenCamera() {
        // Launch-argument defaults override the app's own writes, so this
        // checks the screen and its action rather than the following launch.
        let app = launch([
            "-tumble.hasOnboarded", "YES", "-tumble.v3.1.hasIntroduced", "YES",
            "-tumble.v3.2.hasIntroducedCamera", "NO", "-clearDraft",
        ])
        XCTAssertTrue(app.staticTexts["An instant camera for postcards."].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Or pick a photo from your library."].exists)
        XCTAssertTrue(app.buttons["Open the camera"].isHittable)
        app.buttons["Open the camera"].tap()
    }
}
