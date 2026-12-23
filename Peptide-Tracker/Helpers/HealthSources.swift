import SwiftUI

/// The published sources behind the app's health information. Shown next to
/// what they support and listed in Settings → About (Guideline 1.4.1).
enum HealthSource: CaseIterable, Identifiable {
    case bmi, weightLossPace, calories, drugLabels, sideEffects, dailyValues

    var id: Self { self }

    var title: String {
        switch self {
        case .bmi: String(localized: "CDC – Adult BMI categories")
        case .weightLossPace: String(localized: "CDC – Steps for losing weight")
        case .calories: String(localized: "Mifflin MD, St Jeor ST et al. Am J Clin Nutr, 1990")
        case .drugLabels: String(localized: "DailyMed (NIH) – Medication labels")
        case .sideEffects: String(localized: "MedlinePlus (NIH) – Semaglutide injection")
        case .dailyValues: String(localized: "FDA – Daily Values")
        }
    }

    var url: URL {
        switch self {
        case .bmi: URL(string: "https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html")!
        case .weightLossPace: URL(string: "https://www.cdc.gov/healthy-weight-growth/losing-weight/index.html")!
        case .calories: URL(string: "https://pubmed.ncbi.nlm.nih.gov/2305711/")!
        case .drugLabels: URL(string: "https://dailymed.nlm.nih.gov/dailymed/")!
        case .sideEffects: URL(string: "https://medlineplus.gov/druginfo/meds/a618008.html")!
        case .dailyValues: URL(string: "https://www.fda.gov/food/nutrition-facts-label/daily-value-nutrition-and-supplement-facts-labels")!
        }
    }
}

/// A tappable citation: "Source: CDC – Adult BMI categories".
struct SourceLink: View {
    let source: HealthSource

    var body: some View {
        Link(destination: source.url) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Source: \(source.title)")
                        .font(.system(size: 14, weight: .semibold))
                    Text(verbatim: source.url.absoluteString)
                        .font(.system(size: 12))
                        .underline()
                        .lineLimit(2)
                }
            } icon: {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: 14))
            }
                .multilineTextAlignment(.leading)
                .foregroundStyle(AppTheme.ColorToken.accent)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
        }
    }
}

/// A citation with the reminder to check with a doctor, for setup screens.
struct HealthSourceNote: View {
    let source: HealthSource

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            SourceLink(source: source)
            Text("For information only, not medical advice. Check with your doctor before making medical decisions.")
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.ColorToken.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
