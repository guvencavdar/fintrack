import Foundation

enum Money {
    static let maximum: Decimal = 999_999_999

    /// Accepts "1200", "1200.50" and "1200,50". Grouping separators are rejected,
    /// because "5,000" means five in one locale and five thousand in another.
    static func parse(_ text: String) throws -> Decimal {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ValidationError.emptyAmount }
        guard !trimmed.hasPrefix("-") else { throw ValidationError.notPositive }
        guard trimmed.wholeMatch(of: /[0-9]+([.,][0-9]{1,2})?/) != nil,
              let amount = Decimal(
                string: trimmed.replacingOccurrences(of: ",", with: "."),
                locale: Locale(identifier: "en_US_POSIX")
              )
        else { throw ValidationError.invalidAmount }
        guard amount > 0 else { throw ValidationError.notPositive }
        guard amount <= maximum else { throw ValidationError.tooLarge }
        return amount
    }

    /// The form `parse` reads back, used to fill a field for editing.
    static func editingText(_ amount: Decimal) -> String {
        NSDecimalNumber(decimal: amount).stringValue
    }
}

extension Decimal {
    /// "5,000 TL" or "12.50 TL", with the separators of the user's region.
    var asTL: String {
        var value = self
        var whole = Decimal()
        NSDecimalRound(&whole, &value, 0, .plain)
        return formatted(.number.precision(.fractionLength(whole == self ? 0 : 2))) + " TL"
    }
}

enum ValidationError: LocalizedError, Equatable {
    case emptyAmount
    case invalidAmount
    case notPositive
    case tooLarge
    case missingCategory
    case futureDate

    var errorDescription: String? {
        switch self {
        case .emptyAmount: "Enter an amount."
        case .invalidAmount: "Enter a number such as 1200 or 1200.50, without thousands separators."
        case .notPositive: "The amount must be greater than zero."
        case .tooLarge: "The amount can be at most \(Money.maximum.asTL)."
        case .missingCategory: "Choose a category."
        case .futureDate: "The date cannot be in the future."
        }
    }
}
