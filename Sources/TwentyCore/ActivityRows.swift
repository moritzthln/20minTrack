import Foundation

/// The rows of the Activity list, Timer-style: apps; promoted websites
/// (e.g. youtube.com) as their own rows merged across browsers; and each
/// browser as one row holding its own time plus its other websites,
/// which it lists below itself. Pure display math — stored data never
/// changes, so history follows the current promoted list.
public enum ActivityRows {
    public enum Kind: Equatable { case app, site, browser }

    public struct Row: Equatable {
        public let id: String
        public let name: String
        public let kind: Kind
        public let seconds: TimeInterval
        /// Browser rows: their websites, most time first.
        public let domains: [(domain: String, seconds: TimeInterval)]

        public static func == (lhs: Row, rhs: Row) -> Bool {
            lhs.id == rhs.id && lhs.seconds == rhs.seconds
        }
    }

    /// Row for websites recorded before the browser was stored with them.
    public static let unknownBrowserID = "browser:unknown"
    static let sitePrefix = "site:"

    /// Names for browsers that only appear through their websites.
    static let browserNames = [
        "com.google.Chrome": "Google Chrome", "com.apple.Safari": "Safari",
        "company.thebrowser.Browser": "Arc", "com.brave.Browser": "Brave Browser",
        "com.microsoft.edgemac": "Microsoft Edge", "org.mozilla.firefox": "Firefox",
        "com.operasoftware.Opera": "Opera",
    ]

    /// The row a segment is counted in.
    public static func rowID(for segment: AppUsageSegment, promoted: [String]) -> String {
        guard let domain = domain(of: segment) else { return segment.bundleID }
        if let entry = promoted.first(where: { matches(domain, $0) }) { return sitePrefix + entry }
        return segment.browserBundleID ?? unknownBrowserID
    }

    public static func secondsByRow(
        _ segments: [AppUsageSegment], in range: DateInterval, promoted: [String]
    ) -> [String: TimeInterval] {
        var result: [String: TimeInterval] = [:]
        for segment in segments {
            let seconds = clipped(segment, range)
            if seconds > 0 { result[rowID(for: segment, promoted: promoted), default: 0] += seconds }
        }
        return result
    }

    public static func build(
        _ segments: [AppUsageSegment], in range: DateInterval, promoted: [String]
    ) -> [Row] {
        var seconds: [String: TimeInterval] = [:]
        var names: [String: (name: String, start: Date)] = [:]
        var domains: [String: [String: TimeInterval]] = [:]
        var browsers = Set<String>()
        for segment in segments {
            let time = clipped(segment, range)
            guard time > 0 else { continue }
            let id = rowID(for: segment, promoted: promoted)
            seconds[id, default: 0] += time
            if let domain = domain(of: segment), !id.hasPrefix(sitePrefix) {
                browsers.insert(id)
                domains[id, default: [:]][domain, default: 0] += time
            } else if !id.hasPrefix(sitePrefix), segment.start >= (names[id]?.start ?? .distantPast) {
                names[id] = (segment.name, segment.start)
            }
        }
        var rows: [Row] = []
        for (id, total) in seconds {
            rows.append(makeRow(id: id, total: total, isBrowser: browsers.contains(id),
                                name: names[id]?.name, domains: domains[id] ?? [:]))
        }
        rows.sort { $0.seconds == $1.seconds ? $0.id < $1.id : $0.seconds > $1.seconds }
        return rows
    }

    private static func makeRow(
        id: String, total: TimeInterval, isBrowser: Bool, name: String?, domains: [String: TimeInterval]
    ) -> Row {
        let isSite = id.hasPrefix(sitePrefix)
        let kind: Kind = isSite ? .site : (isBrowser ? .browser : .app)
        let fallback = id == unknownBrowserID ? "Browser" : (browserNames[id] ?? id)
        let title: String = isSite ? String(id.dropFirst(sitePrefix.count)) : (name ?? fallback)
        var list: [(domain: String, seconds: TimeInterval)] = []
        for (domain, seconds) in domains { list.append((domain: domain, seconds: seconds)) }
        list.sort { $0.seconds == $1.seconds ? $0.domain < $1.domain : $0.seconds > $1.seconds }
        return Row(id: id, name: title, kind: kind, seconds: total, domains: list)
    }

    /// A borrowed browser must have been in front at most this far away.
    static let maxBrowserGap: TimeInterval = 10 * 60

    /// Websites recorded without their browser get the browser that was in
    /// front closest in time (a browser app segment or a website with a
    /// known browser), within 10 minutes. Otherwise they stay unassigned.
    public static func inferringBrowsers(_ segments: [AppUsageSegment]) -> [AppUsageSegment] {
        let known: [(start: Date, end: Date, browser: String)] = segments.compactMap { segment in
            if let browser = segment.browserBundleID { return (segment.start, segment.end, browser) }
            if browserNames[segment.bundleID] != nil { return (segment.start, segment.end, segment.bundleID) }
            return nil
        }
        guard !known.isEmpty else { return segments }
        return segments.map { segment in
            guard domain(of: segment) != nil, segment.browserBundleID == nil else { return segment }
            func gap(_ other: (start: Date, end: Date, browser: String)) -> TimeInterval {
                if other.end <= segment.start { return segment.start.timeIntervalSince(other.end) }
                if other.start >= segment.end { return other.start.timeIntervalSince(segment.end) }
                return 0
            }
            guard let nearest = known.min(by: { gap($0) < gap($1) }),
                  gap(nearest) <= maxBrowserGap else { return segment }
            return AppUsageSegment(
                id: segment.id, bundleID: segment.bundleID, name: segment.name,
                start: segment.start, end: segment.end, browserBundleID: nearest.browser
            )
        }
    }

    static func domain(of segment: AppUsageSegment) -> String? {
        guard segment.bundleID.hasPrefix(sitePrefix) else { return nil }
        let host = segment.bundleID.dropFirst(sitePrefix.count).lowercased()
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    /// "m.youtube.com" matches "youtube.com"; "notyoutube.com" does not.
    static func matches(_ host: String, _ entry: String) -> Bool {
        host == entry || host.hasSuffix("." + entry)
    }

    static func clipped(_ segment: AppUsageSegment, _ range: DateInterval) -> TimeInterval {
        max(0, min(segment.end, range.end).timeIntervalSince(max(segment.start, range.start)))
    }
}
