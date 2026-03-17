import SwiftUI
import SwiftData

struct HomeView: View {
    let profile: UserProfile
    @Query(sort: \UserConstraint.createdAt, order: .forward) private var constraints: [UserConstraint]

    private let mealService = MealPlanService()

    var body: some View {
        NavigationStack {
            List {
                Section("Profile") {
                    LabeledContent("Goal", value: profile.goal.rawValue)
                    LabeledContent("Calories", value: "\(profile.dailyCalories)")
                    LabeledContent("Macros", value: "P \(profile.proteinGrams) / C \(profile.carbsGrams) / F \(profile.fatGrams)")
                }

                if !constraints.isEmpty {
                    Section("Active Constraints") {
                        ForEach(constraints) { constraint in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(constraint.title).font(.headline)
                                Text(constraint.details).font(.subheadline)
                                if !constraint.weekdays.isEmpty {
                                    Text("Days: \(constraint.weekdays.map(\.shortTitle).joined(separator: ", "))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                Section("This Week Meals") {
                    ForEach(mealService.generateWeek(constraints: constraints)) { day in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(day.weekday.shortTitle).font(.headline)
                            Text("Breakfast: \(day.breakfast)")
                            Text("Lunch: \(day.lunch)")
                            Text("Dinner: \(day.dinner)")
                            Text("Snack: \(day.snack)")
                        }
                        .font(.subheadline)
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Weekly Plan")
        }
    }
}
