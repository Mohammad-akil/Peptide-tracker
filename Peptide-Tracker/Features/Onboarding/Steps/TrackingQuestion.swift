import SwiftUI

/// Optional extras: daily goals and Apple Health. Picking Apple Health only
/// shows Apple's own permission sheet after Continue; saying no there, or
/// skipping this, leaves everything else working.
struct TrackingQuestion: View {
    @Binding var answers: OnboardingAnswers

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            OnboardingHeader(
                title: String(localized: "What else would you like to track?"),
                reason: String(localized: "Choose any. You can change this later in Settings.")
            )
            VStack(spacing: 10) {
                OnboardingMultiChoice(
                    symbol: "drop.fill",
                    title: String(localized: "Water, protein and fibre"),
                    subtitle: String(localized: "Set simple daily goals and tap to log"),
                    isSelected: answers.wantsDailyGoals,
                    action: { answers.wantsDailyGoals.toggle() }
                ) { EmptyView() }
                .stagger(0)
                if HealthSync.isAvailable {
                    OnboardingMultiChoice(
                        symbol: "heart.fill",
                        showsAppleHealthIcon: true,
                        title: "Apple Health",
                        subtitle: String(localized: "Reads your weight and steps, and saves weights you log. iOS asks you first."),
                        isSelected: answers.wantsHealthSync,
                        action: { answers.wantsHealthSync.toggle() }
                    ) { EmptyView() }
                    .stagger(1)
                }
            }
            OnboardingNote(
                icon: .check,
                text: Text("Your data stays private")
            )
            .stagger(2)
        }
    }
}
