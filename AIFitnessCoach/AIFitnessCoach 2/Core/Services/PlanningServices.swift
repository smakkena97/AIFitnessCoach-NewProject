import Foundation

struct MacroRecommendationService {
    func recommendation(weightKg: Double, goal: GoalType, activityLevel: ActivityLevel) -> (calories: Int, protein: Int, carbs: Int, fat: Int) {
        let multiplier: Double
        switch activityLevel {
        case .low: multiplier = 30
        case .moderate: multiplier = 33
        case .high: multiplier = 36
        }

        var calories = Int(weightKg * multiplier)
        switch goal {
        case .fatLoss:
            calories -= 300
        case .muscleGain:
            calories += 250
        case .recomposition:
            break
        }

        let protein = Int(weightKg * 2.0)
        let fat = Int((Double(calories) * 0.27) / 9.0)
        let carbs = max(0, Int((Double(calories) - Double(protein * 4) - Double(fat * 9)) / 4.0))
        return (calories, protein, carbs, fat)
    }
}

struct MealPlanDay: Identifiable {
    let id = UUID()
    let weekday: Weekday
    let breakfast: String
    let lunch: String
    let dinner: String
    let snack: String
}

struct MealPlanService {
    func generateWeek(constraints: [UserConstraint]) -> [MealPlanDay] {
        Weekday.allCases.map { day in
            let noMeatDay = hasNoMeatConstraint(on: day, constraints: constraints)
            return MealPlanDay(
                weekday: day,
                breakfast: "Greek yogurt + berries + oats",
                lunch: noMeatDay ? "Lentil quinoa bowl" : "Chicken rice bowl",
                dinner: noMeatDay ? "Tofu stir-fry with vegetables" : "Salmon with potatoes and greens",
                snack: "Fruit + nuts"
            )
        }
    }

    private func hasNoMeatConstraint(on day: Weekday, constraints: [UserConstraint]) -> Bool {
        constraints.contains { constraint in
            let text = "\(constraint.title.lowercased()) \(constraint.details.lowercased())"
            let mentionsNoMeat = text.contains("no meat") || text.contains("avoid meat")
            guard mentionsNoMeat else { return false }
            return constraint.weekdays.isEmpty || constraint.weekdays.contains(day)
        }
    }
}

enum WorkoutIntensity: String, CaseIterable, Identifiable {
    case standard = "Standard"
    case high = "High"

    var id: String { rawValue }
}

struct WorkoutExercise: Identifiable {
    let id = UUID()
    let name: String
    let sets: Int
    let reps: String
    let restSeconds: Int
}

struct WorkoutDayPlan: Identifiable {
    let id = UUID()
    let weekday: Weekday
    let title: String
    let exercises: [WorkoutExercise]
}

struct WorkoutPlanService {
    func generateWeek(activityLevel: ActivityLevel, intensity: WorkoutIntensity) -> [WorkoutDayPlan] {
        let daysPerWeek: Int
        switch activityLevel {
        case .low: daysPerWeek = 3
        case .moderate: daysPerWeek = 4
        case .high: daysPerWeek = 5
        }

        let templates: [(String, [String])] = [
            ("Upper Body", ["Bench Press", "Seated Row", "Shoulder Press", "Lat Pulldown"]),
            ("Lower Body", ["Squat", "Romanian Deadlift", "Walking Lunges", "Leg Curl"]),
            ("Conditioning", ["Bike Intervals", "Sled Push", "Kettlebell Swing", "Core Circuit"]),
            ("Full Body", ["Deadlift", "Incline Press", "Split Squat", "Cable Row"]),
            ("Hypertrophy", ["Leg Press", "DB Chest Press", "Hamstring Curl", "Lateral Raises"])
        ]

        let baseSets = intensity == .high ? 4 : 3
        let repRange = intensity == .high ? "8-12" : "10-15"
        let rest = intensity == .high ? 75 : 60

        return Weekday.allCases.enumerated().map { index, day in
            if index < daysPerWeek {
                let template = templates[index % templates.count]
                let exercises = template.1.map { name in
                    WorkoutExercise(name: name, sets: baseSets, reps: repRange, restSeconds: rest)
                }
                return WorkoutDayPlan(weekday: day, title: template.0, exercises: exercises)
            } else {
                return WorkoutDayPlan(
                    weekday: day,
                    title: "Recovery",
                    exercises: [WorkoutExercise(name: "Walking + Mobility", sets: 1, reps: "20-30 min", restSeconds: 0)]
                )
            }
        }
    }
}

struct ChatPolicy {
    static let systemInstruction = """
    You are the in-app fitness coach. You can discuss any dietary restrictions the user has, and you must always take those restrictions into account when deciding meals. Never violate hard constraints such as allergies or religious rules.
    """
}

struct CheckInScheduler {
    func initialSchedule(for goal: GoalType) -> CheckInSchedule? {
        guard goal == .fatLoss else { return nil }
        return CheckInSchedule(nextDueDate: Calendar.current.date(byAdding: .day, value: 14, to: .now) ?? .now, frequencyDays: 14)
    }
}
