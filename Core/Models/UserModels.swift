import Foundation
import SwiftData

enum GoalType: String, CaseIterable, Codable, Identifiable {
    case fatLoss = "Fat Loss"
    case muscleGain = "Muscle Gain"
    case recomposition = "Recomposition"

    var id: String { rawValue }
}

enum ActivityLevel: String, CaseIterable, Codable, Identifiable {
    case low = "Low"
    case moderate = "Moderate"
    case high = "High"

    var id: String { rawValue }
}

enum ConstraintType: String, CaseIterable, Codable, Identifiable {
    case allergy = "Allergy"
    case religious = "Religious"
    case preference = "Preference"

    var id: String { rawValue }
}

enum DeviceProvider: String, CaseIterable, Codable, Identifiable {
    case healthKit = "HealthKit"
    case fitbit = "Fitbit"
    case manual = "Manual"

    var id: String { rawValue }
}

@Model
final class UserProfile {
    var createdAt: Date
    var name: String
    var goalRawValue: String
    var age: Int
    var heightCm: Double
    var weightKg: Double
    var activityLevelRawValue: String

    var dailyCalories: Int
    var proteinGrams: Int
    var carbsGrams: Int
    var fatGrams: Int

    var weightCheckFrequencyDays: Int

    init(
        name: String,
        goal: GoalType,
        age: Int,
        heightCm: Double,
        weightKg: Double,
        activityLevel: ActivityLevel,
        dailyCalories: Int,
        proteinGrams: Int,
        carbsGrams: Int,
        fatGrams: Int,
        weightCheckFrequencyDays: Int
    ) {
        self.createdAt = .now
        self.name = name
        self.goalRawValue = goal.rawValue
        self.age = age
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.activityLevelRawValue = activityLevel.rawValue
        self.dailyCalories = dailyCalories
        self.proteinGrams = proteinGrams
        self.carbsGrams = carbsGrams
        self.fatGrams = fatGrams
        self.weightCheckFrequencyDays = weightCheckFrequencyDays
    }

    var goal: GoalType {
        GoalType(rawValue: goalRawValue) ?? .recomposition
    }

    var activityLevel: ActivityLevel {
        ActivityLevel(rawValue: activityLevelRawValue) ?? .moderate
    }
}

@Model
final class UserConstraint {
    var typeRawValue: String
    var title: String
    var details: String
    var weekdaysCSV: String
    var isHardConstraint: Bool
    var createdAt: Date

    init(
        type: ConstraintType,
        title: String,
        details: String,
        weekdays: [Weekday],
        isHardConstraint: Bool
    ) {
        self.typeRawValue = type.rawValue
        self.title = title
        self.details = details
        self.weekdaysCSV = weekdays.map(\.rawValue).joined(separator: ",")
        self.isHardConstraint = isHardConstraint
        self.createdAt = .now
    }

    var type: ConstraintType {
        ConstraintType(rawValue: typeRawValue) ?? .preference
    }

    var weekdays: [Weekday] {
        weekdaysCSV
            .split(separator: ",")
            .compactMap { Weekday(rawValue: String($0)) }
    }
}

@Model
final class WeightEntry {
    var date: Date
    var weightKg: Double
    var source: String

    init(date: Date, weightKg: Double, source: String) {
        self.date = date
        self.weightKg = weightKg
        self.source = source
    }
}

@Model
final class CheckInSchedule {
    var nextDueDate: Date
    var frequencyDays: Int

    init(nextDueDate: Date, frequencyDays: Int) {
        self.nextDueDate = nextDueDate
        self.frequencyDays = frequencyDays
    }
}

@Model
final class WorkoutCompletion {
    var date: Date
    var weekdayRawValue: String
    var exerciseName: String
    var isCompleted: Bool

    init(date: Date, weekday: Weekday, exerciseName: String, isCompleted: Bool) {
        self.date = date
        self.weekdayRawValue = weekday.rawValue
        self.exerciseName = exerciseName
        self.isCompleted = isCompleted
    }

    var weekday: Weekday {
        Weekday(rawValue: weekdayRawValue) ?? .monday
    }
}

@Model
final class DeviceConnection {
    var providerRawValue: String
    var isConnected: Bool
    var lastSyncAt: Date?

    init(provider: DeviceProvider, isConnected: Bool, lastSyncAt: Date? = nil) {
        self.providerRawValue = provider.rawValue
        self.isConnected = isConnected
        self.lastSyncAt = lastSyncAt
    }

    var provider: DeviceProvider {
        DeviceProvider(rawValue: providerRawValue) ?? .manual
    }
}

@Model
final class DailyMetric {
    var date: Date
    var sourceRawValue: String
    var steps: Int
    var activeCalories: Double
    var averageHeartRate: Double
    var sleepHours: Double

    init(
        date: Date,
        source: DeviceProvider,
        steps: Int,
        activeCalories: Double,
        averageHeartRate: Double,
        sleepHours: Double
    ) {
        self.date = date
        self.sourceRawValue = source.rawValue
        self.steps = steps
        self.activeCalories = activeCalories
        self.averageHeartRate = averageHeartRate
        self.sleepHours = sleepHours
    }

    var source: DeviceProvider {
        DeviceProvider(rawValue: sourceRawValue) ?? .manual
    }
}

enum Weekday: String, CaseIterable, Codable, Identifiable {
    case monday
    case tuesday
    case wednesday
    case thursday
    case friday
    case saturday
    case sunday

    var id: String { rawValue }

    var shortTitle: String {
        switch self {
        case .monday: return "Mon"
        case .tuesday: return "Tue"
        case .wednesday: return "Wed"
        case .thursday: return "Thu"
        case .friday: return "Fri"
        case .saturday: return "Sat"
        case .sunday: return "Sun"
        }
    }
}
