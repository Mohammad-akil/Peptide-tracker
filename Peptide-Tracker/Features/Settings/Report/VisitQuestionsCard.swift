import SwiftUI

/// "Questions for your doctor" on the report: a short checklist. Anything
/// not ticked off is printed in the PDF.
struct VisitQuestionsCard: View {
    @Environment(MedicineStore.self) private var store
    @State private var draft = ""
    @FocusState private var isTyping: Bool

    var body: some View {
        let questions = store.settings.visitQuestions
        GroupedSection(
            title: String(localized: "Questions for your doctor"),
            footer: String(localized: "Questions you haven’t ticked off are printed in the report.")
        ) {
            ForEach(questions) { question in
                row(question)
                    .transition(.opacity)
            }
            addRow
            suggestionsRow(existing: Set(questions.map(\.text)))
        }
        .animation(.snappy, value: questions)
    }

    private func row(_ question: VisitQuestion) -> some View {
        HStack(spacing: 0) {
            Button { toggle(question) } label: {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: question.isAsked ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(question.isAsked ? AppTheme.ColorToken.accent : AppTheme.ColorToken.uncheckedRing)
                        .contentTransition(.symbolEffect(.replace))
                    Text(question.text)
                        .font(.body)
                        .strikethrough(question.isAsked)
                        .foregroundStyle(question.isAsked ? AppTheme.ColorToken.secondaryText : AppTheme.ColorToken.primaryText)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 12)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(question.isAsked ? .isSelected : [])

            Button { delete(question) } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(AppTheme.ColorToken.tertiaryText)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Delete")
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .rowDivider(true, inset: 52)
    }

    private var addRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "plus.circle.fill")
                .font(.title3)
                .foregroundStyle(AppTheme.ColorToken.accent)
                .accessibilityHidden(true)
            TextField("Add a question", text: $draft)
                .font(.body)
                .submitLabel(.done)
                .focused($isTyping)
                .onSubmit(addDraft)
                // Leaving the field keeps what was typed.
                .onChange(of: isTyping) { _, typing in if !typing { addDraft() } }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
    }

    @ViewBuilder
    private func suggestionsRow(existing: Set<String>) -> some View {
        let suggestions = VisitQuestion.suggestions.filter { !existing.contains($0) }
        if !suggestions.isEmpty {
            Menu {
                ForEach(suggestions, id: \.self) { text in
                    Button(text) { add(text) }
                }
            } label: {
                Label("Suggestions", systemImage: "lightbulb")
                    .font(.body)
                    .foregroundStyle(AppTheme.ColorToken.accent)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                    .contentShape(.rect)
            }
            .overlay(alignment: .top) {
                Rectangle().fill(AppTheme.ColorToken.separator).frame(height: 0.5).padding(.leading, 16)
            }
        }
    }

    // MARK: Changes

    private func addDraft() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        draft = ""
        if !text.isEmpty { add(text) }
    }

    private func add(_ text: String) {
        HapticFeedback.selection()
        store.settings.visitQuestions.append(VisitQuestion(text: text))
    }

    private func toggle(_ question: VisitQuestion) {
        guard let index = store.settings.visitQuestions.firstIndex(where: { $0.id == question.id }) else { return }
        HapticFeedback.selection()
        store.settings.visitQuestions[index].isAsked.toggle()
    }

    private func delete(_ question: VisitQuestion) {
        store.settings.visitQuestions.removeAll { $0.id == question.id }
    }
}

#Preview {
    VisitQuestionsCard()
        .padding()
        .environment(MedicineStore.preview())
        .background(AppTheme.ColorToken.background)
}
