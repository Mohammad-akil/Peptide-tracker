import SwiftUI

/// Exact amounts for today, the daily goals, and where the starting goals
/// come from.
struct IntakeSheet: View {
    @Environment(MedicineStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let ounces = store.settings.usesOunces

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    GroupedSection(title: String(localized: "Today")) {
                        ForEach(IntakeKind.allCases) { kind in
                            row(kind, ounces: ounces, value: Binding(
                                get: { store.intake(on: .now)[kind] },
                                set: { store.setIntake(kind, to: $0, on: .now) }
                            ), minimum: 0)
                        }
                    }

                    GroupedSection(
                        title: String(localized: "Daily goals"),
                        footer: String(localized: "Protein and fibre start at the FDA Daily Values. These are starting points, not advice. Ask your doctor what’s right for you, especially if you’ve been told to limit fluids or protein.")
                    ) {
                        ForEach(IntakeKind.allCases) { kind in
                            row(kind, ounces: ounces, value: Binding(
                                get: { store.settings.intakeGoals[kind] },
                                set: { store.settings.intakeGoals[kind] = $0 }
                            ), minimum: 1)
                        }
                    }

                    SourceLink(source: .dailyValues)
                        .padding(.horizontal, 16)

                    GroupedSection {
                        ToggleRow(title: String(localized: "Show on Today"), isOn: Binding(
                            get: { store.settings.showsIntake },
                            set: { store.settings.tracksIntake = $0 }
                        ))
                    }
                }
                .padding(.horizontal, AppTheme.Spacing.medium)
                .readableWidth()
                .padding(.vertical, 16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(AppTheme.ColorToken.background.ignoresSafeArea())
            .navigationTitle("Daily goals")
            .navigationBarTitleDisplayMode(.inline)
            .compatNavigationBarBlur()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    /// Water is stored in millilitres and edited in the user's unit.
    private func row(_ kind: IntakeKind, ounces: Bool, value: Binding<Int>, minimum: Int) -> some View {
        let inOunces = kind == .water && ounces
        let shown = Binding<Int>(
            get: { inOunces ? IntakeKind.ounces(fromMillilitres: value.wrappedValue) : value.wrappedValue },
            set: { value.wrappedValue = inOunces ? IntakeKind.millilitres(fromOunces: $0) : $0 }
        )
        let limit = inOunces ? IntakeKind.ounces(fromMillilitres: kind.limit) : kind.limit
        let step = inOunces ? 8 : kind.step(ounces: false)
        let unit = kind == .water ? (ounces ? "fl oz" : "ml") : "g"
        return ControlRow(symbol: kind.symbol, tint: kind.tint, title: "\(kind.title) (\(unit))", showsDivider: kind != IntakeKind.allCases.last) {
            CountStepper(value: shown, range: minimum...limit, step: step, accessibilityName: kind.title, isTypeable: true)
        }
    }
}

#Preview {
    IntakeSheet()
        .environment(MedicineStore.preview())
}
