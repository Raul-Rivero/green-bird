import Foundation
import SwiftData
import Observation
import CoastalCore

@MainActor @Observable
final class SightingsViewModel {
    private(set) var sightings: [Sighting] = []

    func load(context: ModelContext, userID: UUID?) {
        let descriptor = FetchDescriptor<SightingRecord>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        let records = (try? context.fetch(descriptor)) ?? []
        sightings = records.filter { $0.belongs(to: userID) }.map { $0.toValue() }
    }
}
