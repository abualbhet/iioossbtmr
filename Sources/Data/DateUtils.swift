import Foundation

enum DateUtils {
    static let gameTimeZone: TimeZone = TimeZone(identifier: "Asia/Jakarta") ?? TimeZone(secondsFromGMT: 7 * 3600)!

    private static let isoFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let isoPlain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    private static let naiveFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = gameTimeZone
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()

    /// Equivalent of java.time.Instant.parse.
    static func parseInstant(_ string: String) -> Date? {
        if let d = isoFractional.date(from: string) { return d }
        return isoPlain.date(from: string)
    }

    /// "yyyy-MM-dd HH:mm:ss" interpreted in the game time zone (Asia/Jakarta).
    static func parseNaive(_ string: String) -> Date? {
        naiveFormatter.date(from: string)
    }

    /// Equivalent of Instant.toString (UTC, ISO-8601).
    static func isoString(_ date: Date) -> String {
        isoFractional.string(from: date)
    }
}
