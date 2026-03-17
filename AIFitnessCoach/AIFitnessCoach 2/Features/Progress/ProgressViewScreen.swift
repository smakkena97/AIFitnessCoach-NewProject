import SwiftUI
import SwiftData

struct ProgressViewScreen: View {
    let profile: UserProfile

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeightEntry.date, order: .reverse) private var weightEntries: [WeightEntry]
    @Query private var schedules: [CheckInSchedule]

    @State private var weightInput: String = ""

    var body: some View {
        NavigationStack {
            Form {
                if profile.goal == .fatLoss {
                    Section("Biweekly Weigh-in") {
                        if let schedule = schedules.first {
                            Text("Next due: \(schedule.nextDueDate.formatted(date: .abbreviated, time: .omitted))")
                        } else {
                            Text("No weigh-in schedule found.")
                        }

                        HStack {
                            TextField("Weight kg", text: $weightInput)
                                .keyboardType(.decimalPad)
                            Button("Log") {
                                logWeight()
                            }
                            .disabled(Double(weightInput) == nil)
                        }
                    }
                }

                Section("Recent Entries") {
                    if weightEntries.isEmpty {
                        Text("No entries yet")
                    } else {
                        ForEach(weightEntries.prefix(8)) { entry in
                            HStack {
                                Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                                Spacer()
                                Text("\(entry.weightKg, specifier: "%.1f") kg")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Progress")
        }
    }

    private func logWeight() {
        guard let value = Double(weightInput) else { return }
        let entry = WeightEntry(date: .now, weightKg: value, source: "manual")
        modelContext.insert(entry)

        if let schedule = schedules.first {
            schedule.nextDueDate = Calendar.current.date(byAdding: .day, value: schedule.frequencyDays, to: .now) ?? schedule.nextDueDate
        } else if profile.goal == .fatLoss {
            let next = Calendar.current.date(byAdding: .day, value: 14, to: .now) ?? .now
            modelContext.insert(CheckInSchedule(nextDueDate: next, frequencyDays: 14))
        }

        try? modelContext.save()
        weightInput = ""
    }
}
