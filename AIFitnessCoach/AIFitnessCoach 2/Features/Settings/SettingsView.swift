import SwiftUI
import SwiftData

struct SettingsView: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DailyMetric.date, order: .reverse) private var metrics: [DailyMetric]
    @StateObject private var healthKitVM = HealthKitSyncViewModel()
    @StateObject private var fitbitVM = FitbitSyncViewModel()

    var body: some View {
        NavigationStack {
            Form {
                Section("Connected Devices") {
                    HStack {
                        Label("Apple Health / Watch", systemImage: "applewatch")
                        Spacer()
                        if healthKitVM.isBusy {
                            ProgressView()
                        }
                    }
                    Button("Connect & Sync HealthKit") {
                        Task {
                            await healthKitVM.connectAndSync(context: modelContext)
                        }
                    }
                    .disabled(healthKitVM.isBusy)
                    Text(healthKitVM.statusText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    HStack {
                        Label("Fitbit", systemImage: "waveform.path.ecg")
                        Spacer()
                        if fitbitVM.isBusy {
                            ProgressView()
                        }
                    }
                    Button("Connect & Sync Fitbit") {
                        Task {
                            await fitbitVM.connect(context: modelContext)
                        }
                    }
                    .disabled(fitbitVM.isBusy)
                    Button("Disconnect Fitbit", role: .destructive) {
                        fitbitVM.disconnect(context: modelContext)
                    }
                    .disabled(fitbitVM.isBusy)
                    Text(fitbitVM.statusText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Goal") {
                    LabeledContent("Current", value: profile.goal.rawValue)
                    if profile.goal == .fatLoss {
                        LabeledContent("Weight check", value: "Every 14 days")
                    }
                }

                Section("Latest Synced Metrics") {
                    if let latest = metrics.first(where: { $0.source == .healthKit }) {
                        Text("HealthKit")
                            .font(.headline)
                        LabeledContent("Steps", value: "\(latest.steps)")
                        LabeledContent("Active Calories", value: "\(Int(latest.activeCalories)) kcal")
                        LabeledContent("Avg Heart Rate", value: "\(Int(latest.averageHeartRate)) bpm")
                        LabeledContent("Sleep", value: "\(latest.sleepHours, specifier: "%.1f") hrs")
                    }

                    if let latestFitbit = metrics.first(where: { $0.source == .fitbit }) {
                        Text("Fitbit")
                            .font(.headline)
                        LabeledContent("Steps", value: "\(latestFitbit.steps)")
                        LabeledContent("Active Calories", value: "\(Int(latestFitbit.activeCalories)) kcal")
                        LabeledContent("Resting Heart Rate", value: "\(Int(latestFitbit.averageHeartRate)) bpm")
                        LabeledContent("Sleep", value: "\(latestFitbit.sleepHours, specifier: "%.1f") hrs")
                    }

                    if metrics.first(where: { $0.source == .healthKit || $0.source == .fitbit }) == nil {
                        Text("No synced metrics yet.")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
