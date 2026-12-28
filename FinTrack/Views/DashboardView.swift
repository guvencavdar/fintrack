import SwiftData
import SwiftUI

struct DashboardView: View {
    private static let recentCount = 5

    @Binding var month: Month
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]

    var body: some View {
        let monthly = transactions.inMonth(month)

        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Balance").foregroundStyle(.secondary)
                        Text(transactions.balance.asTL)
                            .font(.largeTitle.bold())
                            .minimumScaleFactor(0.5)
                            .lineLimit(1)
                            .accessibilityIdentifier("balance")
                    }
                } footer: {
                    Text("All income minus all expenses, in every month.")
                }

                Section {
                    MonthPicker(month: $month)
                    AmountRow(title: "Income", amount: monthly.totalIncome, identifier: "income")
                    AmountRow(title: "Expenses", amount: monthly.totalExpenses, identifier: "expenses")
                }

                Section("Recent in \(month.title)") {
                    if monthly.isEmpty {
                        Text("No transactions in this month.").foregroundStyle(.secondary)
                    }
                    ForEach(monthly.prefix(Self.recentCount)) { TransactionRow(transaction: $0) }
                }
            }
            .navigationTitle("Dashboard")
        }
    }
}
