import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// "Export medicine list" — a one-page PDF of every medicine, its doses and
/// supply, for doctor visits. Rendered only when the share sheet asks for it.
struct MedicineListPDF: Transferable {
    let medicines: [Medicine]
    let pharmacyName: String
    let date: Date

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .pdf) { document in
            SentTransferredFile(try await document.render())
        }
        .suggestedFileName(String(localized: "Medicine list.pdf"))
    }

    @MainActor
    private func render() throws -> URL {
        try PDFRendering.render(MedicineListPage(document: self), fileName: String(localized: "Medicine list.pdf"))
    }
}

private struct MedicineListPage: View {
    let document: MedicineListPDF

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Medicines").font(.system(size: 26, weight: .bold))
                Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
            }

            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 10) {
                GridRow {
                    header(String(localized: "Medicine"))
                    header(String(localized: "Dose"))
                    header(String(localized: "Times"))
                    header(String(localized: "Left"))
                    header(String(localized: "Runs out"))
                }
                Divider().gridCellUnsizedAxes(.horizontal)
                ForEach(document.medicines) { medicine in
                    GridRow(alignment: .top) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(medicine.name).font(.system(size: 12, weight: .semibold))
                            Text([medicine.strength, medicine.typeTitle].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.system(size: 10)).foregroundStyle(.secondary)
                        }
                        cell("\(medicine.unit.format(medicine.unitsPerIntake)), \(medicine.scheduleTitle.midSentence)")
                        cell(medicine.scheduleList)
                        cell(medicine.unit.format(medicine.stock))
                        cell(medicine.runOutDate(now: document.date).weekdayDayMonth)
                    }
                    Divider().gridCellUnsizedAxes(.horizontal)
                }
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.black)
        .background(.white)
        .environment(\.colorScheme, .light)
    }

    private var subtitle: String {
        let pharmacy = document.pharmacyName.trimmingCharacters(in: .whitespaces)
        let date = document.date.formatted(.dateTime.locale(AppLanguage.formatLocale).day().month(.wide).year())
        return pharmacy.isEmpty ? String(localized: "As of \(date)") : String(localized: "As of \(date) · Pharmacy: \(pharmacy)")
    }

    private func header(_ text: String) -> some View {
        Text(text).font(.system(size: 10, weight: .semibold)).textCase(.uppercase).foregroundStyle(.secondary)
    }

    private func cell(_ text: String) -> some View {
        Text(text).font(.system(size: 12))
    }
}
