import Foundation

/// Something the user wants to ask at their next appointment.
struct VisitQuestion: Identifiable, Codable, Hashable {
    var id = UUID()
    var text: String
    /// Ticked off once asked, which leaves it out of the report.
    var isAsked = false

    /// Common things to ask. Questions only; the app never answers them.
    static var suggestions: [String] {
        [
            String(localized: "What should I do if I miss a dose?"),
            String(localized: "What can help with my side effects?"),
            String(localized: "Is my weight change on track?"),
            String(localized: "Do I need any tests before my next visit?"),
        ]
    }
}
