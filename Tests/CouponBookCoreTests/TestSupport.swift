import Foundation
@testable import CouponBookCore

/// New York calendar, so period boundaries and daylight saving behave the same on every machine.
let nyCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    calendar.locale = Locale(identifier: "zh_CN")
    return calendar
}()

let testEngine = PeriodEngine(calendar: nyCalendar)

/// A moment in New York (whole seconds, so it survives an ISO 8601 round trip).
func nyDate(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0) -> Date {
    nyCalendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}

/// Start of a New York day.
func nyDay(_ year: Int, _ month: Int, _ day: Int) -> Date {
    nyDate(year, month, day, hour: 0)
}

func span(_ start: Date, _ end: Date) -> DateInterval {
    DateInterval(start: start, end: end)
}

func makeTemporaryDirectory() throws -> URL {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("CouponBookTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}
