import Foundation
import SwiftData

/// What the user typed in the transaction form, before it is checked.
struct TransactionDraft {
    var type: TransactionType = .expense
    var amountText = ""
    var date = Date.now
    var category: Category?
    var note = ""

    func validatedAmount() throws -> Decimal {
        let amount = try Money.parse(amountText)
        if type == .expense && category == nil { throw ValidationError.missingCategory }
        if date > .now { throw ValidationError.futureDate }
        return amount
    }
}

/// Every write to the saved data goes through here.
@MainActor
struct FinanceStore {
    let context: ModelContext

    func addDefaultCategories() throws {
        guard try context.fetchCount(FetchDescriptor<Category>()) == 0 else { return }
        Category.defaultNames.forEach { context.insert(Category(name: $0)) }
        try save()
    }

    func add(_ draft: TransactionDraft) throws {
        let amount = try draft.validatedAmount()
        context.insert(Transaction(
            amount: amount,
            date: draft.date,
            type: draft.type,
            category: draft.type == .expense ? draft.category : nil,
            note: draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        ))
        try save()
    }

    func update(_ transaction: Transaction, with draft: TransactionDraft) throws {
        transaction.amount = try draft.validatedAmount()
        transaction.date = draft.date
        transaction.type = draft.type
        transaction.category = draft.type == .expense ? draft.category : nil
        transaction.note = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        try save()
    }

    func delete(_ transaction: Transaction) throws {
        context.delete(transaction)
        try save()
    }

    func setBudget(limitText: String, for month: Month) throws {
        let limit = try Money.parse(limitText)
        let key = month.key
        let existing = try context.fetch(FetchDescriptor<Budget>(predicate: #Predicate { $0.monthKey == key }))
        if let budget = existing.first {
            budget.limit = limit
        } else {
            context.insert(Budget(monthKey: key, limit: limit))
        }
        try save()
    }

    private func save() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
