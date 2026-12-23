import Foundation

/// What the user picked, applied to settings only when setup finishes.
struct OnboardingAnswers {
    var journey: GLP1Journey?
    var route: GLP1Route?
    var medication: GLP1Medication?
    var otherMedication = ""
    /// In mg; nil when Other is picked or nothing is.
    var dose: Double?
    var isOtherDose = false
    var otherDose = ""
    var device: GLP1Device?
    var otherDevice = ""
    var frequency: GLP1Frequency?
    /// The wheel under Custom, 1 to 21.
    var customIntervalDays = 3
    /// The next dose's day and time; starts at the next full hour.
    var nextDose = Self.defaultNextDose
    /// Nil until changed; see `dosesLeft`.
    var dosesOnHand: Int?
    /// Continue on "When is your next dose?" adds their medicine; Skip doesn't.
    var addsMedicine = false
    /// Nil until the wheel is touched, so Skip leaves the profile empty.
    var heightCm: Int?
    var usesImperialHeight = Locale.current.measurementSystem == .us
    static let defaultHeightCm = 170
    var weightUnit: WeightUnit = Locale.current.measurementSystem == .us ? .lb : .kg
    var currentWeightKg: Double?
    var startWeightKg: Double?
    var startDate: Date?
    static let defaultWeightKg = 80.0
    var goalWeightKg: Double?
    var pace = GoalPace.balanced
    var concerns: Set<SideEffectConcern> = []
    var otherConcern = ""
    var reasons: Set<GoalReason> = []
    var otherReason = ""
    var wantsDailyGoals = true
    var wantsHealthSync = false
    /// Only tailors the later setup screens; never saved.
    var challenges: Set<OnboardingChallenge> = []
    var agreed: Set<OnboardingChallenge> = []

    /// Where the goal slider starts: the top of the healthy BMI range, or
    /// 10% below now if that's closer, never above the current weight.
    var suggestedGoalKg: Double {
        let current = currentWeightKg ?? Self.defaultWeightKg
        let metres = Double(heightCm ?? Self.defaultHeightCm) / 100
        let healthyTop = 24.9 * metres * metres
        return min(current, max(healthyTop, current * 0.9))
    }

    /// The medication as the setup screen names it: the typed name for Other.
    var medicationLabel: String {
        guard let medication else { return String(localized: "Not set") }
        let typed = otherMedication.trimmingCharacters(in: .whitespaces)
        return medication == .other && !typed.isEmpty ? typed : medication.title
    }

    private static var defaultNextDose: Date {
        Calendar.current.nextDate(after: .now, matching: DateComponents(minute: 0), matchingPolicy: .nextTime) ?? .now
    }

    /// A box of four pens, or a month of daily doses, until they say.
    var dosesLeft: Int { dosesOnHand ?? (intervalDays == 1 ? 30 : 4) }

    /// Whether they named the medicine, so it can be added for them.
    private var namesMedicine: Bool {
        guard let medication, medication != .dontKnow else { return false }
        return medication != .other || !otherMedication.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// The dose as a label: "0.5 mg", or what was typed under Other.
    private var doseLabel: String {
        isOtherDose ? otherDose.trimmingCharacters(in: .whitespaces) : (dose.map { (medication ?? .dontKnow).doseLabel($0) } ?? "")
    }

    /// Their GLP-1, built only from what they entered. Nil when they
    /// skipped it or didn't say enough.
    func medicine(settings: AppSettings) -> Medicine? {
        guard addsMedicine, asks(.nextDose), let medication, let intervalDays else { return nil }
        let isPill = medication.isPill || route == .pill
        return Medicine(
            name: medicationLabel,
            strength: doseLabel,
            type: isPill ? .tablet : .injection,
            color: .purple,
            stock: dosesLeft,
            capacity: max(dosesLeft, 1),
            perDay: 1,
            intakeTimes: [TimeOfDay(date: nextDose)],
            reminderDaysBefore: settings.defaultDaysBefore,
            reminderTime: settings.defaultReminderTime,
            frequency: intervalDays == 1 ? .daily : .everyNDays(intervalDays),
            scheduleStart: intervalDays == 1 ? nil : nextDose.startOfDay
        )
    }

    /// The device question is only for injections.
    var asksDevice: Bool { route != .pill }

    /// Steps that don't apply to these answers: the device for pills, and
    /// where you started for someone who hasn't started.
    func asks(_ step: OnboardingStep) -> Bool {
        switch step {
        case .device: asksDevice
        case .start: journey != .notStarted
        // Needs a medicine and how often it's taken.
        case .nextDose: journey != .notStarted && namesMedicine && intervalDays != nil
        case .momentum: goalWeightKg != nil
        // Pace only matters when there's weight to lose.
        case .pace: (goalWeightKg ?? .infinity) < (currentWeightKg ?? Self.defaultWeightKg) - 0.05
        default: true
        }
    }

    /// Weigh-ins to save: the start weight on its date, then today's.
    var weighIns: [(kilograms: Double, day: Date)] {
        var entries: [(kilograms: Double, day: Date)] = []
        if journey != .notStarted, let startWeightKg {
            entries.append((startWeightKg, startDate ?? .now))
        }
        if let currentWeightKg { entries.append((currentWeightKg, .now)) }
        return entries
    }

    /// Days between doses, once a frequency is picked.
    var intervalDays: Int? {
        guard let frequency else { return nil }
        return frequency.fixedDays ?? customIntervalDays
    }

    /// Puts a question back to its default — what Skip does.
    mutating func reset(_ step: OnboardingStep) {
        switch step {
        case .journey: journey = nil
        case .route: route = nil
        case .medication: medication = nil; otherMedication = ""
        case .dose: dose = nil; isOtherDose = false; otherDose = ""
        case .device: device = nil; otherDevice = ""
        case .frequency: frequency = nil; customIntervalDays = 3
        case .nextDose: nextDose = Self.defaultNextDose; dosesOnHand = nil; addsMedicine = false
        case .height: heightCm = nil
        case .weight: currentWeightKg = nil
        case .start: startWeightKg = nil; startDate = nil
        case .goal: goalWeightKg = nil
        case .pace: pace = .balanced
        case .sideEffects: concerns = []; otherConcern = ""
        case .reason: reasons = []; otherReason = ""
        case .tracking: wantsDailyGoals = true; wantsHealthSync = false
        case .challenges: challenges = []
        case .statements: agreed = []
        default: break
        }
    }

    func apply(to settings: inout AppSettings) {
        settings.glp1Journey = journey
        settings.glp1Route = route
        settings.glp1Medication = medication
        settings.glp1OtherMedication = medication == .other ? otherMedication.trimmingCharacters(in: .whitespaces) : ""
        settings.glp1Dose = doseLabel
        let injects = route != .pill
        settings.glp1Device = injects ? device : nil
        settings.glp1OtherDevice = injects && device == .other ? otherDevice.trimmingCharacters(in: .whitespaces) : ""
        settings.glp1IntervalDays = intervalDays
        if let heightCm { settings.heightCm = Double(heightCm) }
        if heightCm != nil || currentWeightKg != nil || startWeightKg != nil {
            settings.weightUnit = weightUnit
        }
        settings.glp1StartDate = journey == .notStarted ? nil : startDate
        settings.goalWeightKg = goalWeightKg
        settings.weeklyGoalKg = asks(.pace) ? pace.kilogramsPerWeek : nil
        settings.sideEffectConcerns = route == .pill ? concerns.subtracting([.injectionAnxiety]) : concerns
        settings.goalReasons = reasons
        settings.tracksIntake = wantsDailyGoals
        settings.otherGoalReason = reasons.contains(.other) ? otherReason.trimmingCharacters(in: .whitespaces) : ""
        settings.otherSideEffectConcern = concerns.contains(.other) ? otherConcern.trimmingCharacters(in: .whitespaces) : ""
    }
}
