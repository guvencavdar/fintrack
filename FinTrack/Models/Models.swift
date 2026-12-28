import Foundation
import SwiftData

enum TransactionType: String, Codable, CaseIterable, Identifiable {
    case income
    case expense

    var id: Self { self }
    var title: String { rawValue.capitalized }
}

@Model
final class Transaction {
    var amount: Decimal
    var date: Date
    var type: TransactionType
    /// Only expenses have a category.
    var category: Category?
    /// Shown as "Description": SwiftData does not allow a property named `description`.
    var note: String

    init(amount: Decimal, date: Date, type: TransactionType, category: Category?, note: String) {
        self.amount = amount
        self.date = date
        self.type = type
        self.category = category
        self.note = note
    }
}

@Model
final class Category {
    static let defaultNames = ["Food", "Transport", "Shopping", "Bills"]

    @Attribute(.unique) var name: String

    init(name: String) {
        self.name = name
    }
}

/// The spending limit of one calendar month.
@Model
final class Budget {
    /// `Month.key`, for example 202612.
    @Attribute(.unique) var monthKey: Int
    var limit: Decimal

    init(monthKey: Int, limit: Decimal) {
        self.monthKey = monthKey
        self.limit = limit
    }
}
