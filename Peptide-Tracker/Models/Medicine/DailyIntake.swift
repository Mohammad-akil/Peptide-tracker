import SwiftUI

/// What the daily goals count.
enum IntakeKind: String, CaseIterable, Identifiable {
    case water, protein, fibre

    var id: String { rawValue }

    var title: String {
        switch self {
        case .water: String(localized: "Water")
        case .protein: String(localized: "Protein")
        case .fibre: String(localized: "Fibre")
        }
    }

    var symbol: String {
        switch self {
        case .water: "drop.fill"
        case .protein: "fish.fill"
        case .fibre: "leaf.fill"
        }
    }

    var tint: Color {
        switch self {
        case .water: Color(hex: 0x0A84FF)
        case .protein: Color(hex: 0xE8690B)
        case .fibre: Color(hex: 0x1F8A4C)
        }
    }

    /// What one tap adds: a glass of water, or a few grams.
    func step(ounces: Bool) -> Int {
        switch self {
        case .water: ounces ? Self.millilitres(fromOunces: 8) : 250
        case .protein: 10
        case .fibre: 5
        }
    }

    /// The most a day or a goal can hold, in millilitres or grams.
    var limit: Int { self == .water ? 6000 : self == .protein ? 400 : 100 }

    // MARK: Units

    static func ounces(fromMillilitres ml: Int) -> Int { Int((Double(ml) / 29.5735).rounded()) }
    static func millilitres(fromOunces ounces: Int) -> Int { Int((Double(ounces) * 29.5735).rounded()) }

    /// "1,250 ml", "42 fl oz", "60 g"
    func format(_ amount: Int, ounces: Bool) -> String {
        guard self == .water else { return "\(amount.formatted(.number.locale(AppLanguage.formatLocale))) g" }
        return ounces ? "\(Self.ounces(fromMillilitres: amount).formatted(.number.locale(AppLanguage.formatLocale))) fl oz" : "\(amount.formatted(.number.locale(AppLanguage.formatLocale))) ml"
    }
}

/// One day's water, protein and fibre, as the user logged them.
struct DailyIntake: Identifiable, Codable, Hashable {
    var id = UUID()
    /// Start of the day; one entry per day.
    var day: Date
    var waterMl = 0
    var proteinG = 0
    var fibreG = 0

    subscript(kind: IntakeKind) -> Int {
        get {
            switch kind {
            case .water: waterMl
            case .protein: proteinG
            case .fibre: fibreG
            }
        }
        set {
            let value = min(max(newValue, 0), kind.limit)
            switch kind {
            case .water: waterMl = value
            case .protein: proteinG = value
            case .fibre: fibreG = value
            }
        }
    }
}

/// The user's own daily goals. Protein and fibre start at the FDA Daily
/// Values; water has none, so it starts at a round 2 litres to edit.
struct IntakeGoals: Codable, Hashable {
    var waterMl = 2000
    var proteinG = 50
    var fibreG = 28

    subscript(kind: IntakeKind) -> Int {
        get {
            switch kind {
            case .water: waterMl
            case .protein: proteinG
            case .fibre: fibreG
            }
        }
        set {
            let value = min(max(newValue, 1), kind.limit)
            switch kind {
            case .water: waterMl = value
            case .protein: proteinG = value
            case .fibre: fibreG = value
            }
        }
    }
}
