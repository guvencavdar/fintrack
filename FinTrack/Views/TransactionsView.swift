import SwiftData
import SwiftUI

struct TransactionsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @State private var isAdding = false
    @State private var editing: Transaction?
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                ForEach(months, id: \.self) { month in
                    Section(month.title) {
                        ForEach(transactions.inMonth(month)) { transaction in
                            Button { editing = transaction } label: {
                                TransactionRow(transaction: transaction)
                            }
                            .tint(.primary)
                            .swipeActions {
                                Button("Delete", role: .destructive) { delete(transaction) }
                            }
                        }
                    }
                }
            }
            .overlay {
                if transactions.isEmpty {
                    ContentUnavailableView(
                        "No transactions yet",
                        systemImage: "tray",
                        description: Text("Tap + to add income or an expense.")
                    )
                }
            }
            .navigationTitle("Transactions")
            .toolbar {
                Button("Add transaction", systemImage: "plus") { isAdding = true }
            }
            .sheet(isPresented: $isAdding) { TransactionForm(transaction: nil) }
            .sheet(item: $editing) { TransactionForm(transaction: $0) }
            .errorAlert($errorMessage)
        }
    }

    private var months: [Month] {
        Set(transactions.map { Month(containing: $0.date) }).sorted { $0.key > $1.key }
    }

    private func delete(_ transaction: Transaction) {
        do {
            try FinanceStore(context: context).delete(transaction)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct TransactionRow: View {
    let transaction: Transaction

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text((transaction.type == .income ? "+" : "−") + transaction.amount.asTL)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private var kind: String { transaction.category?.name ?? transaction.type.title }
    private var title: String { transaction.note.isEmpty ? kind : transaction.note }

    private var subtitle: String {
        let date = transaction.date.formatted(date: .abbreviated, time: .omitted)
        return transaction.note.isEmpty ? date : "\(kind), \(date)"
    }
}

extension View {
    func errorAlert(_ message: Binding<String?>) -> some View {
        alert(
            "Something went wrong",
            isPresented: Binding(get: { message.wrappedValue != nil }, set: { if !$0 { message.wrappedValue = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}
