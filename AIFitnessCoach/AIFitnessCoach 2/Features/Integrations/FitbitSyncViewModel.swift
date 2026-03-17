import Foundation
import SwiftData

@MainActor
final class FitbitSyncViewModel: ObservableObject {
    @Published var statusText: String = "Not connected"
    @Published var isBusy = false

    private let service = FitbitService()

    func connect(context: ModelContext) async {
        isBusy = true
        defer { isBusy = false }

        do {
            try await service.authorize()
            try await sync(context: context)
            statusText = "Connected and synced today"
        } catch {
            statusText = error.localizedDescription
        }
    }

    func sync(context: ModelContext) async throws {
        let metric = try await service.fetchTodayMetrics()
        context.insert(metric)

        let descriptor = FetchDescriptor<DeviceConnection>(predicate: #Predicate { $0.providerRawValue == "Fitbit" })
        if let existing = try? context.fetch(descriptor).first {
            existing.isConnected = true
            existing.lastSyncAt = .now
        } else {
            context.insert(DeviceConnection(provider: .fitbit, isConnected: true, lastSyncAt: .now))
        }

        try? context.save()
    }

    func disconnect(context: ModelContext) {
        service.disconnect()

        let descriptor = FetchDescriptor<DeviceConnection>(predicate: #Predicate { $0.providerRawValue == "Fitbit" })
        if let existing = try? context.fetch(descriptor).first {
            existing.isConnected = false
            existing.lastSyncAt = .now
            try? context.save()
        }

        statusText = "Disconnected"
    }
}
