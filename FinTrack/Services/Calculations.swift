import Foundation

struct CategoryTotal: Identifiable, Equatable {
    let name: String
    let total: Decimal

    var id: String { name }
}

extension Array where Element == Transaction {
    var totalIncome: Decimal { total(of: .income) }
    var totalExpenses: Decimal { total(of: .expense) }
    var balance: Decimal { totalIncome - totalExpenses }

    /// Expense totals per category, largest first.
    var expensesByCategory: [CategoryTotal] {
        Dictionary(grouping: filter { $0.type == .expense }) { $0.category?.name ?? "Uncategorized" }
            .map { CategoryTotal(name: $0.key, total: $0.value.totalExpenses) }
            .sorted { ($1.total, $0.name) < ($0.total, $1.name) }
    }

    func inMonth(_ month: Month) -> [Transaction] {
        filter { Month(containing: $0.date) == month }
    }

    private func total(of type: TransactionType) -> Decimal {
        filter { $0.type == type }.reduce(0) { $0 + $1.amount }
    }
}

struct BudgetStatus {
    let limit: Decimal
    let spent: Decimal

    var remaining: Decimal { limit - spent }
    var isOverBudget: Bool { spent > limit }

    var fractionUsed: Double {
        limit > 0 ? NSDecimalNumber(decimal: spent / limit).doubleValue : 0
    }
}
