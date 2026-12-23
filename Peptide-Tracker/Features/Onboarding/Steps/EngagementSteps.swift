import SwiftUI

// MARK: - Challenges

/// What makes a GLP-1 routine hard to keep up with. Picked on one screen,
/// swiped on the next and answered on the third. Only used inside setup to
/// tailor those screens; none of it is stored or sent anywhere.
enum OnboardingChallenge: String, CaseIterable, Hashable {
    case forgetting, supply, sideEffects, sites, remembering, progress

    var title: String {
        switch self {
        case .forgetting: String(localized: "Remembering to take my dose")
        case .supply: String(localized: "Running out before a refill")
        case .sideEffects: String(localized: "Keeping track of side effects")
        case .sites: String(localized: "Rotating injection sites")
        case .remembering: String(localized: "Remembering what and when I last took")
        case .progress: String(localized: "Seeing whether it’s working")
        }
    }

    /// The first-person line shown on a swipe card.
    var statement: String {
        switch self {
        case .forgetting: String(localized: "I sometimes forget if I’ve taken my dose.")
        case .supply: String(localized: "I only notice I’m low on medication at the last minute.")
        case .sideEffects: String(localized: "I can’t tell what’s causing how I feel.")
        case .sites: String(localized: "I can’t remember where I injected last time.")
        case .remembering: String(localized: "I lose track of my dose history between appointments.")
        case .progress: String(localized: "I’d like to see my progress in one place.")
        }
    }

    var symbol: String {
        switch self {
        case .forgetting: "bell.badge.fill"
        case .supply: "shippingbox.fill"
        case .sideEffects: "heart.text.square.fill"
        case .sites: "figure.arms.open"
        case .remembering: "clock.arrow.circlepath"
        case .progress: "chart.line.uptrend.xyaxis"
        }
    }

    var tint: Color {
        switch self {
        case .forgetting: Color(hex: 0xFF9F0A)
        case .supply: Color(hex: 0x6B45D9)
        case .sideEffects: Color(hex: 0xFF3B30)
        case .sites: Color(hex: 0x0A84FF)
        case .remembering: Color(hex: 0x5E5CE6)
        case .progress: Color(hex: 0x30B07A)
        }
    }

    /// How Doseday helps, in plain words and without promising an outcome.
    var help: String {
        switch self {
        case .forgetting: String(localized: "A reminder at dose time, and one tap to log it.")
        case .supply: String(localized: "Tracks what’s left and nudges you before you run out.")
        case .sideEffects: String(localized: "Log how you feel and look back for patterns.")
        case .sites: String(localized: "Suggests the next site so you can rotate with ease.")
        case .remembering: String(localized: "Every dose is in your history, ready to show your care team.")
        case .progress: String(localized: "Weight, daily goals and private progress photos in one place.")
        }
    }

    /// Challenges that make sense for these answers (no sites for pills).
    static func offered(for answers: OnboardingAnswers) -> [OnboardingChallenge] {
        allCases.filter { $0 != .sites || answers.route != .pill }
    }
}

struct ChallengesQuestion: View {
    @Binding var answers: OnboardingAnswers

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            OnboardingHeader(
                title: String(localized: "What’s hardest about staying on top of your routine?"),
                reason: String(localized: "Choose all that apply. We’ll show you where Doseday can help.")
            )
            VStack(spacing: 10) {
                ForEach(Array(OnboardingChallenge.offered(for: answers).enumerated()), id: \.element) { index, option in
                    let isSelected = answers.challenges.contains(option)
                    OnboardingMultiChoice(
                        symbol: option.symbol,
                        title: option.title,
                        isSelected: isSelected,
                        action: {
                            if isSelected { answers.challenges.remove(option) } else { answers.challenges.insert(option) }
                        }
                    ) { EmptyView() }
                    .stagger(index)
                }
            }
        }
    }
}

// MARK: - Swipe cards

/// "Does this sound like you?" One card at a time, swiped or tapped
/// (the buttons keep it usable with VoiceOver and Switch Control).
struct StatementsStep: View {
    @Binding var answers: OnboardingAnswers
    @State private var index = 0
    @State private var drag: CGSize = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var cards: [OnboardingChallenge] { OnboardingChallenge.offered(for: answers) }
    private var current: OnboardingChallenge? { cards.indices.contains(index) ? cards[index] : nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            OnboardingHeader(
                title: String(localized: "Does this sound like you?"),
                reason: String(localized: "Swipe right for yes, left for no.")
            )
            ZStack {
                if let current {
                    card(current)
                        .offset(x: drag.width, y: drag.height * 0.2)
                        .rotationEffect(.degrees(Double(drag.width) / 22))
                        .gesture(
                            DragGesture()
                                .onChanged { drag = $0.translation }
                                .onEnded { value in
                                    if abs(value.translation.width) > 110 {
                                        decide(agree: value.translation.width > 0, card: current)
                                    } else {
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { drag = .zero }
                                    }
                                }
                        )
                        .id(current)
                        .transition(.opacity)
                } else {
                    finished
                }
            }
            .frame(maxWidth: .infinity, minHeight: 260)

            if let current {
                HStack(spacing: 28) {
                    answerButton(symbol: "xmark", tint: Color(hex: 0xFF3B30), label: String(localized: "Not me")) {
                        decide(agree: false, card: current)
                    }
                    answerButton(symbol: "checkmark", tint: Color(hex: 0x30B07A), label: String(localized: "Sounds like me")) {
                        decide(agree: true, card: current)
                    }
                }
                .frame(maxWidth: .infinity)
                Text("\(index + 1) of \(cards.count)")
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.ColorToken.secondaryText)
                    .frame(maxWidth: .infinity)
            }
        }
        .onAppear { index = min(index, cards.count) }
    }

    private func card(_ challenge: OnboardingChallenge) -> some View {
        VStack(spacing: 18) {
            Image(systemName: challenge.symbol)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(challenge.tint, in: .rect(cornerRadius: 20, style: .continuous))
            Text(challenge.statement)
                .font(.system(size: 22, weight: .bold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 240)
        .background(AppTheme.ColorToken.cardBackground, in: .rect(cornerRadius: 28, style: .continuous))
        .overlay(alignment: .top) {
            if abs(drag.width) > 30 {
                Text(drag.width > 0 ? "Yes" : "No")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(drag.width > 0 ? Color(hex: 0x30B07A) : Color(hex: 0xFF3B30))
                    .padding(.top, 14)
            }
        }
        .shadow(color: .black.opacity(0.06), radius: 14, y: 6)
        .accessibilityElement(children: .combine)
    }

    private func answerButton(symbol: String, tint: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 64, height: 64)
                .background(AppTheme.ColorToken.cardBackground, in: .circle)
                .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var finished: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(AppTheme.ColorToken.accent)
            Text("Thanks, that helps.")
                .font(.system(size: 20, weight: .bold))
            Text("Let’s see how Doseday can help.")
                .font(.system(size: 16))
                .foregroundStyle(AppTheme.ColorToken.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }

    private func decide(agree: Bool, card: OnboardingChallenge) {
        HapticFeedback.selection()
        if agree { answers.agreed.insert(card) } else { answers.agreed.remove(card) }
        let exit: CGFloat = agree ? 500 : -500
        if reduceMotion {
            drag = .zero
            index += 1
        } else {
            withAnimation(.easeIn(duration: 0.18)) { drag = CGSize(width: exit, height: 0) }
            Task {
                try? await Task.sleep(for: .milliseconds(180))
                drag = .zero
                withAnimation(.snappy) { index += 1 }
            }
        }
    }
}

// MARK: - Personalised solution

/// Their own answers, mirrored back with how Doseday helps each one.
/// No statistics: it says what the app does, not what it will achieve.
struct SolutionStep: View {
    let answers: OnboardingAnswers

    private var challenges: [OnboardingChallenge] {
        let offered = OnboardingChallenge.offered(for: answers)
        let chosen = offered.filter { answers.agreed.contains($0) || answers.challenges.contains($0) }
        return Array((chosen.isEmpty ? [.forgetting, .supply, .progress] : chosen).prefix(4))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            OnboardingHeader(
                eyebrow: String(localized: "Built around you"),
                title: String(localized: "Here’s how Doseday helps."),
                reason: String(localized: "Based on what you told us.")
            )
            VStack(spacing: 10) {
                ForEach(Array(challenges.enumerated()), id: \.element) { index, challenge in
                    row(challenge).stagger(index)
                }
            }
        }
    }

    private func row(_ challenge: OnboardingChallenge) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: challenge.symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(challenge.tint, in: .rect(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(challenge.title)
                    .font(.system(size: 16, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(challenge.help)
                    .font(.system(size: 15))
                    .foregroundStyle(AppTheme.ColorToken.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(AppTheme.ColorToken.cardBackground, in: .rect(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Reminder priming

/// Explains reminders before iOS asks. The buttons live in the flow's
/// bottom bar ("Turn on reminders" asks the system; "Not now" doesn't).
struct RemindersPrimingStep: View {
    let answers: OnboardingAnswers

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            OnboardingHeader(
                eyebrow: String(localized: "One more thing"),
                title: String(localized: "Want a nudge when it’s time?"),
                reason: String(localized: "Doseday can remind you at dose time, and before you run low. You can change this any time in Settings.")
            )
            preview.stagger(1)
            OnboardingNote(
                icon: .bell,
                text: Text("Reminders stay on your iPhone. Nothing about your doses is sent to us.")
            ).stagger(2)
        }
    }

    /// A mock of the notification they'd get.
    private var preview: some View {
        HStack(spacing: 12) {
            Image(systemName: "pills.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(AppTheme.ColorToken.accent, in: .rect(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("Time for \(answers.medicationLabel == String(localized: "Not set") ? String(localized: "your dose") : answers.medicationLabel)")
                    .font(.system(size: 15, weight: .semibold))
                Text("Tap to log it in Doseday.")
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.ColorToken.secondaryText)
            }
            Spacer(minLength: 0)
            Text("now")
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.ColorToken.secondaryText)
        }
        .padding(14)
        .background(AppTheme.ColorToken.cardBackground, in: .rect(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - First-dose demo

/// A tiny working version of the main thing Doseday does: log a dose.
/// It's a demo; nothing is saved.
struct FirstDoseDemoStep: View {
    let answers: OnboardingAnswers
    @State private var isTaken = false

    private var name: String {
        answers.medicationLabel == String(localized: "Not set") ? String(localized: "Your dose") : answers.medicationLabel
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            OnboardingHeader(
                eyebrow: String(localized: "Try it"),
                title: isTaken ? String(localized: "That’s all it takes.") : String(localized: "Log your first dose."),
                reason: isTaken
                    ? String(localized: "One tap, and it’s in your history. Your reminders and supply update too.")
                    : String(localized: "This is a practice run. Tap “Log dose”.")
            )
            doseCard.stagger(1)
            if isTaken {
                OnboardingNote(
                    icon: .check,
                    text: Text("Logged. Next dose and supply are updated automatically.")
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: isTaken)
    }

    /// The same purple card Today shows on dose day.
    @ViewBuilder
    private var doseCard: some View {
        if isTaken {
            HStack(spacing: 14) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(Urgency.healthy.tint)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(name)
                        .font(.headline)
                    Text("Taken just now")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ColorToken.secondaryText)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .groupedCard(radius: AppTheme.Radius.card)
            .accessibilityElement(children: .combine)
            .transition(.opacity)
        } else {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    Image(systemName: answers.route == .pill ? "pill.fill" : "syringe.fill")
                        .font(.title3.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.18), in: .circle)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Dose day")
                            .font(.subheadline.weight(.semibold))
                        Text(name)
                            .font(.title3.weight(.bold))
                    }
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.white)
                Button("Log dose") {
                    HapticFeedback.notification(.success)
                    isTaken = true
                }
                .buttonStyle(OnAccentButtonStyle())
            }
            .padding(16)
            .background(
                LinearGradient(colors: [AppTheme.ColorToken.accent, Color(hex: 0x4B2BB0)], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: .rect(cornerRadius: AppTheme.Radius.card, style: .continuous)
            )
            .transition(.opacity)
        }
    }
}
