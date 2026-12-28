import SwiftUI

struct RootView: View {
    /// Shared, so Dashboard and Budget always show the same month.
    @State private var month = Month(containing: .now)

    var body: some View {
        TabView {
            DashboardView(month: $month)
                .tabItem { Label("Dashboard", systemImage: "house") }
            TransactionsView()
                .tabItem { Label("Transactions", systemImage: "list.bullet") }
            BudgetView(month: $month)
                .tabItem { Label("Budget", systemImage: "chart.bar") }
        }
    }
}

struct MonthPicker: View {
    @Binding var month: Month

    var body: some View {
        HStack {
            stepButton("Previous month", systemImage: "chevron.left", months: -1)
            Text(month.title)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("month")
            stepButton("Next month", systemImage: "chevron.right", months: 1)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
    }

    private func stepButton(_ title: String, systemImage: String, months: Int) -> some View {
        Button { month = month.adding(months) } label: {
            Label(title, systemImage: systemImage)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
    }
}

struct AmountRow: View {
    let title: String
    let amount: Decimal
    let identifier: String

    var body: some View {
        LabeledContent(title) {
            Text(amount.asTL)
                .monospacedDigit()
                .accessibilityIdentifier(identifier)
        }
    }
}
