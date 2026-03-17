import SwiftUI
import SwiftData

@main
struct AIFitnessCoachApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [
            UserProfile.self,
            UserConstraint.self,
            WeightEntry.self,
            CheckInSchedule.self,
            WorkoutCompletion.self,
            DeviceConnection.self,
            DailyMetric.self
        ])
    }
}
