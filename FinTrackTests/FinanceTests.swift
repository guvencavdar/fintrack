import SwiftData
import XCTest
@testable import FinTrack

@MainActor
final class FinanceTests: XCTestCase {
    private var container: ModelContainer!
    private var storeURL: URL!
    private var store: FinanceStore { FinanceStore(context: container.mainContext) }

    override func setUp() async throws {
        // The system clears the temporary folder; SQLite may still hold the file when a test ends.
        storeURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).store")
        container = try openContainer()
        try store.addDefaultCategories()
    }

    // MARK: Transactions, totals and balance

    func testAddEditAndDeleteUpdateTheBalance() throws {
        try store.add(TransactionDraft(type: .income, amountText: "5000"))
        XCTAssertEqual(try transactions().totalIncome, 5000)

        try store.add(try expense("2000"))
        XCTAssertEqual(try transactions().balance, 3000)

        let saved = try XCTUnwrap(transactions().first { $0.type == .expense })
        try store.update(saved, with: try expense("1200"))
        XCTAssertEqual(try transactions().totalExpenses, 1200)
        XCTAssertEqual(try transactions().balance, 3800)

        try store.delete(saved)
        XCTAssertEqual(try transactions().count, 1)
        XCTAssertEqual(try transactions().balance, 5000)
    }

    func testDecimalAmountsAddUpExactly() throws {
        try store.add(try expense("0.10"))
        try store.add(try expense("0,20"))
        XCTAssertEqual(try transactions().totalExpenses, Decimal(string: "0.3"))
    }

    func testChangingAnExpenseToIncomeRemovesItsCategory() throws {
        try store.add(try expense("100"))
        let saved = try XCTUnwrap(transactions().first)
        var draft = try expense("100")
        draft.type = .income
        try store.update(saved, with: draft)
        XCTAssertNil(saved.category)
        XCTAssertEqual(try transactions().balance, 100)
    }

    // MARK: Input checks

    func testInvalidAmountsAreRejectedAndNotSaved() throws {
        let cases: [(String, ValidationError)] = [
            ("", .emptyAmount), ("   ", .emptyAmount),
            ("-50", .notPositive), ("0", .notPositive), ("0.00", .notPositive),
            ("abc", .invalidAmount), ("12abc", .invalidAmount), ("5,000", .invalidAmount),
            ("1.2.3", .invalidAmount), ("1000000000", .tooLarge)
        ]
        for (text, expected) in cases {
            XCTAssertThrowsError(try store.add(try expense(text)), text) {
                XCTAssertEqual($0 as? ValidationError, expected, text)
            }
        }
        XCTAssertTrue(try transactions().isEmpty)
    }

    func testExpenseNeedsACategoryAndAPastDate() throws {
        XCTAssertThrowsError(try store.add(TransactionDraft(amountText: "10"))) {
            XCTAssertEqual($0 as? ValidationError, .missingCategory)
        }
        var future = try expense("10")
        future.date = .now.addingTimeInterval(86_400)
        XCTAssertThrowsError(try store.add(future)) {
            XCTAssertEqual($0 as? ValidationError, .futureDate)
        }
        XCTAssertTrue(try transactions().isEmpty)
    }

    func testInvalidEditKeepsTheOldValues() throws {
        try store.add(try expense("2000"))
        let saved = try XCTUnwrap(transactions().first)
        XCTAssertThrowsError(try store.update(saved, with: try expense("-5", category: "Bills")))
        XCTAssertEqual(saved.amount, 2000)
        XCTAssertEqual(saved.category?.name, "Food")
    }

    func testEditingTextReadsBackAsTheSameAmount() throws {
        let amount = try Money.parse("1234,56")
        XCTAssertEqual(try Money.parse(Money.editingText(amount)), amount)
    }

    // MARK: Budget

    func testBudgetUsage() {
        let within = BudgetStatus(limit: 2500, spent: 500)
        XCTAssertEqual(within.fractionUsed, 0.2, accuracy: 0.0001)
        XCTAssertEqual(within.remaining, 2000)
        XCTAssertFalse(within.isOverBudget)

        XCTAssertEqual(BudgetStatus(limit: 3000, spent: 1200).remaining, 1800)
        XCTAssertFalse(BudgetStatus(limit: 2500, spent: 2500).isOverBudget)

        let over = BudgetStatus(limit: 2500, spent: 3000)
        XCTAssertTrue(over.isOverBudget)
        XCTAssertEqual(over.remaining, -500)
    }

    func testSettingABudgetTwiceReplacesTheLimit() throws {
        let month = Month(containing: .now)
        try store.setBudget(limitText: "2500", for: month)
        try store.setBudget(limitText: "3000", for: month)
        XCTAssertThrowsError(try store.setBudget(limitText: "-1", for: month))
        XCTAssertEqual(try budgets().map(\.limit), [3000])
    }

    // MARK: Months and categories

    func testCategoryTotals() throws {
        try store.add(try expense("250"))
        try store.add(try expense("150"))
        try store.add(try expense("150", category: "Transport"))
        try store.add(TransactionDraft(type: .income, amountText: "5000"))
        XCTAssertEqual(try transactions().expensesByCategory, [
            CategoryTotal(name: "Food", total: 400), CategoryTotal(name: "Transport", total: 150)
        ])

        let transport = try XCTUnwrap(transactions().first { $0.category?.name == "Transport" })
        try store.update(transport, with: try expense("150", category: "Food"))
        XCTAssertEqual(try transactions().expensesByCategory, [CategoryTotal(name: "Food", total: 550)])
    }

    func testMonthsHaveTheirOwnTotalsAndBudgets() throws {
        let november = try date(2026, 11, 30, hour: 23)
        let december = try date(2026, 12, 1, hour: 0)
        try store.add(try expense("100", date: november))
        try store.add(try expense("300", date: december))
        try store.add(try expense("50", category: "Bills", date: december))
        try store.setBudget(limitText: "1000", for: Month(containing: november))

        let all = try transactions()
        XCTAssertEqual(all.inMonth(Month(containing: november)).expensesByCategory, [
            CategoryTotal(name: "Food", total: 100)
        ])
        XCTAssertEqual(all.inMonth(Month(containing: december)).expensesByCategory, [
            CategoryTotal(name: "Food", total: 300), CategoryTotal(name: "Bills", total: 50)
        ])
        XCTAssertEqual(try budgets().map(\.monthKey), [202611])
        XCTAssertTrue(all.inMonth(Month(containing: december).adding(1)).isEmpty)
        XCTAssertTrue([Transaction]().expensesByCategory.isEmpty)
    }

    func testMonthsCrossTheYearBoundary() throws {
        let december = Month(containing: try date(2026, 12, 15, hour: 12))
        XCTAssertEqual(december.adding(1).key, 202701)
        XCTAssertEqual(december.adding(1).adding(-1), december)
        XCTAssertEqual(december.adding(-12).key, 202512)
    }

    // MARK: Saving

    func testRecordsAreStillThereAfterReopeningTheStore() throws {
        try store.add(try expense("1234.56"))
        try store.setBudget(limitText: "2500", for: Month(containing: .now))

        container = nil
        container = try openContainer()
        try store.addDefaultCategories()

        XCTAssertEqual(try transactions().map(\.amount), [Decimal(string: "1234.56")])
        XCTAssertEqual(try transactions().first?.category?.name, "Food")
        XCTAssertEqual(try budgets().map(\.limit), [2500])
        let names = try container.mainContext.fetch(FetchDescriptor<FinTrack.Category>()).map(\.name)
        XCTAssertEqual(names.sorted(), ["Bills", "Food", "Shopping", "Transport"])
    }

    // MARK: Helpers

    private func openContainer() throws -> ModelContainer {
        try ModelContainer(
            for: Transaction.self, FinTrack.Category.self, Budget.self,
            configurations: ModelConfiguration(url: storeURL)
        )
    }

    private func transactions() throws -> [Transaction] {
        try container.mainContext.fetch(FetchDescriptor<Transaction>())
    }

    private func budgets() throws -> [Budget] {
        try container.mainContext.fetch(FetchDescriptor<Budget>())
    }

    private func expense(_ amount: String, category name: String = "Food", date: Date = .now) throws -> TransactionDraft {
        let categories = try container.mainContext.fetch(FetchDescriptor<FinTrack.Category>())
        let category = try XCTUnwrap(categories.first { $0.name == name })
        return TransactionDraft(amountText: amount, date: date, category: category)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int) throws -> Date {
        let parts = DateComponents(year: year, month: month, day: day, hour: hour)
        return try XCTUnwrap(Calendar(identifier: .gregorian).date(from: parts))
    }
}
