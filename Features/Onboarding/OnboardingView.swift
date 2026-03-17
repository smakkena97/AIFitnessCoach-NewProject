import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var viewModel = OnboardingViewModel()

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile") {
                    TextField("Name", text: $viewModel.name)
                    Stepper("Age: \(viewModel.age)", value: $viewModel.age, in: 16...90)
                    Stepper("Height: \(Int(viewModel.heightCm)) cm", value: $viewModel.heightCm, in: 130...220)
                    Stepper("Weight: \(Int(viewModel.weightKg)) kg", value: $viewModel.weightKg, in: 35...220)
                }

                Section("Goal") {
                    Picker("Goal", selection: $viewModel.goal) {
                        ForEach(GoalType.allCases) { goal in
                            Text(goal.rawValue).tag(goal)
                        }
                    }

                    Picker("Activity", selection: $viewModel.activityLevel) {
                        ForEach(ActivityLevel.allCases) { level in
                            Text(level.rawValue).tag(level)
                        }
                    }
                }

                Section("Dietary Constraints") {
                    TextField("Allergies (e.g. nuts, shellfish)", text: $viewModel.allergiesText)
                    Toggle("No meat on Thursday and Friday", isOn: $viewModel.noMeatThursdayFriday)
                }

                Section("Recommended Daily Macros") {
                    LabeledContent("Calories", value: "\(viewModel.dailyCalories)")
                    LabeledContent("Protein", value: "\(viewModel.protein) g")
                    LabeledContent("Carbs", value: "\(viewModel.carbs) g")
                    LabeledContent("Fat", value: "\(viewModel.fat) g")
                    Button("Recalculate") {
                        viewModel.refreshMacros()
                    }
                }

                Section {
                    Button("Create My Plan") {
                        viewModel.save(context: modelContext)
                    }
                }
            }
            .navigationTitle("Get Started")
            .onAppear {
                viewModel.refreshMacros()
            }
            .onChange(of: viewModel.goal) { _, _ in viewModel.refreshMacros() }
            .onChange(of: viewModel.activityLevel) { _, _ in viewModel.refreshMacros() }
            .onChange(of: viewModel.weightKg) { _, _ in viewModel.refreshMacros() }
        }
    }
}
