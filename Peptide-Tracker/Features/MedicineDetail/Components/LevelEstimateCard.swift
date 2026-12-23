// Debug builds only, so it isn't in the App Store app. Apple reviews health
// estimates closely (Guideline 1.4.1): have the model checked by a
// pharmacist or doctor, translate the text, then remove this `#if` and the
// one in `MedicineDetailView` to ship it.
#if DEBUG
import Charts
import SwiftUI

/// How a weekly GLP-1 rises and falls, from its label. One compartment with
/// first-order absorption: absorption is set so a dose peaks at the label's
/// time to peak, elimination from its half-life.
struct LevelModel {
    let halfLifeDays: Double
    let peakDays: Double
    let sourceTitle: String
    let source: URL

    /// Only injected semaglutide and tirzepatide, whose numbers were checked.
    init?(medicine: Medicine) {
        guard medicine.type == .injection else { return nil }
        let name = "\(medicine.name) \(medicine.brandName)".lowercased()
        if ["semaglutide", "ozempic", "wegovy"].contains(where: { name.contains($0) }) {
            // Half-life about 1 week; peak 1–3 days after a dose.
            halfLifeDays = 7
            peakDays = 2
            sourceTitle = "DailyMed (NIH) – Ozempic label, section 12.3"
            source = URL(string: "https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=adec4fd2-6858-4c99-91d4-531f5f2a2d79")!
        } else if ["tirzepatide", "mounjaro", "zepbound"].contains(where: { name.contains($0) }) {
            // Half-life about 5 days; median peak 24 hours (range 8–72).
            halfLifeDays = 5
            peakDays = 1
            sourceTitle = "Lilly – Zepbound label, section 12.3"
            source = URL(string: "https://uspl.lilly.com/zepbound/zepbound.html")!
        } else {
            return nil
        }
    }

    private var elimination: Double { log(2) / halfLifeDays }

    /// The absorption rate whose peak falls at `peakDays`, by bisection:
    /// peak time falls steadily as absorption gets faster.
    private var absorption: Double {
        let ke = elimination
        var low = ke * 1.0001, high = 200.0
        for _ in 0..<60 {
            let middle = (low + high) / 2
            let peak = log(middle / ke) / (middle - ke)
            if peak > peakDays { low = middle } else { high = middle }
        }
        return (low + high) / 2
    }

    struct Point: Identifiable {
        let date: Date
        /// Share of the highest level in the window, 0–1.
        let level: Double
        var id: Date { date }
    }

    /// Every six hours over the last `days`, from the doses taken. Relative
    /// only: past doses are assumed to be the same strength as each other.
    func points(doses: [Date], days: Int, now: Date) -> [Point] {
        let ke = elimination, ka = absorption
        let start = now.adding(days: -days)
        let raw = stride(from: 0.0, through: Double(days), by: 0.25).map { offset -> (Date, Double) in
            let date = start.addingTimeInterval(offset * 86_400)
            let level = doses.reduce(0.0) { sum, dose in
                let t = date.timeIntervalSince(dose) / 86_400
                return t <= 0 ? sum : sum + ka / (ka - ke) * (exp(-ke * t) - exp(-ka * t))
            }
            return (date, level)
        }
        let top = raw.map(\.1).max() ?? 0
        guard top > 0 else { return [] }
        return raw.map { Point(date: $0.0, level: $0.1 / top) }
    }
}

struct LevelEstimateCard: View {
    @Environment(MedicineStore.self) private var store
    let medicine: Medicine
    let now: Date

    var body: some View {
        if let model = LevelModel(medicine: medicine) {
            let doses = store.doseLogs.filter { $0.medicineID == medicine.id }.compactMap(\.takenAt)
            let points = model.points(doses: doses, days: 28, now: now)
            if !points.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: "Estimated level").font(.headline)
                        Text(verbatim: "Last 28 days, compared with your highest point")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.ColorToken.secondaryText)
                    }
                    chart(points)
                    Text(verbatim: "An estimate, not a measurement. It uses the average half-life (about \(Int(model.halfLifeDays)) days) and time to peak from the label and the doses you ticked off, and assumes every dose was the same strength. Your real level can differ. Don’t use it to decide when or how much to take. Ask your doctor or pharmacist.")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.ColorToken.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    Link(destination: model.source) {
                        Label { Text(verbatim: "Source: \(model.sourceTitle)") } icon: { Image(systemName: "book.closed.fill") }
                            .font(.footnote.weight(.semibold))
                            .frame(minHeight: 44)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .groupedCard()
            }
        }
    }

    private func chart(_ points: [LevelModel.Point]) -> some View {
        Chart(points) { point in
            AreaMark(x: .value("Date", point.date), y: .value("Level", point.level))
                .foregroundStyle(LinearGradient(colors: [AppTheme.ColorToken.accent.opacity(0.22), AppTheme.ColorToken.accent.opacity(0.02)], startPoint: .top, endPoint: .bottom))
            LineMark(x: .value("Date", point.date), y: .value("Level", point.level))
                .foregroundStyle(AppTheme.ColorToken.accent)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        .chartYScale(domain: 0...1.05)
        // No numbers up the side: it isn't a blood level.
        .chartYAxis(.hidden)
        .frame(height: 160)
        .accessibilityLabel(Text(verbatim: "Estimated level over the last 28 days"))
    }
}
#endif
