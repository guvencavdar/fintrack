import XCTest

final class FinTrackUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        launch(resettingData: true)
    }

    func testTransactionFlowAndRestart() {
        openTab("Transactions")
        XCTAssertTrue(app.staticTexts["No transactions yet"].waitForExistence(timeout: 5))

        add("5000", type: "Income", note: "Salary")
        openTab("Dashboard")
        assertValue("income", "5,000 TL")
        assertValue("balance", "5,000 TL")

        add("2000", category: "Food", note: "Groceries")
        openTab("Dashboard")
        assertValue("balance", "3,000 TL")

        openTab("Transactions")
        row("Groceries").tap()
        replaceText(in: "amount", with: "1200")
        app.buttons["Save"].tap()
        openTab("Dashboard")
        assertValue("expenses", "1,200 TL")
        assertValue("balance", "3,800 TL")
        takeScreenshot("dashboard")
        openTab("Transactions")
        takeScreenshot("transactions")

        launch(resettingData: false)
        assertValue("balance", "3,800 TL")

        openTab("Transactions")
        row("Groceries").tap()
        app.buttons["Delete transaction"].tap()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(row("Groceries").waitForNonExistence(timeout: 5))
        openTab("Dashboard")
        assertValue("balance", "5,000 TL")
    }

    func testEmptyAndNegativeAmountsShowAnErrorAndAreNotSaved() {
        openTab("Transactions")
        app.buttons["Add transaction"].tap()
        choose("Food")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Enter an amount."].waitForExistence(timeout: 5))

        replaceText(in: "amount", with: "-50")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["The amount must be greater than zero."].waitForExistence(timeout: 5))
        takeScreenshot("validation-error")

        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.staticTexts["No transactions yet"].waitForExistence(timeout: 5))
    }

    func testBudgetUsageAndOverBudget() {
        setBudget("2500")
        add("500", category: "Bills")
        openTab("Budget")
        assertValue("percentUsed", "20% used")
        assertValue("remaining", "2,000 TL")
        XCTAssertFalse(element("overBudget").exists)

        add("2500", category: "Shopping")
        openTab("Budget")
        XCTAssertTrue(element("overBudget").waitForExistence(timeout: 5))
        assertValue("spent", "3,000 TL")
        takeScreenshot("over-budget")

        launch(resettingData: false)
        openTab("Budget")
        assertValue("limit", "2,500 TL")
    }

    func testChartFollowsCategoryChangesAndEmptyMonthsShowZeros() {
        setBudget("2500")
        add("400", category: "Food", note: "Market")
        add("150", category: "Transport", note: "Bus card")
        openTab("Budget")
        assertBar("Food", "400 TL")
        assertBar("Transport", "150 TL")
        takeScreenshot("budget-chart")

        openTab("Transactions")
        row("Bus card").tap()
        choose("Food")
        app.buttons["Save"].tap()
        openTab("Budget")
        assertBar("Food", "550 TL")
        XCTAssertFalse(bar("Transport").exists)

        app.buttons["Previous month"].tap()
        XCTAssertTrue(app.staticTexts["No budget set for this month."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["No expenses in this month."].exists)
        openTab("Dashboard")
        assertValue("income", "0 TL")
        assertValue("expenses", "0 TL")
        XCTAssertTrue(app.staticTexts["No transactions in this month."].exists)
        takeScreenshot("empty-month")
    }

    // MARK: Steps

    private func launch(resettingData: Bool) {
        app.terminate()
        app.launchArguments = ["-uiTesting", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
            + (resettingData ? ["-resetData"] : [])
        app.launch()
    }

    private func openTab(_ name: String) {
        app.tabBars.buttons[name].tap()
    }

    private func add(_ amount: String, type: String = "Expense", category: String? = nil, note: String = "") {
        openTab("Transactions")
        app.buttons["Add transaction"].tap()
        app.buttons[type].tap()
        if let category { choose(category) }
        replaceText(in: "amount", with: amount)
        if !note.isEmpty {
            element("description").tap()
            element("description").typeText(note)
        }
        takeScreenshot("add-form-\(amount)")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Save"].waitForNonExistence(timeout: 5))
    }

    private func setBudget(_ limit: String) {
        openTab("Budget")
        app.buttons["Set budget"].tap()
        replaceText(in: "budgetLimit", with: limit)
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Save"].waitForNonExistence(timeout: 5))
    }

    private func choose(_ category: String) {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Category'")).firstMatch.tap()
        app.buttons[category].firstMatch.tap()
    }

    private func replaceText(in identifier: String, with text: String) {
        let field = app.textFields[identifier]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        // The right edge, so the cursor lands after the old text.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()
        let old = field.value as? String ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count) + text)
    }

    // MARK: Lookups and checks

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func row(_ note: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", note)).firstMatch
    }

    private func bar(_ category: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND value != ''", category)).firstMatch
    }

    private func assertBar(_ category: String, _ amount: String, line: UInt = #line) {
        XCTAssertTrue(bar(category).waitForExistence(timeout: 5), "No bar for \(category)", line: line)
        XCTAssertEqual(bar(category).value as? String, amount, line: line)
    }

    private func assertValue(_ identifier: String, _ expected: String, line: UInt = #line) {
        let match = app.staticTexts.matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", identifier, expected))
        XCTAssertTrue(match.firstMatch.waitForExistence(timeout: 5), "\(identifier) is not \(expected)", line: line)
    }

    private func takeScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
