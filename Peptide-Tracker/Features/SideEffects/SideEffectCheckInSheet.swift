import SwiftUI

/// Every common side effect on one screen, each from None to Severe, saved
/// together for today. Opening it again the same day shows what was picked.
struct SideEffectCheckInSheet: View {
    @Environment(MedicineStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var picks: [SideEffectEntry.Kind: SideEffectEntry.Severity] = [:]
    @State private var saved: [SideEffectEntry.Kind: SideEffectEntry.Severity] = [:]
    @State private var hasLoaded = false

    /// Site reactions and Other need more detail, so they stay in the editor.
    static let kinds: [SideEffectEntry.Kind] = [
        .nausea, .constipation, .heartburn, .diarrhea, .fatigue, .foodNoise, .appetite, .headache, .dizziness, .sleep,
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Pick how strong each one is today. Leave the rest on None.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ColorToken.secondaryText)
                        .padding(.horizontal, 16)

                    if picks.values.contains(.severe) {
                        Label("Severe, lasting or worrying side effects? Contact your doctor or pharmacist. In an emergency, call your local emergency number.", systemImage: "stethoscope")
                            .font(.subheadline)
                            .foregroundStyle(Urgency.critical.ink)
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Urgency.critical.wash, in: .rect(cornerRadius: AppTheme.Radius.tile, style: .continuous))
                            .transition(.opacity)
                    }

                    GroupedSection {
                        ForEach(Self.kinds) { kind in
                            row(kind, showsDivider: kind != Self.kinds.last)
                        }
                    }
                }
                .padding(.horizontal, AppTheme.Spacing.medium)
                .readableWidth()
                .padding(.vertical, 16)
                .animation(.snappy, value: picks)
            }
            .background(AppTheme.ColorToken.background.ignoresSafeArea())
            .navigationTitle("How are you feeling?")
            .navigationBarTitleDisplayMode(.inline)
            .compatNavigationBarBlur()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(picks == saved)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: picks) { _, _ in hasLoaded }
        .onAppear(perform: load)
    }

    private func row(_ kind: SideEffectEntry.Kind, showsDivider: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                SettingsTile(symbol: kind.symbol, tint: kind.tint)
                Text(kind.title)
                    .font(.body)
                    .foregroundStyle(AppTheme.ColorToken.primaryText)
            }
            .accessibilityHidden(true)
            Picker(kind.title, selection: binding(for: kind)) {
                Text("None").tag(SideEffectEntry.Severity?.none)
                ForEach(SideEffectEntry.Severity.allCases) { severity in
                    Text(severity.title).tag(SideEffectEntry.Severity?.some(severity))
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .rowDivider(showsDivider)
    }

    private func binding(for kind: SideEffectEntry.Kind) -> Binding<SideEffectEntry.Severity?> {
        Binding(get: { picks[kind] }, set: { picks[kind] = $0 })
    }

    private func load() {
        guard !hasLoaded else { return }
        saved = store.sideEffectCheckIn(kinds: Self.kinds)
        picks = saved
        // After this pass, so filling in earlier picks doesn't buzz.
        Task { hasLoaded = true }
    }

    private func save() {
        store.saveSideEffectCheckIn(picks, kinds: Self.kinds)
        dismiss()
        router.show(.success(String(localized: "Side effects saved")))
    }
}

#Preview {
    SideEffectCheckInSheet()
        .environment(MedicineStore.preview())
        .environment(AppRouter())
}
