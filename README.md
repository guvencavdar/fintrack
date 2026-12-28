# FinTrack

FinTrack is an offline personal finance app for iPhone. It records income and expenses, shows the balance, tracks a monthly budget and charts spending by category. All data stays on the device.

Built for the SWE488 Software Implementation course, Fall 2026, by Güven Çavdar (20210416) and Uygar Uncular (20221052).

## Features

| Screen | What it does |
| --- | --- |
| Dashboard | Shows the balance over all months, and the income, expenses and recent transactions of one month |
| Transactions | Lists every transaction by month; add with +, tap to edit, swipe to delete |
| Budget | Sets a limit for a month, shows the spent, remaining and used amounts, and charts expenses by category |

- A transaction has an amount, date, type (income or expense), category and optional description. Only expenses have a category.
- The categories are Food, Transport, Shopping and Bills. The app creates them when it first opens.
- An empty, zero, negative or non-numeric amount, a missing category or a future date is rejected with a message, and nothing is saved.

## Requirements

- A Mac with Xcode 16 or later (built and tested with Xcode 27.2)
- An iPhone Simulator with iOS 17 or later (tested on iOS 27.2)

There are no third-party dependencies.

## Build and run

1. Open `FinTrack.xcodeproj` in Xcode.
2. Select the `FinTrack` scheme and an iPhone Simulator.
3. Press `Cmd + R`.

To start again with empty data, delete the app from the Simulator.

## Structure

```text
FinTrack/
├── Models/      Transaction, Category and Budget (SwiftData), and Month
├── Services/    FinanceStore (add, update, delete, set budget), Calculations, Money (parsing and input checks)
└── Views/       SwiftUI screens and forms, and the Swift Charts chart
FinTrackTests/   Unit tests
FinTrackUITests/ UI tests
```

The screens read saved data with SwiftData queries and make every change through `FinanceStore`, which checks the input first.

## Tests

Press `Cmd + U` in Xcode, or run:

```bash
xcodebuild test -project FinTrack.xcodeproj -scheme FinTrack -destination 'platform=iOS Simulator,name=iPhone 17'
```

- 13 unit tests cover totals, balance, input checks, budgets, months, category totals and saving.
- 4 UI tests cover the full transaction flow with a restart, input errors, the budget, and the chart with an empty month.

The UI tests use a separate data file, so they do not change your records.

## Known limits

- Categories cannot be added or renamed in the app.
- The currency is always TL.
- Amounts are typed without thousands separators, for example `1200` or `1200.50`.


. . 
