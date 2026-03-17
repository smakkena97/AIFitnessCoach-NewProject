import Foundation

#if canImport(HealthKit)
import HealthKit
#endif

enum HealthKitError: LocalizedError {
    case unavailable
    case authorizationFailed

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "HealthKit is unavailable on this device."
        case .authorizationFailed:
            return "HealthKit authorization failed."
        }
    }
}

@MainActor
final class HealthKitService {
    #if canImport(HealthKit)
    private let store = HKHealthStore()
    #endif

    func requestAuthorization() async throws {
        #if canImport(HealthKit)
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.unavailable
        }

        guard
            let stepType = HKObjectType.quantityType(forIdentifier: .stepCount),
            let activeEnergyType = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned),
            let heartRateType = HKObjectType.quantityType(forIdentifier: .heartRate),
            let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)
        else {
            throw HealthKitError.authorizationFailed
        }

        let readTypes: Set<HKObjectType> = [stepType, activeEnergyType, heartRateType, sleepType]
        try await store.requestAuthorization(toShare: [], read: readTypes)
        #else
        throw HealthKitError.unavailable
        #endif
    }

    func fetchTodayMetrics() async throws -> DailyMetric {
        #if canImport(HealthKit)
        let steps = try await cumulativeSum(.stepCount, unit: .count())
        let calories = try await cumulativeSum(.activeEnergyBurned, unit: .kilocalorie())
        let heartRate = try await averageQuantity(.heartRate, unit: HKUnit.count().unitDivided(by: .minute()))
        let sleepHours = try await sleepHoursToday()

        return DailyMetric(
            date: Calendar.current.startOfDay(for: .now),
            source: .healthKit,
            steps: Int(steps),
            activeCalories: calories,
            averageHeartRate: heartRate,
            sleepHours: sleepHours
        )
        #else
        throw HealthKitError.unavailable
        #endif
    }

    #if canImport(HealthKit)
    private func cumulativeSum(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit) async throws -> Double {
        guard let quantityType = HKObjectType.quantityType(forIdentifier: identifier) else { return 0 }
        let start = Calendar.current.startOfDay(for: .now)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: .now, options: .strictStartDate)

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: quantityType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, stats, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let value = stats?.sumQuantity()?.doubleValue(for: unit) ?? 0
                continuation.resume(returning: value)
            }
            store.execute(query)
        }
    }

    private func averageQuantity(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit) async throws -> Double {
        guard let quantityType = HKObjectType.quantityType(forIdentifier: identifier) else { return 0 }
        let start = Calendar.current.startOfDay(for: .now)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: .now, options: .strictStartDate)

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: quantityType, quantitySamplePredicate: predicate, options: .discreteAverage) { _, stats, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let value = stats?.averageQuantity()?.doubleValue(for: unit) ?? 0
                continuation.resume(returning: value)
            }
            store.execute(query)
        }
    }

    private func sleepHoursToday() async throws -> Double {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return 0 }
        let start = Calendar.current.startOfDay(for: .now)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: .now, options: .strictStartDate)

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(sampleType: sleepType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                let totalSeconds = (samples as? [HKCategorySample])?
                    .map { $0.endDate.timeIntervalSince($0.startDate) }
                    .reduce(0, +) ?? 0

                continuation.resume(returning: totalSeconds / 3600.0)
            }
            store.execute(query)
        }
    }
    #endif
}
