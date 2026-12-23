import SwiftUI

/// Settings → Health → Apple Health: one switch, with what is read and
/// saved said plainly before iOS asks.
struct AppleHealthSection: View {
    @Environment(MedicineStore.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var health = HealthSync.shared
    @State private var isWorking = false

    var body: some View {
        if HealthSync.isAvailable {
            GroupedSection(
                title: "Apple Health",
                footer: String(localized: "Reads your weight and steps, and saves the weights you log here. It stays on your iPhone and is never used for ads. Change what’s shared anytime in the Health app, under Sharing.")
            ) {
                HStack(spacing: 14) {
                    AppleHealthIcon(size: 30)
                    Text("Sync with Apple Health")
                        .font(.system(size: 17))
                        .foregroundStyle(AppTheme.ColorToken.primaryText)
                        .lineLimit(2)
                    Spacer(minLength: 8)
                    Toggle("Sync with Apple Health", isOn: Binding(get: { store.settings.healthSync }, set: set))
                        .labelsHidden()
                        .tint(AppTheme.ColorToken.accent)
                        .disabled(isWorking)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .rowDivider(showsSteps, inset: 60)
                if showsSteps, let steps = health.stepsToday {
                    SettingsRowLabel(symbol: "figure.walk", tint: Color(hex: 0x30D158), title: String(localized: "Steps today"), value: steps.formatted(.number.locale(AppLanguage.formatLocale)))
                }
            }
            .task { await health.refresh(store: store) }
        }
    }

    private var showsSteps: Bool { store.settings.healthSync && health.stepsToday != nil }

    private func set(_ isOn: Bool) {
        guard isOn else {
            withAnimation(.snappy) { health.turnOff(store: store) }
            return
        }
        isWorking = true
        Task {
            let worked = await health.turnOn(store: store)
            isWorking = false
            if !worked { router.show(.error(String(localized: "Couldn’t connect to Apple Health"))) }
        }
    }
}
