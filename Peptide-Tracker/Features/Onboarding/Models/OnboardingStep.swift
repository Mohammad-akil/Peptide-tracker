import Foundation

/// The screens of first-run setup, in order. Every question changes how the
/// app behaves; skipping one keeps its default.
enum OnboardingStep: Int, CaseIterable, Comparable {
    // Raw names double as `-onboarding <step>` debug launch arguments.
    case getStarted, tour, welcome
    case journey, route, medication, dose, device, frequency, nextDose
    case height, weight, start, goal, momentum, pace
    case sideEffects, reason, tracking
    case challenges, statements, solution, reminders, demo
    case settingUp, paywall

    static let questionCount = 17

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    /// Filled segments of the progress bar. Info screens share the
    /// question before them.
    var progress: Int {
        switch self {
        case .getStarted, .tour, .welcome: 0
        case .journey: 1
        case .route: 2
        case .medication: 3
        case .dose: 4
        case .device: 5
        case .frequency: 6
        case .nextDose: 7
        case .height: 8
        case .weight: 9
        case .start: 10
        case .goal, .momentum: 11
        case .pace: 12
        case .sideEffects: 13
        case .reason: 14
        case .tracking: 15
        case .challenges: 16
        case .statements, .solution, .reminders, .demo, .settingUp, .paywall: 17
        }
    }

    var isQuestion: Bool {
        [.journey, .route, .medication, .dose, .device, .frequency, .nextDose, .height, .weight, .start, .goal, .pace, .sideEffects, .reason, .tracking, .challenges, .statements].contains(self)
    }

    var next: Self? { Self(rawValue: rawValue + 1) }
    var previous: Self? { Self(rawValue: rawValue - 1) }
}
