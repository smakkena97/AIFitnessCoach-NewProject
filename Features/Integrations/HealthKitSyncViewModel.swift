import Foundation
import SwiftData

@MainActor
final class HealthKitSyncViewModel: ObservableObject {
    @Published var statusText: String = "Not connected"
    @Published var isBusy = false

    private let service = HealthKitService()

    func connectAndSync(context: ModelContext) async {
        isBusy = true
        defer { isBusy = false }

        do {
            try await service.requestAuthorization()
            let metric = try await service.fetchTodayMetrics()
            context.insert(metric)

            let connection = DeviceConnection(provider: .healthKit, isConnected: true, lastSyncAt: .now)
            context.insert(connection)
            try? context.save()

            statusText = "Connected and synced today"
        } catch {
            statusText = error.localizedDescription
        }
    }
}
