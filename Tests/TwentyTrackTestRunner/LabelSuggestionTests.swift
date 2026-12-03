import Foundation
import TwentyCore

func runLabelSuggestionTests() {
    func entry(_ label: String, _ s: (Int, Int), _ e: (Int, Int)) -> Entry {
        Entry(start: makeDate(2026, 12, 1, s.0, s.1), end: makeDate(2026, 12, 1, e.0, e.1), labelID: label, text: "")
    }
    func seg(_ id: String, _ s: (Int, Int), _ e: (Int, Int)) -> AppUsageSegment {
        AppUsageSegment(bundleID: id, name: id, start: makeDate(2026, 12, 1, s.0, s.1), end: makeDate(2026, 12, 1, e.0, e.1))
    }
    func usage(_ id: String, minutes: Double) -> AppUsageTotal {
        AppUsageTotal(bundleID: id, name: id, seconds: minutes * 60)
    }
    let history = LabelSuggestion.learn(
        entries: [entry("calls", (9, 0), (10, 0)), entry("focus-mma", (10, 0), (12, 0)), entry("calls", (14, 0), (14, 40))],
        segments: [seg("zoom", (9, 0), (10, 0)), seg("xcode", (10, 0), (11, 50)), seg("zoom", (11, 50), (12, 0)),
                   seg("zoom", (14, 0), (14, 40))]
    )
    let all: Set<String> = ["calls", "focus-mma", "no-focus"]

    test("the label you usually pick for the apps in front wins") {
        let zoom = LabelSuggestion.suggest(history, usage: [usage("zoom", minutes: 15)], allowedLabelIDs: all)
        try expectEqual(zoom?.labelID, "calls")
        try expectEqual(zoom?.becauseOf, "zoom")
        let xcode = LabelSuggestion.suggest(history, usage: [usage("xcode", minutes: 18)], allowedLabelIDs: all)
        try expectEqual(xcode?.labelID, "focus-mma")
    }

    test("no suggestion without enough history, usage or a clear winner") {
        try expectNil(LabelSuggestion.suggest(history, usage: [usage("netflix", minutes: 20)], allowedLabelIDs: all),
                      "unknown app")
        try expectNil(LabelSuggestion.suggest(history, usage: [usage("zoom", minutes: 2)], allowedLabelIDs: all),
                      "too little usage in the span")
        try expectNil(LabelSuggestion.suggest(
            history, usage: [usage("zoom", minutes: 10), usage("xcode", minutes: 10)], allowedLabelIDs: all
        ), "split evenly — no clear winner")
    }

    test("archived or removed labels are never suggested") {
        try expectNil(LabelSuggestion.suggest(history, usage: [usage("zoom", minutes: 15)], allowedLabelIDs: ["focus-mma"]))
    }
}
