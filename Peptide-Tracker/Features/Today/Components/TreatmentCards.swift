import SwiftUI

/// A medicine taken now and then (a weekly shot, say): the dose to take
/// next and the one before it. Only the user's own schedule and logs.
struct TreatmentPlan: Identifiable {
    let medicine: Medicine
    let next: ScheduledDose
    let last: DoseLog?

    var id: UUID { medicine.id }

    func isDueToday(now: Date) -> Bool { next.day == now.startOfDay }

    /// Whole days from today to the next dose.
    func daysToGo(now: Date) -> Int {
        max(0, Calendar.current.days(from: now, to: next.day))
    }

    /// How far through the wait between doses today is, 0–1.
    func progress(now: Date) -> Double {
        let interval = max(1 / medicine.frequency.doseDayFraction, 1)
        return min(max(1 - Double(daysToGo(now: now)) / interval, 0), 1)
    }
}

extension MedicineStore {
    /// Medicines taken at most every other day, soonest dose first. Daily
    /// ones are already the list on Today, so they get no card.
    func treatmentPlans(now: Date = .now) -> [TreatmentPlan] {
        medicines
            .filter { !$0.frequency.isDaily && $0.frequency.doseDayFraction <= 0.5 }
            .compactMap { medicine -> TreatmentPlan? in
                guard let next = nextDose(of: medicine, from: now.startOfDay) else { return nil }
                let last = doseLogs
                    .filter { $0.medicineID == medicine.id && $0.isTaken }
                    .max { ($0.takenAt ?? .distantPast) < ($1.takenAt ?? .distantPast) }
                return TreatmentPlan(medicine: medicine, next: next, last: last)
            }
            .sorted { $0.next.scheduledAt < $1.next.scheduledAt }
    }

    /// The first dose of `medicine` not taken yet, from `start` on.
    private func nextDose(of medicine: Medicine, from start: Date) -> ScheduledDose? {
        for offset in 0...60 {
            let day = start.adding(days: offset)
            guard medicine.isScheduled(on: day) else { continue }
            if let dose = doses(on: day, for: medicine.id).first(where: { !$0.isTaken }) { return dose }
        }
        return nil
    }
}

/// Top of Today for people on a weekly (or similar) medicine. On dose day,
/// a purple card with one button to log it; on the days between, a ring
/// counting down to the next one.
struct TreatmentCards: View {
    @Environment(MedicineStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let now: Date

    var body: some View {
        let plans = store.treatmentPlans(now: now)
        let due = plans.filter { $0.isDueToday(now: now) }
        let shown = due.isEmpty ? Array(plans.prefix(1)) : due
        if !shown.isEmpty {
            VStack(spacing: 12) {
                ForEach(shown) { plan in
                    if plan.isDueToday(now: now) {
                        DoseDayCard(plan: plan)
                            .transition(cardTransition)
                    } else {
                        NextDoseCard(plan: plan, now: now)
                            .transition(cardTransition)
                    }
                }
            }
            .animation(.snappy, value: shown.map(\.next.id))
        }
    }

    private var cardTransition: AnyTransition {
        reduceMotion ? .opacity : .scale(scale: 0.96).combined(with: .opacity)
    }
}

// MARK: - Dose day

private struct DoseDayCard: View {
    @Environment(MedicineStore.self) private var store
    @Environment(AppRouter.self) private var router
    let plan: TreatmentPlan

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button { router.push(.medicine(plan.medicine.id)) } label: { summary }
                .buttonStyle(.plain)

            Button("Log dose", action: log)
                .buttonStyle(OnAccentButtonStyle())
        }
        .padding(16)
        .background(
            LinearGradient(colors: [AppTheme.ColorToken.accent, Color(hex: 0x4B2BB0)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: .rect(cornerRadius: AppTheme.Radius.card, style: .continuous)
        )
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: plan.medicine.type.symbol)
                    .font(.title3.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.18), in: .circle)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dose day")
                        .font(.subheadline.weight(.semibold))
                    Text(title)
                        .font(.title3.weight(.bold))
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                Text(plan.next.time.label)
                    .font(.headline)
                    .monospacedDigit()
            }
            if plan.medicine.type == .injection {
                Label("Suggested site: \(store.suggestedSite().title)", systemImage: "figure.arms.open")
                    .font(.subheadline)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// "Semaglutide 0.5 mg", with whose it is when caring for someone.
    private var title: String {
        [store.settings.reminderName(for: plan.medicine), plan.medicine.strength]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    private func log() {
        // An injection asks where it went first, like the list below.
        if plan.medicine.type == .injection {
            HapticFeedback.selection()
            router.sheet = .injectionSite(plan.next)
        } else {
            withAnimation(.snappy) { store.toggle(plan.next) }
        }
    }
}

/// White capsule for the one action on a purple card.
struct OnAccentButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(AppTheme.ColorToken.accent)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(.white, in: .capsule)
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Between doses

private struct NextDoseCard: View {
    @Environment(MedicineStore.self) private var store
    @Environment(AppRouter.self) private var router
    let plan: TreatmentPlan
    let now: Date

    var body: some View {
        VStack(spacing: 0) {
            Button { router.push(.medicine(plan.medicine.id)) } label: { summary }
                .buttonStyle(RowPressStyle())

            Button {
                HapticFeedback.selection()
                router.sheet = .sideEffectCheckIn
            } label: {
                SettingsRowLabel(symbol: "heart.text.square.fill", tint: Color(hex: 0xFF375F), title: String(localized: "Log side effects"), showsChevron: true)
            }
            .buttonStyle(RowPressStyle())
        }
        .groupedCard()
    }

    private var summary: some View {
        HStack(spacing: 16) {
            ZStack {
                ProgressRing(progress: plan.progress(now: now), lineWidth: 7)
                Text(countdown)
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .padding(12)
                    .contentTransition(.numericText())
            }
            .frame(width: 76, height: 76)

            VStack(alignment: .leading, spacing: 3) {
                Text("Next dose")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.ColorToken.secondaryText)
                Text(store.settings.reminderName(for: plan.medicine))
                    .font(.headline)
                    .foregroundStyle(AppTheme.ColorToken.primaryText)
                    .lineLimit(2)
                Text(verbatim: "\(plan.next.day.weekdayDayMonth), \(plan.next.time.label)")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.ColorToken.primaryText)
                Text(lastDose)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.ColorToken.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .contentShape(.rect)
        .rowDivider(true)
        .accessibilityElement(children: .combine)
    }

    private var countdown: String {
        let days = plan.daysToGo(now: now)
        return days == 1 ? String(localized: "1 day") : String(localized: "\(days) days")
    }

    /// "Last dose 3 days ago, Left thigh"
    private var lastDose: String {
        guard let last = plan.last, let takenAt = last.takenAt else { return String(localized: "No dose logged yet") }
        let when = String(localized: "Last dose \(takenAt.relativeDay(now: now))")
        return [when, last.site?.title].compactMap { $0 }.joined(separator: ", ")
    }
}

#Preview {
    TreatmentCards(now: .now)
        .padding()
        .environment(MedicineStore.preview())
        .environment(AppRouter())
        .background(AppTheme.ColorToken.background)
}
