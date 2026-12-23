import SwiftUI

/// Today's water, protein and fibre as three rings. Tapping one adds a
/// glass or a few grams; the title opens exact amounts and goals.
struct IntakeCard: View {
    @Environment(MedicineStore.self) private var store
    let now: Date
    @State private var showsSheet = false
    @State private var health = HealthSync.shared

    var body: some View {
        VStack(spacing: 16) {
            Button {
                HapticFeedback.selection()
                showsSheet = true
            } label: {
                HStack {
                    Text("Daily goals")
                        .font(.headline)
                        .foregroundStyle(AppTheme.ColorToken.primaryText)
                    Spacer(minLength: 8)
                    Chevron()
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)

            HStack(alignment: .top, spacing: 8) {
                ForEach(IntakeKind.allCases) { IntakeRing(kind: $0, now: now) }
            }

            if store.settings.healthSync, let steps = health.stepsToday {
                HStack(spacing: 8) {
                    Image(systemName: "figure.walk")
                        .foregroundStyle(AppTheme.ColorToken.accent)
                        .accessibilityHidden(true)
                    Text("Steps today")
                    Spacer(minLength: 8)
                    Text(steps.formatted(.number.locale(AppLanguage.formatLocale)))
                        .fontWeight(.semibold)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(steps)))
                    // Says where the number comes from.
                    Text(verbatim: "Apple Health")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.ColorToken.secondaryText)
                }
                .font(.subheadline)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(16)
        .groupedCard()
        .sheet(isPresented: $showsSheet) { IntakeSheet() }
    }
}

private struct IntakeRing: View {
    @Environment(MedicineStore.self) private var store
    let kind: IntakeKind
    let now: Date

    private var ounces: Bool { store.settings.usesOunces }

    var body: some View {
        let amount = store.intake(on: now)[kind]
        let goal = store.settings.intakeGoals[kind]
        let step = kind.step(ounces: ounces)
        let isMet = amount >= goal

        Button {
            withAnimation(.snappy) { store.addIntake(kind, step, on: now) }
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    ProgressRing(progress: Double(amount) / Double(max(goal, 1)), lineWidth: 7, tint: kind.tint)
                    Image(systemName: isMet ? "checkmark" : kind.symbol)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(kind.tint)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: 68, height: 68)

                VStack(spacing: 2) {
                    Text(kind.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.ColorToken.primaryText)
                    Text(kind.format(amount, ounces: ounces))
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.ColorToken.secondaryText)
                        .contentTransition(.numericText(value: Double(amount)))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)

                Text(verbatim: "+ \(kind.format(step, ounces: ounces))")
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(AppTheme.ColorToken.accent)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 30)
                    .background(AppTheme.ColorToken.accentSoft, in: .capsule)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .sensoryFeedback(trigger: isMet) { _, met in met ? .success : nil }
        .contextMenu {
            Button {
                withAnimation(.snappy) { store.addIntake(kind, -step, on: now) }
            } label: {
                Label("Remove \(kind.format(step, ounces: ounces))", systemImage: "minus.circle")
            }
            .disabled(amount == 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind.title)
        .accessibilityValue(Text(verbatim: "\(kind.format(amount, ounces: ounces)) / \(kind.format(goal, ounces: ounces))"))
        .accessibilityHint("Adds \(kind.format(step, ounces: ounces))")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { withAnimation(.snappy) { store.addIntake(kind, step, on: now) } }
    }
}
