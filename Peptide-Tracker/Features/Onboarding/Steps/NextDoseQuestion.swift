import SwiftUI

/// When the next dose is and how many are left: the last two things needed
/// to add their medicine, so Today is ready when setup ends.
struct NextDoseQuestion: View {
    @Binding var answers: OnboardingAnswers

    private var isDaily: Bool { answers.intervalDays == 1 }

    var body: some View {
        let components: DatePickerComponents = isDaily ? .hourAndMinute : [.date, .hourAndMinute]

        VStack(alignment: .leading, spacing: 22) {
            OnboardingHeader(
                title: String(localized: "When is your next dose?"),
                reason: String(localized: "We’ll add \(answers.medicationLabel) for you and count down to it.")
            )

            GroupedSection {
                Group {
                    if isDaily {
                        DatePicker("Next dose", selection: $answers.nextDose, displayedComponents: components)
                    } else {
                        DatePicker("Next dose", selection: $answers.nextDose, in: Date.now.startOfDay..., displayedComponents: components)
                    }
                }
                .font(.body)
                .tint(AppTheme.ColorToken.accent)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(minHeight: 52)
            }
            .stagger(0)

            GroupedSection(footer: String(localized: "Count what’s left in your pens, vials or pack. You can change this anytime.")) {
                HStack(spacing: 12) {
                    Text("Doses you have")
                        .font(.body)
                    Spacer(minLength: 8)
                    CountStepper(
                        value: Binding(get: { answers.dosesLeft }, set: { answers.dosesOnHand = $0 }),
                        range: 0...365,
                        accessibilityName: String(localized: "Doses you have"),
                        isTypeable: true
                    )
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 60)
            }
            .stagger(1)
        }
    }
}
