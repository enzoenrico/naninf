import XCTest

@MainActor
final class AppScreenScreenshotTests: XCTestCase {
	private var screenshotIndex = 1

	override func setUpWithError() throws {
		continueAfterFailure = false
	}

	func testCaptureAllReachableAppScreens() throws {
		captureOnboardingScreens()
		captureAuthGateScreen()
		captureAuthenticatedAppScreens()
	}

	private func captureOnboardingScreens() {
		let app = makeApp(authenticated: true, completedOnboarding: false)
		app.launch()

		capture("Startup Boot", app: app)
		tapButton("> OPEN THE GATE", in: app)
		capture("Onboarding Goal", app: app)

		tapButton(containing: "A quick fantasy escape", in: app)
		tapButton("> CONTINUE", in: app)
		capture("Onboarding Pain Points", app: app)

		tapButton(containing: "Too many rules", in: app)
		tapButton("> CONTINUE", in: app)
		capture("Onboarding Social Proof", app: app)

		tapButton("> SHOW ME HOW", in: app)
		capture("Onboarding Solution", app: app)

		tapButton("> CREATE MY DUNGEON", in: app)
		capture("Onboarding Preferences", app: app)

		tapButton(containing: "Spooky", in: app)
		tapButton("> CONTINUE", in: app)
		capture("Onboarding Processing", app: app)

		_ = app.buttons["> START LIVE DEMO"].waitForExistence(timeout: 4)
		capture("Onboarding Demo", app: app)

		tapButton("> START LIVE DEMO", in: app)
		_ = app.buttons["> EXIT"].waitForExistence(timeout: 3)
		capture("Onboarding Demo Game", app: app)
		tapButton("> EXIT", in: app)

		tapButton(containing: "Debug skip demo", in: app)
		_ = app.buttons["> ENTER THE DUNGEON"].waitForExistence(timeout: 3)
		capture("Onboarding Sign In Bound", app: app)

		tapButton("> ENTER THE DUNGEON", in: app)
		_ = app.buttons["PLAY, NEW RUN"].waitForExistence(timeout: 3)
		capture("Home After Onboarding", app: app)
		app.terminate()
	}

	private func captureAuthGateScreen() {
		let app = makeApp(authenticated: false, completedOnboarding: true)
		app.launch()

		_ = app.staticTexts["Connect your account"].waitForExistence(timeout: 6)
		capture("Auth Gate", app: app)
		app.terminate()
	}

	private func captureAuthenticatedAppScreens() {
		let app = makeApp(authenticated: true, completedOnboarding: true)
		app.launch()

		_ = app.buttons["PLAY, NEW RUN"].waitForExistence(timeout: 6)
		capture("Home Hub", app: app)

		tapButton("PLAY, NEW RUN", in: app)
		XCTAssertTrue(app.buttons["WRITE COMMAND"].waitForExistence(timeout: 6), "Game never reached ready state")
		capture("Game Ready", app: app)

		tapButton("WRITE COMMAND", in: app)
		_ = app.textFields["Describe your next action"].waitForExistence(timeout: 3)
		capture("Game Text Input", app: app)
		app.terminate()

		let loadApp = makeApp(authenticated: true, completedOnboarding: true)
		loadApp.launch()
		_ = loadApp.buttons["PLAY, NEW RUN"].waitForExistence(timeout: 6)
		tapButton("LOAD, RESUME RUN", in: loadApp)
		_ = loadApp.staticTexts["Load a previous run"].waitForExistence(timeout: 3)
		capture("Load Runs Empty", app: loadApp)
		loadApp.terminate()

		let profileApp = makeApp(authenticated: true, completedOnboarding: true)
		profileApp.launch()
		_ = profileApp.buttons["PLAY, NEW RUN"].waitForExistence(timeout: 6)
		tapButton("STATS, PROFILE / TRAITS", in: profileApp)
		_ = profileApp.staticTexts["Player profile"].waitForExistence(timeout: 3)
		capture("Profile", app: profileApp)
		profileApp.terminate()

		let aboutApp = makeApp(authenticated: true, completedOnboarding: true)
		aboutApp.launch()
		_ = aboutApp.buttons["PLAY, NEW RUN"].waitForExistence(timeout: 6)
		tapButton("ABOUT, CREDITS / VERSION", in: aboutApp)
		_ = aboutApp.staticTexts["About Mago Sanduiche"].waitForExistence(timeout: 3)
		capture("About", app: aboutApp)
		aboutApp.terminate()
	}

	private func makeApp(authenticated: Bool, completedOnboarding: Bool) -> XCUIApplication {
		let app = XCUIApplication()
		app.launchArguments = [
			"-AppleLanguages", "(en)",
			"-AppleLocale", "en_US",
			"-UIAccessibilityReduceMotionEnabled", "YES",
			"-hasSeenGameTips", "YES",
			"-OpenAIService.debugStubBypassNetwork", "YES",
			"-uiTestFastForwardGame", "YES",
			"-hasCompletedOnboarding", completedOnboarding ? "YES" : "NO",
			"-hasUnlockedFullGame", completedOnboarding ? "YES" : "NO",
			"-uiTestAuthenticated", authenticated ? "YES" : "NO",
		]
		return app
	}

	private func capture(_ name: String, app: XCUIApplication) {
		let attachment = XCTAttachment(screenshot: app.screenshot())
		attachment.name = String(format: "%02d %@", screenshotIndex, name)
		attachment.lifetime = .keepAlways
		add(attachment)
		screenshotIndex += 1
	}

	private func tapButton(_ label: String, in app: XCUIApplication, timeout: TimeInterval = 5) {
		let button = app.buttons[label]
		XCTAssertTrue(button.waitForExistence(timeout: timeout), "Missing button: \(label)")
		button.tap()
	}

	private func tapButton(containing text: String, in app: XCUIApplication, timeout: TimeInterval = 5) {
		let predicate = NSPredicate(format: "label CONTAINS[c] %@", text)
		let button = app.buttons.matching(predicate).firstMatch
		XCTAssertTrue(button.waitForExistence(timeout: timeout), "Missing button containing: \(text)")
		button.tap()
	}
}
