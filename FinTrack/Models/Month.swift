import Foundation

struct Month: Hashable {
    private static let monthsPerYear = 12

    let year: Int
    let month: Int

    private static var calendar: Calendar { Calendar(identifier: .gregorian) }

    init(containing date: Date) {
        let parts = Self.calendar.dateComponents([.year, .month], from: date)
        year = parts.year ?? 0
        month = parts.month ?? 1
    }

    private init(monthIndex: Int) {
        year = monthIndex / Self.monthsPerYear
        month = monthIndex % Self.monthsPerYear + 1
    }

    var key: Int { year * 100 + month }

    var title: String {
        let start = Self.calendar.date(from: DateComponents(year: year, month: month)) ?? .now
        return start.formatted(.dateTime.month(.wide).year())
    }

    func adding(_ months: Int) -> Month {
        Month(monthIndex: year * Self.monthsPerYear + month - 1 + months)
    }
}
