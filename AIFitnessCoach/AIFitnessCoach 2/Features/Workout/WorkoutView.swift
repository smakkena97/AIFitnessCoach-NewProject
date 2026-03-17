import SwiftUI
import SwiftData

struct WorkoutView: View {
    let profile: UserProfile

    @State private var intensity: WorkoutIntensity = .standard
    private let service = WorkoutPlanService()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Intensity", selection: $intensity) {
                        ForEach(WorkoutIntensity.allCases) { level in
                            Text(level.rawValue).tag(level)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("This Week") {
                    ForEach(service.generateWeek(activityLevel: profile.activityLevel, intensity: intensity)) { dayPlan in
                        NavigationLink {
                            WorkoutDayDetailView(dayPlan: dayPlan)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(dayPlan.weekday.shortTitle)
                                        .font(.headline)
                                    Text(dayPlan.title)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(dayPlan.exercises.count) items")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Workouts")
        }
    }
}

private struct WorkoutDayDetailView: View {
    let dayPlan: WorkoutDayPlan

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutCompletion.date, order: .reverse) private var completions: [WorkoutCompletion]

    var body: some View {
        List {
            Section(dayPlan.title) {
                ForEach(dayPlan.exercises) { exercise in
                    let done = isComplete(exercise.name)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(exercise.name)
                                .font(.headline)
                            Spacer()
                            Button(done ? "Completed" : "Mark Complete") {
                                toggleCompletion(for: exercise.name)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        Text("\(exercise.sets) sets • \(exercise.reps) reps • Rest \(exercise.restSeconds)s")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .navigationTitle(dayPlan.weekday.shortTitle)
    }

    private func isComplete(_ exercise: String) -> Bool {
        completions.first {
            $0.weekday == dayPlan.weekday &&
            $0.exerciseName == exercise
        }?.isCompleted ?? false
    }

    private func toggleCompletion(for exercise: String) {
        if let existing = completions.first(where: { $0.weekday == dayPlan.weekday && $0.exerciseName == exercise }) {
            existing.isCompleted.toggle()
            existing.date = .now
        } else {
            let entry = WorkoutCompletion(date: .now, weekday: dayPlan.weekday, exerciseName: exercise, isCompleted: true)
            modelContext.insert(entry)
        }

        try? modelContext.save()
    }
}
