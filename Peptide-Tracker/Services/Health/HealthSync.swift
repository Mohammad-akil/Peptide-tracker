import Foundation
import HealthKit
import Observation

/// Apple Health, only once the user turns it on: reads weight and today's
/// steps, and saves the weigh-ins typed into the app. Nothing read here
/// leaves the device, and steps are shown but never stored.
@MainActor
@Observable
final class HealthSync {
    static let shared = HealthSync()

    /// False on devices without the Health app.
    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    /// Nil until read, or when there's nothing to show (or no permission:
    /// iOS doesn't say which).
    private(set) var stepsToday: Int?

    @ObservationIgnored private let health = HKHealthStore()
    @ObservationIgnored private let weightType = HKQuantityType(.bodyMass)
    @ObservationIgnored private let stepType = HKQuantityType(.stepCount)
    @ObservationIgnored private let kilogram = HKUnit.gramUnit(with: .kilo)

    private init() {}

    // MARK: Turning it on and off

    /// Shows Apple's permission sheet, then syncs. Returns whether it's on.
    /// Whatever they allow or refuse there, the rest of the app still works.
    func turnOn(store: MedicineStore) async -> Bool {
        guard Self.isAvailable else { return false }
        do {
            try await health.requestAuthorization(toShare: [weightType], read: [weightType, stepType])
        } catch {
            print("[Health] permission failed: \(error)")
            return false
        }
        store.settings.healthSync = true
        await refresh(store: store)
        return true
    }

    func turnOff(store: MedicineStore) {
        store.settings.healthSync = false
        stepsToday = nil
    }

    /// Reads what's new. Runs when the app comes to the foreground.
    func refresh(store: MedicineStore) async {
        guard Self.isAvailable, store.settings.healthSync else { return }
        await importWeights(into: store)
        stepsToday = await readStepsToday()
    }

    // MARK: Reading

    /// Weigh-ins from other apps and scales since the last one imported.
    /// A day already logged in the app keeps the app's number.
    private func importWeights(into store: MedicineStore) async {
        let since = store.settings.healthImportedThrough ?? Date.now.adding(days: -365)
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForSamples(withStart: since, end: nil, options: .strictStartDate),
            // Not the ones this app saved.
            NSCompoundPredicate(notPredicateWithSubpredicate: HKQuery.predicateForObjects(from: HKSource.default())),
        ])
        let query = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: weightType, predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        guard let samples = try? await query.result(for: health), let newest = samples.last else { return }
        var latestPerDay: [Date: Double] = [:]
        for sample in samples {
            latestPerDay[sample.startDate.startOfDay] = sample.quantity.doubleValue(for: kilogram)
        }
        store.importWeights(latestPerDay)
        store.settings.healthImportedThrough = newest.startDate.addingTimeInterval(1)
    }

    private func readStepsToday() async -> Int? {
        let today = HKQuery.predicateForSamples(withStart: Date.now.startOfDay, end: nil, options: .strictStartDate)
        let query = HKStatisticsQueryDescriptor(
            predicate: .quantitySample(type: stepType, predicate: today),
            options: .cumulativeSum
        )
        guard let sum = try? await query.result(for: health)?.sumQuantity() else { return nil }
        return Int(sum.doubleValue(for: .count()))
    }

    // MARK: Writing

    /// Saves a weigh-in the user typed, replacing the one this app saved
    /// for that day. A past day has no time, so it goes in at noon.
    func saveWeight(kilograms: Double, on day: Date) {
        guard Self.isAvailable, health.authorizationStatus(for: weightType) == .sharingAuthorized else { return }
        let date = Calendar.current.isDateInToday(day) ? Date.now : TimeOfDay(hour: 12, minute: 0).on(day)
        let sample = HKQuantitySample(
            type: weightType,
            quantity: HKQuantity(unit: kilogram, doubleValue: kilograms),
            start: date,
            end: date,
            metadata: [HKMetadataKeyWasUserEntered: true]
        )
        Task {
            await removeSavedWeight(on: day)
            do { try await health.save(sample) } catch { print("[Health] save failed: \(error)") }
        }
    }

    /// Removes the weigh-in this app saved for `day`; never another app's.
    func deleteWeight(on day: Date) {
        guard Self.isAvailable, health.authorizationStatus(for: weightType) == .sharingAuthorized else { return }
        Task { await removeSavedWeight(on: day) }
    }

    private func removeSavedWeight(on day: Date) async {
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForSamples(withStart: day.startOfDay, end: day.startOfDay.adding(days: 1), options: .strictStartDate),
            HKQuery.predicateForObjects(from: HKSource.default()),
        ])
        // Throws when there's nothing to delete, which is fine.
        _ = try? await health.deleteObjects(of: weightType, predicate: predicate)
    }
}
