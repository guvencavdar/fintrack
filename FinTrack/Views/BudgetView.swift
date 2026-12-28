import Charts
import SwiftData
import SwiftUI

struct BudgetView: View {
    @Binding var month: Month
    @Query private var transactions: [Transaction]
    @Query private var budgets: [Budget]
    @State private var isEditing = false

    var body: some View {
        let monthly = transactions.inMonth(month)
        let budget = budgets.first { $0.monthKey == month.key }

        NavigationStack {
            List {
                Section { MonthPicker(month: $month) }

                Section("Monthly budget") {
                    if let budget {
                        BudgetStatusRows(status: BudgetStatus(limit: budget.limit, spent: monthly.totalExpenses))
                    } else {
                        Text("No budget set for this month.").foregroundStyle(.secondary)
                    }
                    Button(budget == nil ? "Set budget" : "Change budget") { isEditing = true }
                }

                Section("Spending by category") {
                    if monthly.expensesByCategory.isEmpty {
                        Text("No expenses in this month.").foregroundStyle(.secondary)
                    } else {
                        CategoryChart(totals: monthly.expensesByCategory)
                    }
                }
            }
            .navigationTitle("Budget")
            .sheet(isPresented: $isEditing) { BudgetForm(month: month, budget: budget) }
        }
    }
}

private struct BudgetStatusRows: View {
    let status: BudgetStatus

    var body: some View {
        AmountRow(title: "Limit", amount: status.limit, identifier: "limit")
        AmountRow(title: "Spent", amount: status.spent, identifier: "spent")
        AmountRow(
            title: status.isOverBudget ? "Over by" : "Remaining",
            amount: abs(status.remaining),
            identifier: "remaining"
        )
        VStack(alignment: .leading) {
            ProgressView(value: min(status.fractionUsed, 1))
                .tint(status.isOverBudget ? .red : .accentColor)
                .accessibilityHidden(true)
            // Rounded down, so 99.9% never reads as a fully used budget.
            Text(status.fractionUsed.formatted(.percent.precision(.fractionLength(0)).rounded(rule: .down)) + " used")
                .font(.caption)
                .accessibilityIdentifier("percentUsed")
        }
        if status.isOverBudget {
            Label("Over budget", systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
                .accessibilityIdentifier("overBudget")
        }
    }
}

private struct CategoryChart: View {
    /// Leaves space on the right of the longest bar for its amount.
    private static let labelRoom = 1.6

    let totals: [CategoryTotal]

    @ScaledMetric(relativeTo: .caption) private var rowHeight = 56.0

    var body: some View {
        Chart(totals) { item in
            BarMark(
                x: .value("Spent", plotValue(item.total)),
                y: .value("Category", item.name),
                height: 14
            )
            .cornerRadius(4)
            .annotation(position: .top, alignment: .leading) {
                Text(item.name).font(.caption)
            }
            .annotation(position: .trailing) {
                Text(item.total.asTL).font(.caption).monospacedDigit()
            }
            .accessibilityLabel(item.name)
            .accessibilityValue(item.total.asTL)
        }
        .chartXScale(domain: 0...(totals.map { plotValue($0.total) }.max() ?? 1) * Self.labelRoom)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(height: Double(totals.count) * rowHeight)
    }

    private func plotValue(_ amount: Decimal) -> Double {
        NSDecimalNumber(decimal: amount).doubleValue
    }
}

private struct BudgetForm: View {
    let month: Month

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var limitText: String
    @State private var errorMessage: String?

    init(month: Month, budget: Budget?) {
        self.month = month
        _limitText = State(initialValue: budget.map { Money.editingText($0.limit) } ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Limit (TL)") {
                        TextField("0", text: $limitText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityLabel("Limit in TL")
                            .accessibilityIdentifier("budgetLimit")
                    }
                } footer: {
                    if let errorMessage {
                        FormError(message: errorMessage)
                    }
                }
            }
            .navigationTitle("Budget for \(month.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
        }
        .presentationDetents([.medium])
    }

    private func save() {
        do {
            try FinanceStore(context: context).setBudget(limitText: limitText, for: month)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
