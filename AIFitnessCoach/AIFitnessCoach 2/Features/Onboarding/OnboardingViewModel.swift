import Foundation
import SwiftData

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var name: String = ""
    @Published var age: Int = 28
    @Published var heightCm: Double = 170
    @Published var weightKg: Double = 75
    @Published var goal: GoalType = .fatLoss
    @Published var activityLevel: ActivityLevel = .moderate

    @Published var allergiesText: String = ""
    @Published var noMeatThursdayFriday: Bool = false

    @Published var dailyCalories: Int = 0
    @Published var protein: Int = 0
    @Published var carbs: Int = 0
    @Published var fat: Int = 0

    private let macroService = MacroRecommendationService()
    private let checkInScheduler = CheckInScheduler()

    func refreshMacros() {
        let values = macroService.recommendation(weightKg: weightKg, goal: goal, activityLevel: activityLevel)
        dailyCalories = values.calories
        protein = values.protein
        carbs = values.carbs
        fat = values.fat
    }

    func save(context: ModelContext) {
        let profile = UserProfile(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "User" : name,
            goal: goal,
            age: age,
            heightCm: heightCm,
            weightKg: weightKg,
            activityLevel: activityLevel,
            dailyCalories: dailyCalories,
            proteinGrams: protein,
            carbsGrams: carbs,
            fatGrams: fat,
            weightCheckFrequencyDays: goal == .fatLoss ? 14 : 0
        )
        context.insert(profile)

        if !allergiesText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let allergy = UserConstraint(
                type: .allergy,
                title: "Allergy",
                details: allergiesText,
                weekdays: [],
                isHardConstraint: true
            )
            context.insert(allergy)
        }

        if noMeatThursdayFriday {
            let noMeat = UserConstraint(
                type: .religious,
                title: "No meat days",
                details: "No meat on Thursday and Friday",
                weekdays: [.thursday, .friday],
                isHardConstraint: true
            )
            context.insert(noMeat)
        }

        if let schedule = checkInScheduler.initialSchedule(for: goal) {
            context.insert(schedule)
        }

        try? context.save()
    }
}
