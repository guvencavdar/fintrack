import SwiftData
import SwiftUI

/// Adds a transaction, or edits the one it is given.
struct TransactionForm: View {
    let transaction: Transaction?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Category.name) private var categories: [Category]
    @State private var draft: TransactionDraft
    @State private var errorMessage: String?
    @State private var isConfirmingDelete = false

    init(transaction: Transaction?) {
        self.transaction = transaction
        _draft = State(initialValue: transaction.map {
            TransactionDraft(
                type: $0.type,
                amountText: Money.editingText($0.amount),
                date: $0.date,
                category: $0.category,
                note: $0.note
            )
        } ?? TransactionDraft())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Type", selection: $draft.type) {
                        ForEach(TransactionType.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    LabeledContent("Amount (TL)") {
                        TextField("0", text: $draft.amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityLabel("Amount in TL")
                            .accessibilityIdentifier("amount")
                    }
                    if draft.type == .expense {
                        Picker("Category", selection: $draft.category) {
                            Text("Choose").tag(Category?.none)
                            ForEach(categories) { Text($0.name).tag(Category?.some($0)) }
                        }
                    }
                    DatePicker("Date", selection: $draft.date, in: ...Date.now, displayedComponents: .date)
                    TextField("Description (optional)", text: $draft.note)
                        .accessibilityIdentifier("description")
                } footer: {
                    if let errorMessage {
                        FormError(message: errorMessage)
                    }
                }

                if transaction != nil {
                    Button("Delete transaction", role: .destructive) { isConfirmingDelete = true }
                        .confirmationDialog(
                            "Delete this transaction?",
                            isPresented: $isConfirmingDelete,
                            titleVisibility: .visible
                        ) {
                            Button("Delete", role: .destructive, action: delete)
                        }
                }
            }
            .navigationTitle(transaction == nil ? "Add transaction" : "Edit transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
        }
    }

    private func save() {
        perform { store in
            if let transaction {
                try store.update(transaction, with: draft)
            } else {
                try store.add(draft)
            }
        }
    }

    private func delete() {
        guard let transaction else { return }
        perform { try $0.delete(transaction) }
    }

    private func perform(_ action: (FinanceStore) throws -> Void) {
        do {
            try action(FinanceStore(context: context))
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct FormError: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.circle")
            .foregroundStyle(.red)
            .accessibilityIdentifier("error")
    }
}
